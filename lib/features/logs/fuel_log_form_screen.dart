// Port of legacy-rn/src/app/fuel-log-form.tsx: a fill-up (amount × price =
// total, any two fill the third) or, for electric and plug-in hybrids, a
// charging session with its own kWh × kW × minutes trio and a session timer.
import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/ionicons.dart';
import '../../app/providers.dart';
import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/dates.dart';
import '../../core/js_number.dart';
import '../../core/utils/read_timeout.dart';
import '../../data/db/database.dart' show AppDatabase;
import '../../data/lists/lists.dart';
import '../../data/logs/fuel_logs.dart';
import '../../data/reminders/reminder_logging.dart';
import '../../data/reminders/reminders.dart';
import '../../data/sql.dart';
import '../../data/validation/log_validation.dart';
import '../../data/vehicles/vehicles.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/alert.dart';
import '../../shared/labels.dart';
import '../../shared/log_form/form_chrome.dart';
import '../../shared/log_form/inactive_vehicle_guard.dart';
import '../../shared/log_form/log_submission.dart';
import '../../shared/log_form/log_validator.dart';
import '../../shared/widgets/attachment_field.dart';
import '../../shared/widgets/form_fields.dart';
import '../../shared/widgets/list_select_field.dart';
import '../../shared/widgets/tw.dart';
import '../../shared/widgets/vehicle_dropdown.dart';
import '../../app/router.dart';

class _Errors {
  String? save, date, time, odometer, liters, price, cost;
  String? chargingKwh, chargingSpeedKw, chargingDurationMin;
  String? chargingCostPerKwh, batteryCapacity;
  bool get any => [
    date,
    time,
    odometer,
    liters,
    price,
    cost,
    chargingKwh,
    chargingSpeedKw,
    chargingDurationMin,
    chargingCostPerKwh,
    batteryCapacity,
  ].any((e) => e != null);
}

enum _Synced { liters, price, cost }

/// Which calculated value is auto-filled. The volume is only derived when
/// the user types the total and a price per unit is known.
enum _Derived { cost, amount }

enum _ChargeField { kwh, speed, duration, costPerKwh }

/// Legacy `parseNum`: null when empty or not a finite JS number.
num? _parseNum(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return null;
  final n = jsNumber(trimmed);
  return n.isFinite ? n : null;
}

String _fmt1(num n) => n.toStringAsFixed(1);
String _fmt2(num n) => n.toStringAsFixed(2);

/// Price per unit is money with three decimals (7.245), not two.
String _fmt3(num n) => n.toStringAsFixed(3);

/// JS `Number(text)` is NaN or ≤ 0: the charging fields' invalid check.
bool _notPositive(String text) {
  final n = jsNumber(text);
  return n.isNaN || n <= 0;
}

/// JS `parseInt`: the leading integer, NaN when there is none.
double _jsParseInt(String text) {
  final m = RegExp(r'^\s*([+-]?\d+)').firstMatch(text);
  return m == null ? double.nan : double.parse(m.group(1)!);
}

/// Legacy `formatTimer`: mm:ss, or h:mm:ss from an hour.
String formatChargeTimer(num totalSeconds) {
  final safe = totalSeconds < 0 ? 0 : totalSeconds.floor();
  final hours = safe ~/ 3600;
  final mm = ((safe % 3600) ~/ 60).toString().padLeft(2, '0');
  final ss = (safe % 60).toString().padLeft(2, '0');
  return hours > 0 ? '$hours:$mm:$ss' : '$mm:$ss';
}

int? _param(String? value) =>
    value == null || value.isEmpty ? null : int.tryParse(value);

class FuelLogFormScreen extends ConsumerStatefulWidget {
  const FuelLogFormScreen({
    super.key,
    this.idParam,
    this.vehicleParam,
    this.reminderParam,
  });

  final String? idParam;
  final String? vehicleParam;
  final String? reminderParam;

  @override
  ConsumerState<FuelLogFormScreen> createState() => _FuelLogFormState();
}

class _FuelLogFormState extends ConsumerState<FuelLogFormScreen> {
  late final int? _editingId = _param(widget.idParam);
  late final AppDatabase _db = ref.read(databaseProvider);
  late final _submission = LogSubmission(
    editing: _editingId != null,
    session: () => ref.read(sessionProvider),
  );
  late final _validator = LogValidator(
    db: _db,
    format: () => ref.read(appFormatProvider),
  );
  late final _guard = InactiveVehicleGuard(db: _db, adding: _editingId == null);

  int? _vehicleId;
  String? _vehicleFuelType;
  OdometerUnit? _odometerUnit;
  var _isPlugin = false;
  var _chargeMode = false;
  var _date = todayIso();
  var _time = nowTime();
  final _odometer = TextEditingController();
  var _fuelType = '';
  final _liters = TextEditingController();
  final _pricePerUnit = TextEditingController();
  var _station = '';
  var _isFullTank = false;
  num? _lastOdometer;
  String? _lastDate;
  final _totalCost = TextEditingController();
  var _derived = _Derived.cost;
  var _errors = _Errors();
  var _attachmentBusy = false;
  var _attachments = <String>[];
  var _vehicleRequest = 0;
  var _vehicleLoading = false;
  final _chargingKwh = TextEditingController();
  final _chargingSpeedKw = TextEditingController();
  final _chargingDurationMin = TextEditingController();
  ChargingType? _chargingType;
  var _chargingStation = '';
  var _chargingNetwork = '';
  var _stationItems = <ListItem>[];
  var _networkItems = <ListItem>[];
  final _chargingCostPerKwh = TextEditingController();
  int? _reminderId;
  ChargingLocation? _chargingLocation;
  final _batteryCapacity = TextEditingController();
  _ChargeField? _autoChargeField;
  var _costAuto = true;
  num? _lastLogOdometer;
  var _timerRunning = false;
  DateTime? _timerStartedAt;
  var _timerElapsed = 0;
  Timer? _ticker;
  var _vehicles = <Vehicle>[];
  var _alive = true;

