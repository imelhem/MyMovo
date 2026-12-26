// Port of legacy-rn/src/app/route-form.tsx: a trip (distance × rate) or a
// freight run, with income and driver pay.
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/dates.dart';
import '../../core/js_number.dart';
import '../../data/db/database.dart' show AppDatabase;
import '../../data/lists/lists.dart';
import '../../data/logs/routes.dart' as rt;
import '../../data/validation/log_validation.dart';
import '../../data/vehicles/vehicles.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/alert.dart';
import '../../shared/log_form/form_chrome.dart';
import '../../shared/log_form/inactive_vehicle_guard.dart';
import '../../shared/log_form/log_validator.dart';
import '../../shared/widgets/attachment_field.dart';
import '../../shared/widgets/form_fields.dart';
import '../../shared/widgets/list_select_field.dart';
import '../../shared/widgets/tw.dart';
import '../../shared/widgets/vehicle_dropdown.dart';

class _Errors {
  String? startDate, startTime, endDate, endTime, odometer, datetime;
  String? origin, destination, rate, total, cargoType, freightValue;
  String? installments;
  bool get any => [
    startDate,
    startTime,
    endDate,
    endTime,
    odometer,
    datetime,
    origin,
    destination,
    rate,
    total,
    cargoType,
    freightValue,
    installments,
  ].any((e) => e != null);
}

/// Legacy `parseNum`: null when empty or not a finite JS number.
num? parseRouteNum(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return null;
  final n = jsNumber(trimmed);
  return n.isFinite ? n : null;
}

int? _param(String? value) =>
    value == null || value.isEmpty ? null : int.tryParse(value);

class RouteFormScreen extends ConsumerStatefulWidget {
  const RouteFormScreen({super.key, this.idParam, this.vehicleParam});

  final String? idParam;
  final String? vehicleParam;

  @override
  ConsumerState<RouteFormScreen> createState() => _RouteFormState();
}

class _RouteFormState extends ConsumerState<RouteFormScreen> {
  late final int? _editingId = _param(widget.idParam);
  late final AppDatabase _db = ref.read(databaseProvider);
  late final _validator = LogValidator(
    db: _db,
    format: () => ref.read(appFormatProvider),
  );
  late final _guard = InactiveVehicleGuard(db: _db, adding: _editingId == null);

  int? _vehicleId;
  num _vehicleOdometer = 0;
  OdometerUnit? _odometerUnit;
  var _routeType = rt.RouteType.trip;
  int? _originId;
  var _startDate = todayIso();
  var _startTime = nowTime();
  final _startOdometer = TextEditingController();
  int? _destId;
  var _endDate = todayIso();
  var _endTime = nowTime();
  final _endOdometer = TextEditingController();
  final _rate = TextEditingController();
  var _cargoType = '';
  var _cargoItems = <ListItem>[];
  final _contractor = TextEditingController();
  var _unit = '';
  var _unitItems = <ListItem>[];
  var _reasonItems = <ListItem>[];
  final _amount = TextEditingController();
  final _weight = TextEditingController();
  final _volume = TextEditingController();
  final _freightValue = TextEditingController();
  final _installments = TextEditingController();
  int? _driverId;
  final _income = TextEditingController();
  final _driverPay = TextEditingController();
  var _reason = '';
  final _notes = TextEditingController();
  var _attachments = <String>[];
  var _errors = _Errors();
  var _saving = false;
  var _attachmentBusy = false;
  var _vehicles = <Vehicle>[];
  var _alive = true;

  late final _controllers = [
    _startOdometer,
    _endOdometer,
    _rate,
    _contractor,
    _amount,
    _weight,
    _volume,
    _freightValue,
    _installments,
    _income,
    _driverPay,
    _notes,
  ];

  @override
  void initState() {
    super.initState();
    // The totals below follow every keystroke, as legacy re-renders.
    for (final c in [
      _startOdometer,
      _endOdometer,
      _rate,
      _income,
      _driverPay,
    ]) {
      c.addListener(_rebuild);
    }
    _load();
  }