  late final _controllers = [
    _odometer,
    _liters,
    _pricePerUnit,
    _totalCost,
    _chargingKwh,
    _chargingSpeedKw,
    _chargingDurationMin,
    _chargingCostPerKwh,
    _batteryCapacity,
  ];

  bool get _plugIn =>
      (_vehicleFuelType?.startsWith('Hybrid') ?? false) && _isPlugin;
  bool get _electric => _vehicleFuelType == 'Electric';
  bool get _charge => _electric || (_plugIn && _chargeMode);

  @override
  void initState() {
    super.initState();
    // The efficiency preview and live power follow these as legacy re-renders.
    for (final c in [_odometer, _chargingKwh]) {
      c.addListener(_rebuild);
    }
    _load();
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _alive = false;
    _vehicleRequest++;
    _ticker?.cancel();
    _submission.dispose();
    _validator.dispose();
    _guard.dispose();
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  String _num(num? v) => v != null ? jsNumberString(v) : '';

  Future<void> _load() async {
    final vehiclesRepo = VehicleRepository(_db);
    final settings = ref.read(settingsRepositoryProvider);
    final list = await vehiclesRepo.all();
    if (!_alive) return;
    setState(() => _vehicles = list);
    Vehicle? vehicle;
    final wanted = _param(widget.vehicleParam);
    if (wanted != null) {
      vehicle =
          list.where((v) => v.id == wanted).firstOrNull ??
          await vehiclesRepo.byId(wanted);
    }
    if (vehicle == null) {
      final lastId = await settings.lastVehicleId();
      if (lastId != null) {
        vehicle =
            list.where((v) => v.id == lastId).firstOrNull ??
            await vehiclesRepo.byId(lastId);
      }
    }
    vehicle ??= list.firstOrNull ?? await vehiclesRepo.primary();
    final editingId = _editingId;
    final existing = editingId != null
        ? await FuelLogRepository(_db).byId(editingId)
        : null;
    if (existing != null) {
      vehicle = list.where((v) => v.id == existing.vehicleId).firstOrNull;
    }
    if (!_alive) return;
    if (vehicle != null) settings.setLastVehicleId(vehicle.id);
    await _applyVehicle(vehicle);
    if (!_alive) return;
    final reminderParam = _param(widget.reminderParam);
    if (editingId == null && reminderParam != null) {
      final reminder = await ReminderRepository(_db).byId(reminderParam);
      if (!_alive || reminder == null) return;
      final reminderVehicle = list
          .where((v) => v.id == reminder.vehicleId)
          .firstOrNull;
      if (reminderVehicle == null) return;
      await _applyVehicle(reminderVehicle);
      if (!_alive) return;
      setState(() {
        _reminderId = reminder.id;
        _attachments = parseAttachments(reminder.attachments);
        final due = reminder.dueOdometer;
        if (due != null) {
          final current = jsNumber(_odometer.text);
          final base = current.isNaN ? 0 : current;
          _odometer.text = jsNumberString(base > due ? base : due);
        }
      });
    }
    final lists = ListRepository(_db);
    final places = await lists.items(ListCategory.place);
    final networks = await lists.items(ListCategory.chargingNetwork);
    if (!_alive) return;
    setState(() {
      _stationItems = places;
      _networkItems = networks;
    });

    if (editingId == null || existing == null) return;
    final f = ref.read(appFormatProvider);
    final log = existing;
    setState(() {
      _attachments = parseAttachments(log.attachments);
      _date = log.date;
      _time = log.time ?? '';
      _odometer.text = _num(log.odometer);
      _fuelType = log.fuelType ?? vehicle?.fuelType ?? '';
      // Rows are stored in base litres and price per litre; the fields are
      // in the fill unit. Full precision so an edit round-trips losslessly.
      _liters.text = formatFillAmount(f.convertLiters(log.liters));
      _pricePerUnit.text = log.pricePerLiter != null
          ? formatFillAmount(f.pricePerFillUnit(log.pricePerLiter!))
          : '';
      _totalCost.text = _fmt2(log.cost);
      _station = log.station ?? '';
      _isFullTank = log.fullTank;
      _chargeMode = log.fuelType == 'Electric';
      _chargingKwh.text = _num(log.chargingKwh);
      _chargingSpeedKw.text = _num(log.chargingSpeedKw);
      _chargingDurationMin.text = _num(log.chargingDurationMin);
      _chargingType = log.chargingType;
      _chargingStation = log.chargingStation ?? '';
      _chargingCostPerKwh.text = _num(log.chargingCostPerKwh);
      _chargingLocation = log.chargingLocation;
      _chargingNetwork = log.chargingNetwork ?? '';
      _batteryCapacity.text = _num(log.batteryCapacityKwh);
      _autoChargeField = null;
      _costAuto = false;
      _timerElapsed = ((log.chargingDurationMin ?? 0) * 60).toInt();
    });
  }

  Future<void> _applyVehicle(Vehicle? selected) async {
    final hybrid = selected?.fuelType?.startsWith('Hybrid') ?? false;
    setState(() {
      _vehicleId = selected?.id;
      if (selected != null) _guard.watchVehicle(selected.id);
      _vehicleFuelType = selected?.fuelType;
      _odometerUnit = selected?.odometerUnit;
      _isPlugin = hybrid && selected?.isPluginHybrid == true;
      _chargeMode = false;
      _fuelType = hybrid
          ? hybridBaseFuel(selected!.fuelType)
          : (selected?.fuelType ?? '');
      _lastOdometer = null;
      _lastDate = null;
      _lastLogOdometer = null;
    });
    if (selected == null) return;
    final request = ++_vehicleRequest;
    setState(() => _vehicleLoading = true);
    try {
      final editingId = _editingId;
      final latest = await FuelLogRepository(_db)
          .latest(selected.id, excludeId: editingId);
      final reading = await VehicleRepository(_db).latestOdometer(
        selected.id,
        exclude: editingId != null
            ? (source: OdometerSource.fuelLogs, id: editingId)
            : null,
      );
      if (request != _vehicleRequest || !mounted) return;
      final f = ref.read(appFormatProvider);
      setState(() {
        _lastOdometer = reading;
        _lastDate = latest?.date;
        _lastLogOdometer = latest?.odometer;
        if (editingId == null) {
          _odometer.text = reading != null ? jsNumberString(reading + 1) : '';
          final price = latest?.pricePerLiter;
          _pricePerUnit.text = price != null
              ? _fmt3(f.pricePerFillUnit(price))
              : '';
        }
      });
    } finally {
      if (request == _vehicleRequest && mounted) {
        setState(() => _vehicleLoading = false);
      }
    }
  }

  void _selectVehicle(int id, [Vehicle? returned]) {
    setState(() => _vehicles = withReturnedVehicle(_vehicles, id, returned));
    final selected = returned ?? _vehicles.where((v) => v.id == id).firstOrNull;
    if (selected == null || (id == _vehicleId && returned == null)) return;
    _ticker?.cancel();
    setState(() {
      _errors = _Errors();
      if (id != _vehicleId) _reminderId = null;
      _timerRunning = false;
      _timerStartedAt = null;
      _timerElapsed = 0;
      // A car returned from the Garage keeps the amounts typed so far.
      if (returned == null) {
        for (final c in [
          _liters,
          _totalCost,
          _chargingKwh,
          _chargingSpeedKw,
          _chargingDurationMin,
          _chargingCostPerKwh,
        ]) {
          c.text = '';
        }
        _autoChargeField = null;
        _costAuto = false;
      }
    });
    _applyVehicle(selected);
    ref.read(settingsRepositoryProvider).setLastVehicleId(id);
  }

  /// The field the user is *not* editing is recalculated: typing the total
  /// derives the amount from the price, typing the price or amount derives
  /// the total.
  void _applyChange(_Synced field, String text) {
    final derived = field == _Synced.cost ? _Derived.amount : _Derived.cost;
    final trio = {
      _Synced.liters: _liters.text,
      _Synced.price: _pricePerUnit.text,
      _Synced.cost: _totalCost.text,
      field: text,
    };
    final l = _parseNum(trio[_Synced.liters]!);
    final p = _parseNum(trio[_Synced.price]!);
    final c = _parseNum(trio[_Synced.cost]!);
    if (derived == _Derived.cost && l != null && l > 0 && p != null && p > 0) {
      trio[_Synced.cost] = _fmt2(l * p);
    } else if (derived == _Derived.amount &&
        c != null &&
        c > 0 &&
        p != null &&
        p > 0) {
      trio[_Synced.liters] = _fmt2(c / p);
    }
    setState(() {
      _derived = derived;
      _setText(_liters, trio[_Synced.liters]!);
      _setText(_pricePerUnit, trio[_Synced.price]!);
      _setText(_totalCost, trio[_Synced.cost]!);
    });
  }

  /// Rewrites a field only when it changes, so the caret stays put in the
  /// one being typed in.
  void _setText(TextEditingController c, String text) {
    if (c.text != text) c.text = text;
  }

  void _applyChargeCost(String text) => setState(() => _costAuto = false);

  /// Keeps energy, power and duration consistent (kWh = kW × min / 60).
  /// [_autoChargeField] remembers which one the app filled, so a later
  /// correction only refreshes that one.
  void _applyChargeChange(_ChargeField field, String text) {
    final next = {
      _ChargeField.kwh: _chargingKwh.text,
      _ChargeField.speed: _chargingSpeedKw.text,
      _ChargeField.duration: _chargingDurationMin.text,
      _ChargeField.costPerKwh: _chargingCostPerKwh.text,
      field: text,
    };
    var auto = _autoChargeField;
    final k = _parseNum(next[_ChargeField.kwh]!);
    final w = _parseNum(next[_ChargeField.speed]!);
    final d = _parseNum(next[_ChargeField.duration]!);
    final kOk = k != null && k > 0;
    final wOk = w != null && w > 0;
    final dOk = d != null && d > 0;
    String minutes(num k, num w) {
      final m = jsRound(k * 60 / w);
      return jsNumberString(m < 1 ? 1 : m);
    }

    if (kOk && wOk && dOk) {
      if (auto == _ChargeField.kwh) {
        next[_ChargeField.kwh] = _fmt2(w * d / 60);
      } else if (auto == _ChargeField.speed) {
        next[_ChargeField.speed] = _fmt1(k * 60 / d);
      } else if (auto == _ChargeField.duration) {
        next[_ChargeField.duration] = minutes(k, w);
      }
    } else if (kOk && wOk) {
      next[_ChargeField.duration] = minutes(k, w);
      auto = _ChargeField.duration;
    } else if (kOk && dOk) {
      next[_ChargeField.speed] = _fmt1(k * 60 / d);
      auto = _ChargeField.speed;
    } else if (wOk && dOk) {
      next[_ChargeField.kwh] = _fmt2(w * d / 60);
      auto = _ChargeField.kwh;
    } else if (field == auto) {
      auto = null;
    }
    setState(() {
      _setText(_chargingKwh, next[_ChargeField.kwh]!);
      _setText(_chargingSpeedKw, next[_ChargeField.speed]!);
      _setText(_chargingDurationMin, next[_ChargeField.duration]!);
      _setText(_chargingCostPerKwh, next[_ChargeField.costPerKwh]!);
      _autoChargeField = auto;
      final rate = _parseNum(next[_ChargeField.costPerKwh]!);
      if (kOk &&
          rate != null &&
          rate > 0 &&
          (field == _ChargeField.kwh ||
              field == _ChargeField.costPerKwh ||
              _costAuto)) {
        _setText(_totalCost, _fmt2(k * rate));
        _costAuto = true;
      }
    });
  }

  void _startTimer() {
    if (_timerRunning) return;
    final started = DateTime.now();
    setState(() {
      if (_time.trim().isEmpty) _time = nowTime();
      _timerStartedAt = started;
      _timerElapsed = 0;
      _timerRunning = true;
    });
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(
        () => _timerElapsed = DateTime.now().difference(started).inSeconds,
      );
    });
  }

  void _stopTimer() {
    _ticker?.cancel();
    final started = _timerStartedAt;
    final seconds = started != null
        ? DateTime.now().difference(started).inSeconds
        : _timerElapsed;
    final m = jsRound(seconds / 60);
    setState(() {
      _timerRunning = false;
      _timerStartedAt = null;
      _timerElapsed = seconds < 0 ? 0 : seconds;
      _chargingDurationMin.text = jsNumberString(m < 1 ? 1 : m);
      _autoChargeField = null;
    });
  }

  void _resetTimer() {
    _ticker?.cancel();
    setState(() {
      _timerRunning = false;
      _timerStartedAt = null;
      _timerElapsed = 0;
      _autoChargeField = null;
    });
  }

  Future<void> _save() async {
    if (_vehicleLoading || _attachmentBusy || !_submission.begin()) return;
    final l = AppLocalizations.of(context);
    final f = ref.read(appFormatProvider);
    try {
      final vehicleId = _vehicleId;
      if (vehicleId == null) {
        await showAlert(
          context,
          l.maintenanceNoVehicle,
          l.maintenanceCreateVehicleFirst,
        );
        return;
      }
      if (!await _guard.ensureVehicleActive()) return;

      final charge = _charge;
      final litersValue = _parseNum(_liters.text);
      final priceValue = _parseNum(_pricePerUnit.text);
      final costValue = _parseNum(_totalCost.text);
      final cleanDate = _date.trim();
      final cleanTime = _time.trim().isEmpty ? null : _time.trim();
      final unitName = _odometerUnit?.name;
      final next = _Errors();
      final lastDate = _lastDate;
      if (!isValidIsoDate(_date)) {
        next.date = l.commonValidationInvalidDate;
      } else if (_editingId == null &&
          lastDate != null &&
          cleanDate.compareTo(lastDate) < 0) {
        next.date = l.maintenanceFuelFormDateBeforeLast(lastDate);
      }
      if (_time.trim().isNotEmpty && !isValidTime(_time)) {
        next.time = l.commonValidationInvalidTime;
      }
      final odometerValue = _odometer.text.trim().isEmpty
          ? null
          : jsNumber(_odometer.text);
      final lastOdometer = _lastOdometer;
      if (odometerValue == null || odometerValue.isNaN) {
        next.odometer = l.maintenanceFuelFormOdometerRequired;
      } else if (_editingId == null &&
          lastOdometer != null &&
          odometerValue <= lastOdometer) {
        next.odometer = l.maintenanceFuelFormOdometerGreater(
          f.km(lastOdometer, unitName),
        );
      }

      if (!next.any && _editingId != null && odometerValue != null) {
        final neighbors = await readWithTimeout(
          FuelLogRepository(
            _db,
          ).neighbors(vehicleId, cleanDate, cleanTime, excludeId: _editingId),
        );
        if (neighbors.clash case final clash?) {
          next.date = clash.time != null && clash.time!.isNotEmpty
              ? l.maintenanceFuelFormClashDateTime(clash.date, clash.time!)
              : l.maintenanceFuelFormClashDate(clash.date);
        } else {
          final prev = neighbors.prev;
          if (prev?.odometer != null && odometerValue <= prev!.odometer!) {
            final value = f.km(prev.odometer!, unitName);
            next.odometer = prev.time != null && prev.time!.isNotEmpty
                ? l.maintenanceFuelFormOdoPrevTime(value, prev.date, prev.time!)
                : l.maintenanceFuelFormOdoPrev(value, prev.date);
          }
          final after = neighbors.next;
          if (after?.odometer != null && odometerValue >= after!.odometer!) {
            final value = f.km(after.odometer!, unitName);
            next.odometer = after.time != null && after.time!.isNotEmpty
                ? l.maintenanceFuelFormOdoNextTime(
                    value,
                    after.date,
                    after.time!,
                  )
                : l.maintenanceFuelFormOdoNext(value, after.date);
          }
        }
      }

      if (!charge) {
        if (priceValue == null || priceValue <= 0) {
          next.price = l.maintenanceFuelFormPriceRequired;
        }
        if (litersValue == null || litersValue <= 0) {
          next.liters = l.maintenanceFuelFormAmountLitersGreater;
        }
      } else {
        if (costValue == null || costValue <= 0) {
          next.cost = l.maintenanceFuelFormChargingCostRequired;
        }
        final kwh = _chargingKwh.text;
        if (kwh.trim().isEmpty || jsParseFloat(kwh) <= 0) {
          next.chargingKwh = l.maintenanceFuelFormChargingKwhRequired;
        }
        bool bad(TextEditingController c) =>
            c.text.trim().isNotEmpty && _notPositive(c.text);
        if (bad(_chargingSpeedKw)) {
          next.chargingSpeedKw = l.maintenanceFuelFormChargingSpeedInvalid;
        }
        if (bad(_chargingDurationMin)) {
          next.chargingDurationMin =
              l.maintenanceFuelFormChargingDurationInvalid;
        }
        if (bad(_chargingCostPerKwh)) {
          next.chargingCostPerKwh =
              l.maintenanceFuelFormChargingCostPerKwhInvalid;
        }
        if (bad(_batteryCapacity)) {
          next.batteryCapacity = l.maintenanceFuelFormBatteryCapacityInvalid;
        }
      }
      setState(() => _errors = next);
      if (next.any) return;

      num? litersFinal = litersValue != null
          ? f.toBaseLiters(litersValue)
          : null;
      final num? priceFinal = priceValue != null
          ? f.pricePerBaseLiter(priceValue)
          : null;
      num? costFinal = costValue;
      if (_derived == _Derived.cost &&
          priceFinal != null &&
          litersFinal != null) {
        costFinal = litersFinal * priceFinal;
      } else if (_derived == _Derived.amount &&
          costFinal != null &&
          priceFinal != null &&
          priceFinal > 0) {
        litersFinal = costFinal / priceFinal;
      }

      final kwhNumber = jsNumber(_chargingKwh.text);
      if (!await _validator.validate(
        LogDraft(
          kind: LogKind.fuel,
          vehicleId: vehicleId,
          id: _editingId,
          date: _date,
          time: _time,
          category: charge ? 'Electric' : _fuelType,
          amount: charge ? costValue : costFinal,
          quantity: charge ? kwhNumber : litersFinal,
          unitPrice: charge ? (costValue ?? 0) / kwhNumber : priceFinal,
          capacity: charge && _batteryCapacity.text.trim().isNotEmpty
              ? jsNumber(_batteryCapacity.text)
              : null,
          odometer: odometerValue,
        ),
      )) {
        return;
      }

      await _submission.commit(_db, () async {
        String? clean(String s) => s.trim().isEmpty ? null : s.trim();
        num? chargeNum(TextEditingController c) =>
            charge && c.text.trim().isNotEmpty ? jsParseFloat(c.text) : null;
        final input = FuelLogInput(
          vehicleId: vehicleId,
          date: _date.trim(),
          time: cleanTime,
          odometer: odometerValue,
          fuelType: charge ? 'Electric' : clean(_fuelType),
          liters: charge ? 0 : (litersFinal ?? 0),
          cost: charge ? (costValue ?? 0) : (costFinal ?? 0),
          pricePerLiter: charge ? null : priceFinal,
          fullTank: !charge && _isFullTank,
          station: clean(_station),
          notes: null,
          attachments: _attachments.isNotEmpty
              ? jsonEncode(_attachments)
              : null,
          chargingKwh: chargeNum(_chargingKwh),
          chargingSpeedKw: chargeNum(_chargingSpeedKw),
          chargingDurationMin:
              charge && _chargingDurationMin.text.trim().isNotEmpty
              ? _jsParseInt(_chargingDurationMin.text)
              : null,
          chargingType: charge ? _chargingType : null,
          chargingStation: charge ? clean(_chargingStation) : null,
          chargingNetwork: charge ? clean(_chargingNetwork) : null,
          chargingCostPerKwh: chargeNum(_chargingCostPerKwh),
          chargingLocation: charge ? _chargingLocation : null,
          batteryCapacityKwh: chargeNum(_batteryCapacity),
          // `fillUnit` is a global setting, so each row records the unit it
          // was written in, or a later repair can't know its multiplier.
          fillUnitAtWrite: charge ? null : f.settings.fillUnit,
          conversionVersion: 1,
          updatedAt: DateTime.now().toUtc().toIso8601String(),
        );
        final repo = FuelLogRepository(_db);
        final editingId = _editingId;
        if (editingId != null) {
          await repo.update(editingId, input);
        } else {
          await createLogAndCompleteReminder(
            _db,
            ReminderLogLink(
              reminderId: _reminderId,
              vehicleId: vehicleId,
              odometer: odometerValue,
              date: input.date,
            ),
            () => repo.create(input),
          );
        }
      });
      if (_submission.isCurrent() && mounted) context.popOrHome();
    } catch (error) {
      debugPrint('Fuel log save failed: $error');
      if (mounted) {
        setState(
          () => _errors.save = error is LogNotFoundException
              ? l.maintenanceLogMissing
              : _reminderId != null
              ? l.maintenanceReminderLogSaveFailed
              : l.maintenanceLogSaveFailed,
        );
      }
    } finally {
      _submission.end();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_submission.allowed) return const LogPermissionDeniedView();
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final f = ref.watch(appFormatProvider);
    return ListenableBuilder(
      listenable: _submission,
      builder: (context, _) => Scaffold(
        backgroundColor: p.background,
        body: Stack(
          children: [
            SafeArea(
              child: Column(
                children: [
                  _header(p, l),
                  Expanded(
                    child: SingleChildScrollView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.manual,
                      padding: const EdgeInsets.only(bottom: 32),
                      child: Container(
                        // App UI design: each field is its own card on the
                        // tinted page, not one card around them all.
                        margin: EdgeInsets.fromLTRB(sp(4), sp(2), sp(4), sp(6)),
                        child: _fields(p, l, f),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            InactiveVehicleDialog(guard: _guard),
            LogValidationDialog(validator: _validator),
          ],
        ),
      ),
    );
  }

  Widget _header(AppPalette p, AppLocalizations l) => Padding(
    padding: EdgeInsets.fromLTRB(sp(4), sp(4), sp(4), sp(2)),
    child: Row(
      spacing: sp(3),
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              _editingId != null
                  ? l.maintenanceFuelFormEdit
                  : l.maintenanceFuelFormNew,
              style: formTitleStyle(p),
            ),
          ),
        ),
        Pressed(
          opacity: 0.7,
          semanticLabel: l.commonClose,
          onTap: _submission.saving ? null : () => context.popOrHome(),
          child: Container(
            width: 44,
            height: 44,
            decoration: formCloseDecoration(p),
            child: Icon(Ionicons.close, size: 22, color: p.foreground),
          ),
        ),
      ],
    ),
  );

  int? _idByName(List<ListItem> items, String name) => items
      .where((i) => i.name.toLowerCase() == name.trim().toLowerCase())
      .firstOrNull
      ?.id;

  List<ListItem> _withItem(List<ListItem> items, ListItem? item) =>
      item == null || items.any((e) => e.id == item.id)
      ? items
      : [...items, item];

  Future<void> _reloadItems(ListCategory category) async {
    final list = await ListRepository(_db).items(category);
    if (!mounted) return;
    setState(() {
      if (category == ListCategory.place) {
        _stationItems = list;
      } else {
        _networkItems = list;
      }
    });
  }

  Widget _fields(AppPalette p, AppLocalizations l, AppFormat f) {
    final charge = _charge;
    final unitName = _odometerUnit?.name;
    final muted = tw(TwSize.xs, TwWeight.regular, p.foregroundMuted);
    const decimal = TextInputType.numberWithOptions(decimal: true);
    final fuelLabel = fuelTypeLabel(
      l,
      charge
          ? 'Electric'
          : (_fuelType.isNotEmpty ? _fuelType : (_vehicleFuelType ?? '')),
    );
    final totalLabel = l.maintenanceFuelFormTotalWithUnit(
      f.settings.currencySymbol,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: sp(5),
      children: [
        VehicleDropdown(
          vehicles: _vehicles,
          selectedId: _vehicleId,
          onSelect: _selectVehicle,
        ),
        Container(
          padding: EdgeInsets.symmetric(horizontal: sp(3), vertical: sp(2.5)),
          decoration: BoxDecoration(
            color: p.backgroundElevated,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            spacing: sp(2),
            children: [
              Icon(
                charge ? Ionicons.flashOutline : Ionicons.waterOutline,
                size: 19,
                color: p.brand,
              ),
              Text(
                l.vehiclesFormFuelType,
                style: tw(TwSize.sm, TwWeight.regular, p.foregroundMuted),
              ),
              Expanded(
                child: Text(
                  fuelLabel.isEmpty ? '—' : fuelLabel,
                  textAlign: TextAlign.end,
                  style: tw(TwSize.sm, TwWeight.semibold, p.foreground),
                ),
              ),
            ],
          ),
        ),
        OdometerDrumField(
          label: l.maintenanceFuelFormOdometerWithUnit(
            f.odometerUnitSuffix(unitName),
          ),
          controller: _odometer,
          unit: f.odometerUnitSuffix(unitName),
          placeholder: _lastOdometer?.round().toString() ?? '45000',
          last: _lastOdometer,
          formatDistance: (d) => f.km(d, unitName),
          error: _errors.odometer,
          hint: _lastOdometer != null
              ? l.maintenanceFuelFormLastRecorded(
                  f.km(_lastOdometer!, unitName),
                )
              : null,
        ),
        // App UI design: when and how much in one card (a charge keeps the
        // date row; its amounts come in their own fields).
        if (charge)
          DateTimeRow(
            date: DateField(
              label: l.commonDateTimeDate,
              value: _date,
              onChanged: (v) => setState(() => _date = v),
              error: _errors.date,
              hint: _lastDate != null
                  ? l.maintenanceFuelFormLastRecordDate(_lastDate!)
                  : null,
            ),
            time: TimeField(
              label: l.commonDateTimeTime,
              value: _time,
              onChanged: (v) => setState(() => _time = v),
              error: _errors.time,
            ),
          ),
        if (_vehicleFuelType?.startsWith('Hybrid') ?? false)
          _plugIn
              ? LabeledGroup(
                  label: l.maintenanceFuelFormMode,
                  child: PillWrap(
                    children: [
                      for (final (charging, label) in [
                        (false, l.maintenanceFuelFormFuelFillup),
                        (true, l.maintenanceFuelFormElectricCharge),
                      ])
                        ChoicePill(
                          label: label,
                          active: charging == charge,
                          onTap: () => setState(() {
                            _chargeMode = charging;
                            _fuelType = charging
                                ? 'Electric'
                                : hybridBaseFuel(_vehicleFuelType);
                          }),
                        ),
                    ],
                  ),
                )
              : LabeledGroup(
                  label: l.maintenanceFuelFormFuel,
                  child: PillWrap(
                    children: [
                      for (final option in hybridFuelOptions)
                        Builder(
                          builder: (context) {
                            final active =
                                option == _fuelType ||
                                (_fuelType.isEmpty &&
                                    option == _vehicleFuelType);
                            return ChoicePill(
                              label: fuelTypeLabel(l, option),
                              active: active,
                              onTap: () => setState(
                                () => _fuelType = active ? '' : option,
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ),
        if (charge)
          ..._chargeFields(p, l, f, totalLabel, decimal, muted, unitName)
        else
          FieldGroup(
            rows: [
              [
                DateField(
                  label: l.commonDateTimeDate,
                  value: _date,
                  onChanged: (v) => setState(() => _date = v),
                  error: _errors.date,
                  hint: _lastDate != null
                      ? l.maintenanceFuelFormLastRecordDate(_lastDate!)
                      : null,
                ),
                TimeField(
                  label: l.commonDateTimeTime,
                  value: _time,
                  onChanged: (v) => setState(() => _time = v),
                  error: _errors.time,
                ),
              ],
              [
                AppFormField(
                  label: l.maintenanceFuelFormAmountWithUnit(f.fillUnitSuffix),
                  controller: _liters,
                  onChanged: (t) => _applyChange(_Synced.liters, t),
                  placeholder: '42.5',
                  keyboardType: decimal,
                  error: _errors.liters,
                  mono: true,
                ),
                AppFormField(
                  label: l.maintenanceFuelFormPricePerUnitLabel(
                    f.fillUnitSuffix,
                  ),
                  controller: _pricePerUnit,
                  onChanged: (t) => _applyChange(_Synced.price, t),
                  placeholder: '1.85',
                  keyboardType: decimal,
                  error: _errors.price,
                  mono: true,
                ),
              ],
            ],
          ),
        if (!charge)
          AppFormField(
            label: totalLabel,
            controller: _totalCost,
            onChanged: (t) => _applyChange(_Synced.cost, t),
            placeholder: '78.50',
            keyboardType: decimal,
            error: _errors.cost,
            accent: true,
            mono: true,
          ),
        if (!charge) ...[
          FieldGroup(
            rows: [
              [
                ListSelectField(
                  label: l.maintenanceFuelFormStationName,
                  category: ListCategory.place,
                  valueId: _idByName(_stationItems, _station),
                  onChanged: (_, item) => setState(() {
                    _station = item?.name ?? '';
                    _stationItems = _withItem(_stationItems, item);
                  }),
                  onAdd: (item) {
                    setState(() => _station = item.name);
                    _reloadItems(ListCategory.place);
                  },
                  placeholder: l.maintenanceFuelFormStationPlaceholder,
                ),
              ],
              [
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: sp(4),
                    vertical: sp(3),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          l.maintenanceFuelFormFullTank,
                          style: tw(
                            TwSize.base,
                            TwWeight.regular,
                            p.foreground,
                          ),
                        ),
                      ),
                      Semantics(
                        label: l.maintenanceFuelFormFullTank,
                        child: Switch(
                          value: _isFullTank,
                          onChanged: (v) => setState(() => _isFullTank = v),
                          activeTrackColor: p.brand,
                          inactiveTrackColor: p.border,
                          thumbColor: WidgetStatePropertyAll(p.foreground),
                          trackOutlineColor: const WidgetStatePropertyAll(
                            Colors.transparent,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ],
        if (_errors.save != null)
          Semantics(
            liveRegion: true,
            child: Text(
              _errors.save!,
              style: tw(TwSize.sm, TwWeight.regular, p.danger),
            ),
          ),
        AttachmentField(
          value: _attachments,
          onChanged: (v) => setState(() => _attachments = v),
          onBusyChanged: (busy) => setState(() => _attachmentBusy = busy),
        ),
        FormPrimaryButton(
          label: _submission.saving
              ? l.commonSaving
              : _editingId != null
              ? l.commonSaveChanges
              : l.maintenanceFuelFormAddFuelLog,
          onTap: _submission.saving || _vehicleLoading || _attachmentBusy
              ? null
              : _save,
        ),
      ],
    );
  }

  List<Widget> _chargeFields(
    AppPalette p,
    AppLocalizations l,
    AppFormat f,
    String totalLabel,
    TextInputType decimal,
    TextStyle muted,
    String? unitName,
  ) {
    final kwhValue = _parseNum(_chargingKwh.text);
    final odometerValue = _parseNum(_odometer.text);
    final lastLog = _lastLogOdometer;
    final distance = odometerValue != null && lastLog != null
        ? odometerValue - lastLog
        : null;
    final efficiency =
        distance != null && distance > 0 && kwhValue != null && kwhValue > 0
        ? distance / kwhValue
        : null;
    final efficiencyUnit = switch (_odometerUnit?.name) {
      'mi' => 'mi/kWh',
      'hours' => 'h/kWh',
      _ => 'km/kWh',
    };
    final liveAvgKw = kwhValue != null && kwhValue > 0 && _timerElapsed > 30
        ? kwhValue / (_timerElapsed / 3600)
        : null;
    Widget timerButton(
      String label,
      VoidCallback onTap, {
      bool solid = false,
    }) => Pressed(
      opacity: 0.8,
      semanticLabel: label,
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: sp(3), vertical: sp(1.5)),
        decoration: BoxDecoration(
          color: solid ? p.brand : p.background,
          border: solid ? null : Border.all(color: p.border),
          borderRadius: BorderRadius.circular(9999),
        ),
        child: ExcludeSemantics(
          child: Text(
            label,
            style: tw(
              TwSize.sm,
              TwWeight.semibold,
              solid ? p.onBrand : p.foreground,
            ),
          ),
        ),
      ),
    );
    final chargeLabels = {
      ChargingType.slow: l.maintenanceFuelFormChargingSlow,
      ChargingType.fast: l.maintenanceFuelFormChargingFast,
      ChargingType.rapid: l.maintenanceFuelFormChargingRapid,
      ChargingType.ultraRapid: l.maintenanceFuelFormChargingUltra,
    };
    return [
      LabeledGroup(
        label: l.maintenanceFuelFormChargingType,
        child: PillWrap(
          children: [
            for (final MapEntry(key: type, value: label)
                in chargeLabels.entries)
              ChoicePill(
                label: label,
                active: type == _chargingType,
                onTap: () => setState(
                  () => _chargingType = type == _chargingType ? null : type,
                ),
              ),
          ],
        ),
      ),
      LabeledGroup(
        label: l.maintenanceFuelFormChargingLocation,
        child: PillWrap(
          children: [
            for (final (key, label) in [
              (ChargingLocation.home, l.maintenanceFuelFormLocationHome),
              (ChargingLocation.public, l.maintenanceFuelFormLocationPublic),
            ])
              ChoicePill(
                label: label,
                active: key == _chargingLocation,
                onTap: () => setState(() {
                  final picked = key == _chargingLocation ? null : key;
                  _chargingLocation = picked;
                  if (picked == ChargingLocation.home &&
                      _chargingStation.trim().isEmpty) {
                    _chargingStation = l.maintenanceFuelFormHomeStationDefault;
                  }
                }),
              ),
          ],
        ),
      ),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: sp(3),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: sp(2),
            children: [
              Expanded(
                child: AppFormField(
                  label: l.maintenanceFuelFormEnergyCharged,
                  controller: _chargingKwh,
                  onChanged: (t) => _applyChargeChange(_ChargeField.kwh, t),
                  placeholder: '45.5',
                  keyboardType: decimal,
                  error: _errors.chargingKwh,
                  mono: true,
                ),
              ),
              Expanded(
                child: AppFormField(
                  label: l.maintenanceFuelFormCostPerKwh,
                  controller: _chargingCostPerKwh,
                  onChanged: (t) =>
                      _applyChargeChange(_ChargeField.costPerKwh, t),
                  placeholder: '0.45',
                  keyboardType: decimal,
                  error: _errors.chargingCostPerKwh,
                  mono: true,
                ),
              ),
              Expanded(
                child: AppFormField(
                  label: totalLabel,
                  controller: _totalCost,
                  onChanged: _applyChargeCost,
                  placeholder: '12.50',
                  keyboardType: decimal,
                  error: _errors.cost,
                  bold: true,
                  mono: true,
                ),
              ),
            ],
          ),
          Text(l.maintenanceFuelFormChargingAutoHint, style: muted),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: sp(3),
            children: [
              Expanded(
                child: AppFormField(
                  label: l.maintenanceFuelFormChargingSpeed,
                  controller: _chargingSpeedKw,
                  onChanged: (t) => _applyChargeChange(_ChargeField.speed, t),
                  placeholder: 'e.g. 50',
                  keyboardType: decimal,
                  error: _errors.chargingSpeedKw,
                  hint: l.maintenanceFuelFormSpeedHint,
                  mono: true,
                ),
              ),
              Expanded(
                child: AppFormField(
                  label: l.maintenanceFuelFormDurationMin,
                  controller: _chargingDurationMin,
                  onChanged: (t) =>
                      _applyChargeChange(_ChargeField.duration, t),
                  placeholder: 'e.g. 30',
                  keyboardType: TextInputType.number,
                  error: _errors.chargingDurationMin,
                  hint: l.maintenanceFuelFormDurationHint,
                  mono: true,
                ),
              ),
            ],
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: sp(4), vertical: sp(3)),
            decoration: BoxDecoration(
              color: p.background,
              border: Border.all(color: p.border),
              borderRadius: BorderRadius.circular(radiusXl),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: sp(2),
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.maintenanceFuelFormSessionTimer,
                          style: tw(TwSize.sm, TwWeight.medium, p.foreground),
                        ),
                        Text(
                          formatChargeTimer(_timerElapsed),
                          style: tw(
                            TwSize.x2l,
                            TwWeight.regular,
                            p.brand,
                            mono: true,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      spacing: sp(2),
                      children: [
                        if (_timerRunning)
                          timerButton(
                            l.maintenanceFuelFormStopTimer,
                            _stopTimer,
                            solid: true,
                          )
                        else
                          timerButton(
                            l.maintenanceFuelFormStartTimer,
                            _startTimer,
                          ),
                        if (_timerElapsed > 0 && !_timerRunning)
                          timerButton(
                            l.maintenanceFuelFormResetTimer,
                            _resetTimer,
                          ),
                      ],
                    ),
                  ],
                ),
                if (liveAvgKw != null)
                  Text(
                    l.maintenanceFuelFormLiveAvgPower(_fmt1(liveAvgKw)),
                    style: muted,
                  ),
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: sp(4), vertical: sp(3)),
            decoration: BoxDecoration(
              color: p.background,
              border: Border.all(color: p.border),
              borderRadius: BorderRadius.circular(radius2xl),
            ),
            child: Row(
              spacing: sp(2),
              children: [
                Icon(Ionicons.flashOutline, size: 16, color: p.brand),
                Expanded(
                  child: Text(
                    efficiency != null
                        ? l.maintenanceFuelFormEfficiencyPreview(
                            _fmt2(efficiency),
                            efficiencyUnit,
                          )
                        : l.maintenanceFuelFormEfficiencyPreviewHint,
                    style: muted,
                  ),
                ),
              ],
            ),
          ),
          ListSelectField(
            label: l.maintenanceFuelFormChargingStation,
            category: ListCategory.place,
            valueId: _idByName(_stationItems, _chargingStation),
            onChanged: (_, item) => setState(() {
              _chargingStation = item?.name ?? '';
              _stationItems = _withItem(_stationItems, item);
            }),
            onAdd: (item) {
              setState(() => _chargingStation = item.name);
              _reloadItems(ListCategory.place);
            },
            placeholder: l.maintenanceFuelFormChargingStationPlaceholder,
          ),
          ListSelectField(
            label: l.maintenanceFuelFormChargingNetwork,
            category: ListCategory.chargingNetwork,
            valueId: _idByName(_networkItems, _chargingNetwork),
            onChanged: (_, item) => setState(() {
              _chargingNetwork = item?.name ?? '';
              _networkItems = _withItem(_networkItems, item);
            }),
            onAdd: (item) {
              setState(() => _chargingNetwork = item.name);
              _reloadItems(ListCategory.chargingNetwork);
            },
            placeholder: l.maintenanceFuelFormChargingNetworkPlaceholder,
          ),
          AppFormField(
            label: l.maintenanceFuelFormBatteryCapacity,
            controller: _batteryCapacity,
            placeholder: 'e.g. 58',
            keyboardType: decimal,
            error: _errors.batteryCapacity,
            hint: l.maintenanceFuelFormBatteryCapacityHint,
            mono: true,
          ),
        ],
      ),
    ];
  }
}