  void _rebuild() => setState(() {});

  @override
  void dispose() {
    _alive = false;
    _validator.dispose();
    _guard.dispose();
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _applyVehicle(Vehicle? vehicle) {
    if (vehicle == null) return;
    setState(() {
      _vehicleId = vehicle.id;
      _guard.watchVehicle(vehicle.id);
      _vehicleOdometer = vehicle.odometer;
      _odometerUnit = vehicle.odometerUnit;
      if (_editingId == null) {
        _startOdometer.text = vehicle.odometer > 0
            ? jsNumberString(vehicle.odometer + 1)
            : '';
        _endOdometer.text = '';
      }
    });
  }

  String _num(num? v) => v != null ? jsNumberString(v) : '';
  String _positive(num v) => v > 0 ? jsNumberString(v) : '';

  Future<void> _load() async {
    final vehiclesRepo = VehicleRepository(_db);
    final settings = ref.read(settingsRepositoryProvider);
    final list = await vehiclesRepo.all();
    if (!_alive) return;
    setState(() => _vehicles = list);
    final wanted = _param(widget.vehicleParam);
    var vehicle = wanted != null
        ? list.where((v) => v.id == wanted).firstOrNull
        : null;
    if (vehicle == null) {
      final lastId = await settings.lastVehicleId();
      vehicle =
          (lastId != null
              ? list.where((v) => v.id == lastId).firstOrNull
              : null) ??
          list.firstOrNull;
    }
    if (vehicle == null) {
      vehicle = await vehiclesRepo.primary();
      if (!_alive) return;
    }
    if (!_alive) return;
    _applyVehicle(vehicle);
    if (vehicle != null) settings.setLastVehicleId(vehicle.id);

    final lists = ListRepository(_db);
    final cargo = await lists.items(ListCategory.cargoType);
    final units = await lists.items(ListCategory.unit);
    final reasons = await lists.items(ListCategory.reason);
    if (!_alive) return;
    setState(() {
      _cargoItems = cargo;
      _unitItems = units;
      _reasonItems = reasons;
    });

    final editingId = _editingId;
    if (editingId == null) return;
    final route = await rt.RouteRepository(_db).byId(editingId);
    if (!_alive || route == null) return;
    _applyVehicle(list.where((v) => v.id == route.vehicleId).firstOrNull);
    setState(() {
      _routeType = route.routeType;
      _originId = route.originPlaceId;
      _startDate = route.startDate ?? todayIso();
      _startTime = route.startTime ?? '';
      _startOdometer.text = _num(route.startOdometer);
      _destId = route.destPlaceId;
      _endDate = route.endDate ?? todayIso();
      _endTime = route.endTime ?? '';
      _endOdometer.text = _num(route.endOdometer);
      _rate.text = route.total > 0 && route.distance > 0
          ? jsNumberString(jsRound(route.total / route.distance * 100) / 100)
          : '';
      _cargoType = route.cargoType ?? '';
      _contractor.text = route.contractor ?? '';
      _unit = route.unit ?? '';
      _amount.text = _positive(route.amount);
      _weight.text = _num(route.weight);
      _volume.text = _num(route.volume);
      _freightValue.text = _positive(route.freightValue);
      _installments.text = _num(route.installments);
      _driverId = route.driverId;
      _income.text = _positive(route.income);
      _driverPay.text = _positive(route.driverPay);
      _reason = route.reason ?? '';
      _notes.text = route.notes ?? '';
      _attachments = parseAttachments(route.attachments);
    });
  }

  num get _distance {
    final start = parseRouteNum(_startOdometer.text);
    final end = parseRouteNum(_endOdometer.text);
    return start != null && end != null
        ? (end - start < 0 ? 0 : end - start)
        : 0;
  }

  int? _idByName(List<ListItem> items, String name) => items
      .where((i) => i.name.toLowerCase() == name.trim().toLowerCase())
      .firstOrNull
      ?.id;

  Future<void> _save() async {
    if (_saving || _attachmentBusy) return;
    final l = AppLocalizations.of(context);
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

    final freight = _routeType == rt.RouteType.freight;
    final startOdo = parseRouteNum(_startOdometer.text);
    final endOdo = parseRouteNum(_endOdometer.text);
    final distance = _distance;
    final next = _Errors();
    if (!isValidIsoDate(_startDate)) {
      next.startDate = l.commonValidationInvalidDate;
    }
    if (_startTime.trim().isNotEmpty && !isValidTime(_startTime)) {
      next.startTime = l.commonValidationInvalidTime;
    }
    if (!isValidIsoDate(_endDate)) next.endDate = l.commonValidationInvalidDate;
    if (_endTime.trim().isNotEmpty && !isValidTime(_endTime)) {
      next.endTime = l.commonValidationInvalidTime;
    }
    if (_originId == null) {
      next.origin = l.maintenanceRouteFormSelectOriginError;
    }
    if (_destId == null) {
      next.destination = l.maintenanceRouteFormDestinationRequired;
    }
    if (startOdo == null || startOdo < 0) {
      next.odometer = l.maintenanceRouteFormStartOdoInvalid;
    } else if (endOdo == null || endOdo < 0) {
      next.odometer = l.maintenanceRouteFormEndOdoInvalid;
    } else if (endOdo <= startOdo) {
      next.odometer = l.commonValidationEndOdometerGreater;
    }
    final sd = _startDate.trim(), ed = _endDate.trim();
    final st = _startTime.trim(), et = _endTime.trim();
    if (next.startDate == null &&
        next.endDate == null &&
        (sd.compareTo(ed) > 0 ||
            (sd == ed &&
                st.isNotEmpty &&
                et.isNotEmpty &&
                et.compareTo(st) < 0))) {
      next.datetime = l.commonValidationEndBeforeStart;
    }
    final rateParsed = parseRouteNum(_rate.text);
    if (_rate.text.trim().isNotEmpty &&
        (rateParsed == null || rateParsed < 0)) {
      next.rate = l.maintenanceRouteFormRateInvalid;
    }
    final tripTotal = distance * (rateParsed ?? 0);
    if (freight) {
      if (_cargoType.trim().isEmpty) {
        next.cargoType = l.maintenanceRouteFormCargoRequired;
      }
      final freightParsed = parseRouteNum(_freightValue.text);
      if (_freightValue.text.trim().isNotEmpty &&
          (freightParsed == null || freightParsed < 0)) {
        next.freightValue = l.maintenanceRouteFormFreightInvalid;
      }
      final inst = _installments.text.trim().isEmpty
          ? null
          : jsNumber(_installments.text);
      if (inst != null && (inst != inst.truncate() || inst <= 0)) {
        next.installments = l.maintenanceRouteFormInstallmentsInvalid;
      }
    }
    setState(() => _errors = next);
    if (next.any) return;

    num? numeric(TextEditingController c) =>
        c.text.trim().isNotEmpty ? jsNumber(c.text) : null;
    if (!await _validator.validate(
      LogDraft(
        kind: LogKind.route,
        numericValues: {
          'income': numeric(_income),
          'driverPay': numeric(_driverPay),
          if (freight) ...{
            'amount': numeric(_amount),
            'weight': numeric(_weight),
            'volume': numeric(_volume),
            'freightValue': numeric(_freightValue),
          },
        },
        vehicleId: vehicleId,
        id: _editingId,
        date: _startDate,
        time: _startTime,
        endDate: _endDate,
        endTime: _endTime,
        category: _routeType.name,
        amount: tripTotal,
        startOdometer: startOdo,
        odometer: endOdo,
        distance: distance,
      ),
    )) {
      return;
    }

    setState(() => _saving = true);
    try {
      String? orNull(String s) => s.trim().isEmpty ? null : s.trim();
      final input = rt.RouteInput(
        vehicleId: vehicleId,
        routeType: _routeType,
        originPlaceId: _originId,
        startDate: sd,
        startTime: orNull(_startTime),
        startOdometer: startOdo,
        destPlaceId: _destId,
        endDate: ed,
        endTime: orNull(_endTime),
        endOdometer: endOdo,
        distance: distance,
        total: tripTotal,
        cargoType: freight ? orNull(_cargoType) : null,
        contractor: freight ? orNull(_contractor.text) : null,
        unit: freight ? orNull(_unit) : null,
        amount: freight ? (parseRouteNum(_amount.text) ?? 0) : 0,
        weight: freight ? parseRouteNum(_weight.text) : null,
        volume: freight ? parseRouteNum(_volume.text) : null,
        freightValue: freight ? (parseRouteNum(_freightValue.text) ?? 0) : 0,
        installments: freight && _installments.text.trim().isNotEmpty
            ? jsNumber(_installments.text).toInt()
            : null,
        driverId: _driverId,
        income: parseRouteNum(_income.text) ?? 0,
        driverPay: parseRouteNum(_driverPay.text) ?? 0,
        reason: orNull(_reason),
        notes: orNull(_notes.text),
        attachments: _attachments.isNotEmpty ? jsonEncode(_attachments) : null,
      );
      final repo = rt.RouteRepository(_db);
      final editingId = _editingId;
      if (editingId != null) {
        await repo.update(editingId, input);
      } else {
        await repo.create(input);
      }
      if (mounted) context.pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final f = ref.watch(appFormatProvider);
    final unitName = _odometerUnit?.name;
    final suffix = f.odometerUnitSuffix(unitName);
    final distance = _distance;
    final tripTotal = distance * (parseRouteNum(_rate.text) ?? 0);
    final incomeValue = parseRouteNum(_income.text) ?? 0;
    final driverPayValue = parseRouteNum(_driverPay.text) ?? 0;
    const decimal = TextInputType.numberWithOptions(decimal: true);
    Widget trio(List<Widget> fields) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: sp(3),
      children: [for (final w in fields) Expanded(child: w)],
    );

    return FormScreen(
      title: _editingId != null
          ? l.maintenanceRouteFormEdit
          : l.maintenanceRouteFormNew,
      overlays: [
        InactiveVehicleDialog(guard: _guard),
        LogValidationDialog(validator: _validator),
      ],
      children: [
        VehicleDropdown(
          vehicles: _vehicles,
          selectedId: _vehicleId,
          onSelect: (id, returned) {
            setState(
              () => _vehicles = withReturnedVehicle(_vehicles, id, returned),
            );
            final selected =
                returned ?? _vehicles.where((v) => v.id == id).firstOrNull;
            if (selected == null || (id == _vehicleId && returned == null)) {
              return;
            }
            setState(() => _errors = _Errors());
            _applyVehicle(selected);
            ref.read(settingsRepositoryProvider).setLastVehicleId(id);
          },
        ),
        LabeledGroup(
          label: l.maintenanceRouteFormRouteType,
          child: Container(
            padding: EdgeInsets.all(sp(1)),
            decoration: BoxDecoration(
              color: p.backgroundElevated,
              borderRadius: BorderRadius.circular(radiusXl),
            ),
            child: Row(
              spacing: sp(1),
              children: [
                for (final (type, label) in [
                  (rt.RouteType.trip, l.maintenanceRouteFormTrip),
                  (rt.RouteType.freight, l.maintenanceRouteFormFreight),
                ])
                  Expanded(
                    child: Semantics(
                      selected: type == _routeType,
                      child: Pressed(
                        opacity: 1,
                        semanticLabel: label,
                        onTap: () => setState(() => _routeType = type),
                        child: Container(
                          padding: EdgeInsets.symmetric(vertical: sp(2)),
                          decoration: BoxDecoration(
                            color: type == _routeType ? p.brand : null,
                            borderRadius: BorderRadius.circular(radiusLg),
                          ),
                          child: ExcludeSemantics(
                            child: Text(
                              label,
                              textAlign: TextAlign.center,
                              style: tw(
                                TwSize.sm,
                                type == _routeType
                                    ? TwWeight.semibold
                                    : TwWeight.regular,
                                type == _routeType
                                    ? p.onBrand
                                    : p.foregroundMuted,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        FieldGroup(
          rows: [
            [
              ListSelectField(
                label: l.maintenanceRouteFormOrigin,
                category: ListCategory.place,
                valueId: _originId,
                onChanged: (id, _) => setState(() => _originId = id),
                placeholder: l.maintenanceRouteFormSelectOrigin,
                error: _errors.origin,
              ),
            ],
            [
              DateField(
                label: l.commonDateTimeStartDate,
                value: _startDate,
                onChanged: (v) => setState(() => _startDate = v),
                error: _errors.startDate,
              ),
              TimeField(
                label: l.commonDateTimeStartTime,
                value: _startTime,
                onChanged: (v) => setState(() => _startTime = v),
                error: _errors.startTime,
              ),
            ],
            [
              AppFormField(
                odometerPad: true,
                label: l.maintenanceRouteFormStartOdometer,
                controller: _startOdometer,
                placeholder: 'e.g. 45000',
                keyboardType: TextInputType.number,
                error: _errors.odometer,
                hint: l.maintenanceRouteFormStartHint(
                  f.km(_vehicleOdometer, unitName),
                ),
                mono: true,
              ),
            ],
          ],
        ),
        FieldGroup(
          rows: [
            [
              ListSelectField(
                label: l.maintenanceRouteFormDestination,
                category: ListCategory.place,
                valueId: _destId,
                onChanged: (id, _) => setState(() => _destId = id),
                placeholder: l.maintenanceRouteFormSelectDestination,
                error: _errors.destination,
              ),
            ],
            [
              DateField(
                label: l.commonDateTimeEndDate,
                value: _endDate,
                onChanged: (v) => setState(() => _endDate = v),
                error: _errors.endDate,
              ),
              TimeField(
                label: l.commonDateTimeEndTime,
                value: _endTime,
                onChanged: (v) => setState(() => _endTime = v),
                error: _errors.endTime,
              ),
            ],
            [
              AppFormField(
                odometerPad: true,
                label: l.maintenanceRouteFormEndOdometer,
                controller: _endOdometer,
                placeholder: 'e.g. 45230',
                keyboardType: TextInputType.number,
                error: _errors.odometer,
                hint: distance > 0
                    ? l.maintenanceRouteFormDistanceValue(
                        f.integer(distance),
                        suffix,
                      )
                    : null,
                mono: true,
              ),
            ],
          ],
        ),
        if (_errors.datetime != null)
          Text(
            _errors.datetime!,
            style: tw(TwSize.xs, TwWeight.regular, p.danger),
          ),
        if (_routeType == rt.RouteType.trip) ...[
          AppFormField(
            label: l.maintenanceRouteFormValuePer(suffix),
            controller: _rate,
            placeholder: 'e.g. 0.50',
            keyboardType: decimal,
            error: _errors.rate,
            mono: true,
          ),
          Container(
            padding: EdgeInsets.all(sp(4)),
            decoration: BoxDecoration(
              color: p.brand.withValues(alpha: 0.1),
              border: Border.all(color: p.brand.withValues(alpha: 0.4)),
              borderRadius: BorderRadius.circular(radius2xl),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  l.maintenanceRouteFormTotal,
                  style: tw(TwSize.sm, TwWeight.medium, p.foregroundMuted),
                ),
                Text(
                  f.money(tripTotal),
                  style: tw(TwSize.x2l, TwWeight.bold, p.brand, mono: true),
                ),
              ],
            ),
          ),
        ] else ...[
          ListSelectField(
            label: l.maintenanceRouteFormCargoType,
            category: ListCategory.cargoType,
            valueId: _idByName(_cargoItems, _cargoType),
            onChanged: (_, item) => setState(() {
              _cargoType = item?.name ?? '';
              if (item != null && !_cargoItems.any((e) => e.id == item.id)) {
                _cargoItems = [..._cargoItems, item];
              }
            }),
            placeholder: l.maintenanceRouteFormSelectCargo,
            error: _errors.cargoType,
          ),
          AppFormField(
            label: l.maintenanceRouteFormContractor,
            controller: _contractor,
            placeholder: l.maintenanceRouteFormContractorPlaceholder,
            textCapitalization: TextCapitalization.words,
          ),
          ListSelectField(
            label: l.maintenanceRouteFormUnit,
            category: ListCategory.unit,
            valueId: _idByName(_unitItems, _unit),
            onChanged: (_, item) => setState(() {
              _unit = item?.name ?? '';
              if (item != null && !_unitItems.any((e) => e.id == item.id)) {
                _unitItems = [..._unitItems, item];
              }
            }),
            placeholder: l.maintenanceRouteFormSelectUnit,
          ),
          trio([
            AppFormField(
              label: l.maintenanceRouteFormAmount,
              controller: _amount,
              placeholder: 'e.g. 12',
              keyboardType: decimal,
              mono: true,
            ),
            AppFormField(
              label: l.maintenanceRouteFormWeight,
              controller: _weight,
              placeholder: 'e.g. 1500',
              keyboardType: decimal,
              mono: true,
            ),
            AppFormField(
              label: l.maintenanceRouteFormVolume,
              controller: _volume,
              placeholder: 'e.g. 8',
              keyboardType: decimal,
              mono: true,
            ),
          ]),
          AppFormField(
            label: l.maintenanceRouteFormFreightValue,
            controller: _freightValue,
            placeholder: l.maintenanceRouteFormFreightPlaceholder,
            keyboardType: decimal,
            error: _errors.freightValue,
            mono: true,
          ),
          AppFormField(
            label: l.maintenanceRouteFormInstallments,
            controller: _installments,
            placeholder: 'e.g. 3',
            keyboardType: TextInputType.number,
            error: _errors.installments,
            mono: true,
          ),
        ],
        ListSelectField(
          label: l.maintenanceRouteFormDriver,
          category: ListCategory.driver,
          valueId: _driverId,
          onChanged: (id, _) => setState(() => _driverId = id),
          placeholder: l.maintenanceRouteFormSelectDriver,
        ),
        trio([
          AppFormField(
            label: l.maintenanceRouteFormTripIncome,
            controller: _income,
            placeholder: 'e.g. 850',
            keyboardType: decimal,
            mono: true,
          ),
          AppFormField(
            label: l.maintenanceRouteFormDriverReimbursement,
            controller: _driverPay,
            placeholder: 'e.g. 300',
            keyboardType: decimal,
            hint: incomeValue > 0 || driverPayValue > 0
                ? l.maintenanceRouteFormTripNet(
                    f.money(incomeValue - driverPayValue),
                  )
                : null,
            mono: true,
          ),
        ]),
        ListSelectField(
          label: l.maintenanceRouteFormReason,
          category: ListCategory.reason,
          valueId: _idByName(_reasonItems, _reason),
          onChanged: (_, item) => setState(() {
            _reason = item?.name ?? '';
            if (item != null && !_reasonItems.any((e) => e.id == item.id)) {
              _reasonItems = [..._reasonItems, item];
            }
          }),
          placeholder: l.maintenanceRouteFormSelectReason,
        ),
        AppFormField(
          label: l.maintenanceRouteFormNote,
          controller: _notes,
          placeholder: l.maintenanceRouteFormNotePlaceholder,
          textCapitalization: TextCapitalization.sentences,
          maxLines: null,
          minLines: 3,
        ),
        AttachmentField(
          value: _attachments,
          onChanged: (v) => setState(() => _attachments = v),
          onBusyChanged: (busy) => setState(() => _attachmentBusy = busy),
        ),
        FormPrimaryButton(
          label: _saving
              ? l.commonSaving
              : _editingId != null
              ? l.commonSaveChanges
              : l.maintenanceRouteFormAddRoute,
          onTap: _saving || _attachmentBusy ? null : _save,
        ),
      ],
    );
  }
}
