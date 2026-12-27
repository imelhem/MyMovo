// Port of legacy-rn/src/app/log.tsx: the quick log, a fuel fill-up or an
// expense in one short form. Nothing in the app links here any more; deep
// links still can.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/ionicons.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/dates.dart';
import '../../core/js_number.dart';
import '../../data/logs/expenses.dart';
import '../../data/logs/fuel_logs.dart';
import '../../data/vehicles/vehicles.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/alert.dart';
import '../../shared/focus_task.dart';
import '../../shared/labels.dart';
import '../../shared/log_form/form_chrome.dart';
import '../../shared/widgets/form_fields.dart';
import '../../shared/widgets/segment_control.dart';
import '../../shared/widgets/tw.dart';
import '../../shared/widgets/vehicle_selector.dart';
import '../../app/router.dart';

const quickLogCategories = [
  'Fuel',
  'Maintenance',
  'Tolls',
  'Parking',
  'Insurance',
  'Cleaning',
  'Other',
];

enum QuickSynced { liters, price, cost }

/// Legacy `parseNum`: blank or non-finite is null.
num? parseQuickNum(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return null;
  final n = jsNumber(trimmed);
  return n.isFinite ? n : null;
}

/// Legacy `applyChange`: editing one of amount, price and total recomputes
/// one of the others. Price edits recompute whichever was derived last;
/// amount edits recompute the total; total edits recompute the amount.
({String liters, String price, String cost, QuickSynced derived})
applyQuickChange({
  required QuickSynced field,
  required String text,
  required String liters,
  required String price,
  required String cost,
  required QuickSynced derived,
}) {
  var derivedField = field == QuickSynced.price ? derived : QuickSynced.cost;
  if (field == QuickSynced.cost) derivedField = QuickSynced.liters;
  var nl = field == QuickSynced.liters ? text : liters;
  final np = field == QuickSynced.price ? text : price;
  var nc = field == QuickSynced.cost ? text : cost;
  final l = parseQuickNum(nl), p = parseQuickNum(np), c = parseQuickNum(nc);
  if (derivedField == QuickSynced.cost &&
      l != null &&
      l > 0 &&
      p != null &&
      p > 0) {
    nc = (l * p).toStringAsFixed(2);
  } else if (derivedField == QuickSynced.liters &&
      c != null &&
      c > 0 &&
      p != null &&
      p > 0) {
    nl = (c / p).toStringAsFixed(2);
  }
  return (liters: nl, price: np, cost: nc, derived: derivedField);
}

class LogScreen extends ConsumerStatefulWidget {
  const LogScreen({super.key, this.segmentParam, this.vehicleParam});

  final String? segmentParam;
  final String? vehicleParam;

  @override
  ConsumerState<LogScreen> createState() => _LogState();
}

class _LogState extends ConsumerState<LogScreen> with FocusTask<LogScreen> {
  late var _segment = widget.segmentParam == 'expense'
      ? SegmentValue.expenses
      : SegmentValue.fuel;
  var _vehicles = <Vehicle>[];
  Vehicle? _vehicle;

  var _date = todayIso();
  var _time = nowTime();
  final _odometer = TextEditingController();
  var _fuelType = '';
  final _liters = TextEditingController();
  final _price = TextEditingController();
  final _station = TextEditingController();
  var _fullTank = false;
  var _chargeMode = false;
  num? _lastOdometer;
  String? _lastDate;
  final _totalCost = TextEditingController();
  var _derived = QuickSynced.cost;

  final _category = TextEditingController();
  final _description = TextEditingController();
  final _amount = TextEditingController();
  final _discount = TextEditingController();
  final _expenseOdometer = TextEditingController();

  var _errors = <String, String>{};
  var _saving = false;
  var _segmentRequest = 0;

  int? get _lockedVehicleId {
    final v = widget.vehicleParam;
    return v != null && v.isNotEmpty ? jsNumber(v).toInt() : null;
  }

  @override
  String get focusPath => '/log';

  @override
  void dispose() {
    for (final c in [
      _odometer,
      _liters,
      _price,
      _station,
      _totalCost,
      _category,
      _description,
      _amount,
      _discount,
      _expenseOdometer,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Future<void> load(bool Function() isCurrent) async {
    final db = ref.read(databaseProvider);
    final settings = ref.read(settingsRepositoryProvider);
    final list = await VehicleRepository(db).all();
    if (!isCurrent()) return;
    setState(() => _vehicles = list);
    final lastId = await settings.lastVehicleId();
    if (!isCurrent()) return;
    final locked = _lockedVehicleId;
    final target =
        (locked != null
            ? list.where((v) => v.id == locked).firstOrNull
            : null) ??
        (lastId != null
            ? list.where((v) => v.id == lastId).firstOrNull
            : null) ??
        list.firstOrNull;
    _setVehicle(target);
  }

  /// Legacy's `vehicleId` effect plus the per-segment focus effects.
  void _setVehicle(Vehicle? vehicle) {
    setState(() => _vehicle = vehicle);
    if (vehicle != null) {
      ref.read(settingsRepositoryProvider).setLastVehicleId(vehicle.id);
    }
    _loadSegment();
  }

  Future<void> _loadSegment() async {
    final vehicle = _vehicle;
    if (vehicle == null) return;
    final request = ++_segmentRequest;
    bool current() => mounted && request == _segmentRequest;
    final db = ref.read(databaseProvider);
    if (_segment == SegmentValue.fuel) {
      if (vehicle.fuelType == 'Electric') {
        context.pushReplacement('/fuel-log-form?vehicleId=${vehicle.id}');
        return;
      }
      final latest = await FuelLogRepository(db).latest(vehicle.id);
      if (!current()) return;
      final reading = await VehicleRepository(db).latestOdometer(vehicle.id);
      if (!current()) return;
      final f = ref.read(appFormatProvider);
      setState(() {
        _lastOdometer = reading;
        if (reading != null && _odometer.text.isEmpty) {
          _odometer.text = jsNumberString(reading + 1);
        }
        _lastDate = latest?.date;
        if (latest?.pricePerLiter case final price?) {
          // Stored per litre; the field is per fill unit, at full precision.
          _price.text = formatFillAmount(f.pricePerFillUnit(price));
        }
        if (vehicle.fuelType case final type?) {
          _fuelType = type.startsWith('Hybrid') ? hybridBaseFuel(type) : type;
        }
        _chargeMode = false;
      });
    } else {
      final reading = await VehicleRepository(db).latestOdometer(vehicle.id);
      if (!current() || reading == null) return;
      if (_expenseOdometer.text.isEmpty) {
        setState(() => _expenseOdometer.text = jsNumberString(reading + 1));
      }
    }
  }

  void _selectVehicle(int id) =>
      _setVehicle(_vehicles.where((v) => v.id == id).firstOrNull);

  bool get _plugIn =>
      (_vehicle?.fuelType?.startsWith('Hybrid') ?? false) &&
      _vehicle?.isPluginHybrid == true;
  bool get _charge => _plugIn && _chargeMode;

  void _applyChange(QuickSynced field, String text) {
    final next = applyQuickChange(
      field: field,
      text: text,
      liters: _liters.text,
      price: _price.text,
      cost: _totalCost.text,
      derived: _derived,
    );
    void put(TextEditingController c, String value) {
      if (c.text != value) c.text = value;
    }

    setState(() {
      _derived = next.derived;
      put(_liters, next.liters);
      put(_price, next.price);
      put(_totalCost, next.cost);
    });
  }

  Future<bool> _needVehicle() async {
    if (_vehicle != null) return true;
    final l = AppLocalizations.of(context);
    await showAlert(
      context,
      l.maintenanceNoVehicle,
      l.maintenanceCreateVehicleFirst,
    );
    return false;
  }

  Future<void> _saveFuel() async {
    if (!await _needVehicle() || !mounted) return;
    final vehicle = _vehicle!;
    final l = AppLocalizations.of(context);
    final f = ref.read(appFormatProvider);
    final charge = _charge;
    final litersValue = parseQuickNum(_liters.text);
    final priceValue = parseQuickNum(_price.text);
    final costValue = parseQuickNum(_totalCost.text);
    final next = <String, String>{};
    if (!isValidIsoDate(_date)) {
      next['date'] = l.commonValidationInvalidDate;
    } else if (_lastDate != null && _date.trim().compareTo(_lastDate!) < 0) {
      next['date'] = l.maintenanceFuelFormDateBeforeLast(_lastDate!);
    }
    final odometerValue = _odometer.text.trim().isEmpty
        ? null
        : jsNumber(_odometer.text);
    if (odometerValue == null || odometerValue.isNaN) {
      next['odometer'] = l.maintenanceFuelFormOdometerRequired;
    } else if (_lastOdometer != null && odometerValue <= _lastOdometer!) {
      next['odometer'] = l.maintenanceFuelFormOdometerGreater(
        f.km(_lastOdometer!, vehicle.odometerUnit.name),
      );
    }
    if (!charge) {
      if (priceValue == null || priceValue <= 0) {
        next['price'] = l.maintenanceFuelFormPriceRequired;
      }
      if (litersValue == null || litersValue <= 0) {
        next['liters'] = l.maintenanceFuelFormAmountLitersGreater;
      }
    }
    if (charge) {
      if (costValue == null || costValue <= 0) {
        next['cost'] = l.maintenanceFuelFormChargingCostRequired;
      }
    } else if (costValue != null && costValue <= 0) {
      next['cost'] = l.maintenanceQuickLogTotalMustBeGreater;
    }
    setState(() => _errors = next);
    if (next.isNotEmpty) return;

    num? litersFinal = litersValue;
    final priceFinal = priceValue;
    num? costFinal = costValue;
    if (_derived == QuickSynced.cost &&
        priceFinal != null &&
        litersFinal != null) {
      costFinal = litersFinal * priceFinal;
    } else if (_derived == QuickSynced.liters &&
        priceFinal != null &&
        costFinal != null) {
      litersFinal = costFinal / priceFinal;
    }
    final station = _station.text.trim();
    final fuelType = _fuelType.trim();
    setState(() => _saving = true);
    try {
      await FuelLogRepository(ref.read(databaseProvider)).create(
        FuelLogInput(
          vehicleId: vehicle.id,
          date: _date.trim(),
          time: _time.trim().isEmpty ? null : _time.trim(),
          odometer: odometerValue,
          fuelType: charge ? 'Electric' : (fuelType.isEmpty ? null : fuelType),
          liters: charge
              ? 0
              : litersFinal != null
              ? f.toBaseLiters(litersFinal)
              : 0,
          cost: charge ? (costValue ?? 0) : (costFinal ?? 0),
          pricePerLiter: charge || priceFinal == null
              ? null
              : f.pricePerBaseLiter(priceFinal),
          fullTank: !charge && _fullTank,
          station: station.isEmpty ? null : station,
          // Repair metadata, as legacy writes it.
          fillUnitAtWrite: charge ? null : f.settings.fillUnit,
          conversionVersion: 1,
          updatedAt: DateTime.now().toUtc().toIso8601String(),
        ),
      );
      if (mounted) context.popOrHome();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _saveExpense() async {
    if (!await _needVehicle() || !mounted) return;
    final vehicle = _vehicle!;
    final l = AppLocalizations.of(context);
    final amountValue = jsParseFloat(_amount.text);
    final category = _category.text.trim();
    final next = <String, String>{};
    if (!isValidIsoDate(_date)) next['date'] = l.commonValidationInvalidDate;
    if (category.isEmpty) {
      next['category'] = l.maintenanceQuickLogCategoryRequired;
    }
    if (amountValue.isNaN || amountValue <= 0) {
      next['amount'] = l.maintenanceQuickLogAmountGreater;
    }
    final discountText = _discount.text.trim();
    final discountValue = discountText.isEmpty ? 0.0 : jsNumber(discountText);
    if (discountText.isNotEmpty && (discountValue.isNaN || discountValue < 0)) {
      next['expenseDiscount'] = l.commonValidationInvalidDiscount;
    } else if (discountValue >= amountValue) {
      next['expenseDiscount'] = l.maintenanceQuickLogDiscountExceedsAmount;
    }
    final odometerText = _expenseOdometer.text.trim();
    final odometerValue = odometerText.isEmpty ? null : jsNumber(odometerText);
    if (odometerValue != null && (odometerValue.isNaN || odometerValue < 0)) {
      next['expenseOdometer'] = l.commonValidationInvalidOdometer;
    }
    setState(() => _errors = next);
    if (next.isNotEmpty) return;

    final description = _description.text.trim();
    setState(() => _saving = true);
    try {
      await ExpenseRepository(ref.read(databaseProvider)).create(
        ExpenseInput(
          vehicleId: vehicle.id,
          date: _date.trim(),
          time: _time.trim().isEmpty ? null : _time.trim(),
          category: category,
          categories: [category],
          items: [(category: category, amount: amountValue)],
          description: description.isEmpty ? null : description,
          amount: amountValue - discountValue,
          discount: discountValue,
          odometer: odometerValue,
        ),
      );
      if (mounted) context.popOrHome();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final fuel = _segment == SegmentValue.fuel;
    final f = ref.watch(appFormatProvider);
    final totalCost = parseQuickNum(_totalCost.text) ?? 0;
    final amountValue = jsParseFloat(_amount.text);
    final showTotal = fuel
        ? totalCost > 0
        : !amountValue.isNaN && amountValue > 0;
    return Scaffold(
      backgroundColor: p.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(sp(4), sp(4), sp(4), sp(2)),
              child: Row(
                spacing: sp(2),
                children: [
                  Pressed(
                    opacity: 0.7,
                    semanticLabel: l.commonBack,
                    onTap: () => context.popOrHome(),
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: p.card,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        rtl ? Ionicons.chevronForward : Ionicons.chevronBack,
                        size: 22,
                        color: p.foreground,
                      ),
                    ),
                  ),
                  Semantics(
                    header: true,
                    child: Text(
                      l.maintenanceQuickLogTitle,
                      style: tw(
                        TwSize.x2l,
                        TwWeight.bold,
                        p.foreground,
                      ).copyWith(fontSize: 28),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.manual,
                padding: EdgeInsets.fromLTRB(sp(4), sp(4), sp(4), 32 + sp(4)),
                children: [
                  for (final child in [
                    SegmentControl(
                      value: _segment,
                      onChanged: (v) {
                        setState(() => _segment = v);
                        _loadSegment();
                      },
                    ),
                    if (_lockedVehicleId != null)
                      _lockedVehicle(p, l)
                    else
                      VehicleSelector(
                        vehicles: _vehicles,
                        selectedId: _vehicle?.id,
                        onSelect: _selectVehicle,
                      ),
                    if (!fuel)
                      DateTimeRow(date: _dateField(l), time: _timeField(l)),
                    if (fuel)
                      ..._fuelFields(p, l, f)
                    else
                      ..._expenseFields(p, l),
                    // Fuel shows its total in the accent Total cost field.
                    if (showTotal && !fuel)
                      Container(
                        padding: EdgeInsets.all(sp(5)),
                        decoration: BoxDecoration(
                          color: p.amberFill,
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              fuel
                                  ? l.maintenanceQuickLogTotalCost
                                  : l.maintenanceQuickLogAmount,
                              style: tw(
                                TwSize.base,
                                TwWeight.medium,
                                p.onAmberFill,
                              ),
                            ),
                            Text(
                              f.money(fuel ? totalCost : amountValue),
                              style: tw(
                                TwSize.x2l,
                                TwWeight.bold,
                                p.onAmberFill,
                                mono: true,
                              ).copyWith(fontSize: 30),
                            ),
                          ],
                        ),
                      ),
                    Pressed(
                      opacity: 0.9,
                      onTap: _saving
                          ? null
                          : () => fuel ? _saveFuel() : _saveExpense(),
                      child: Container(
                        alignment: Alignment.center,
                        constraints: const BoxConstraints(minHeight: 56),
                        padding: EdgeInsets.symmetric(vertical: sp(4)),
                        decoration: BoxDecoration(
                          color: p.brand,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Text(
                          _saving ? l.commonSaving : l.commonSaveLog,
                          style: tw(TwSize.lg, TwWeight.semibold, p.onBrand),
                        ),
                      ),
                    ),
                  ])
                    Padding(
                      padding: EdgeInsets.only(bottom: sp(4)),
                      child: child,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _lockedVehicle(AppPalette p, AppLocalizations l) => Container(
    padding: EdgeInsets.symmetric(horizontal: sp(4), vertical: sp(3)),
    decoration: BoxDecoration(
      color: p.card,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          l.maintenanceQuickLogVehicle,
          style: tw(TwSize.sm, TwWeight.medium, p.foregroundMuted),
        ),
        Text(
          _vehicle?.displayName ?? '—',
          style: tw(TwSize.base, TwWeight.semibold, p.foreground),
        ),
      ],
    ),
  );

  /// App UI design: the shared borderless pill.
  Widget _pill(AppPalette p, String label, bool active, VoidCallback onTap) =>
      ChoicePill(label: label, active: active, onTap: onTap);

  Widget _dateField(AppLocalizations l) => DateField(
    label: l.commonDateTimeDate,
    value: _date,
    onChanged: (v) => setState(() => _date = v),
    error: _errors['date'],
  );

  Widget _timeField(AppLocalizations l) => TimeField(
    label: l.commonDateTimeTime,
    value: _time,
    onChanged: (v) => setState(() => _time = v),
  );

  List<Widget> _fuelFields(AppPalette p, AppLocalizations l, AppFormat f) {
    final vehicle = _vehicle;
    final charge = _charge;
    final hybrid = vehicle?.fuelType?.startsWith('Hybrid') ?? false;
    final baseFuel = hybridBaseFuel(vehicle?.fuelType);
    final fill = f.fillUnitSuffix;
    return [
      if (hybrid)
        _plugIn
            ? LabeledGroup(
                label: l.maintenanceFuelFormMode,
                child: PillWrap(
                  children: [
                    for (final charging in [false, true])
                      _pill(
                        p,
                        charging
                            ? l.maintenanceFuelFormElectricCharge
                            : l.maintenanceFuelFormFuelFillup,
                        charging == charge,
                        () => setState(() {
                          _chargeMode = charging;
                          _fuelType = charging ? 'Electric' : baseFuel;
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
                      () {
                        final active =
                            option == _fuelType ||
                            (_fuelType.isEmpty && option == vehicle?.fuelType);
                        return _pill(
                          p,
                          fuelTypeLabel(l, option),
                          active,
                          () =>
                              setState(() => _fuelType = active ? '' : option),
                        );
                      }(),
                  ],
                ),
              ),
      // App UI design: when, how far and how much in one card; the total
      // on the accent fill.
      FieldGroup(
        rows: [
          [_dateField(l), _timeField(l)],
          [
            AppFormField(
              odometerPad: true,
              label: l.maintenanceFuelFormOdometerWithUnit(
                f.odometerUnitSuffix(vehicle?.odometerUnit.name),
              ),
              controller: _odometer,
              placeholder: 'e.g. 45000',
              keyboardType: TextInputType.number,
              error: _errors['odometer'],
              hint: _lastOdometer != null
                  ? l.maintenanceFuelFormLastRecorded(
                      f.km(_lastOdometer!, vehicle?.odometerUnit.name),
                    )
                  : null,
              mono: true,
            ),
          ],
          if (!charge)
            [
              AppFormField(
                label: l.maintenanceFuelFormAmountWithUnit(fill),
                controller: _liters,
                onChanged: (t) => _applyChange(QuickSynced.liters, t),
                placeholder: 'e.g. 42.5',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                error: _errors['liters'],
                mono: true,
              ),
              AppFormField(
                label: l.maintenanceFuelFormPricePerUnitLabel(fill),
                controller: _price,
                onChanged: (t) => _applyChange(QuickSynced.price, t),
                placeholder: 'e.g. 1.85',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                error: _errors['price'],
                hint: l.maintenanceQuickLogPriceHint,
                mono: true,
              ),
            ],
          [
            AppFormField(
              label: l.maintenanceFuelFormStationName,
              controller: _station,
              placeholder: l.maintenanceFuelFormStationPlaceholder,
              textCapitalization: TextCapitalization.words,
            ),
          ],
          if (!charge)
            [
              Padding(
                padding: EdgeInsets.fromLTRB(sp(4), sp(2), sp(3), sp(2)),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        l.maintenanceFuelFormFullTank,
                        style: tw(TwSize.base, TwWeight.regular, p.foreground),
                      ),
                    ),
                    Switch(
                      value: _fullTank,
                      onChanged: (v) => setState(() => _fullTank = v),
                      activeTrackColor: p.brand,
                      inactiveTrackColor: p.border,
                      thumbColor: const WidgetStatePropertyAll(
                        Color(0xFFFFFFFF),
                      ),
                      trackOutlineColor: const WidgetStatePropertyAll(
                        Color(0x00000000),
                      ),
                    ),
                  ],
                ),
              ),
            ],
        ],
      ),
      AppFormField(
        label: charge
            ? l.maintenanceFuelFormChargingCost
            : l.maintenanceFuelFormTotalCost,
        controller: _totalCost,
        onChanged: (t) => _applyChange(QuickSynced.cost, t),
        placeholder: charge ? 'e.g. 12.50' : 'e.g. 78.50',
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        error: _errors['cost'],
        hint: charge
            ? l.maintenanceFuelFormChargingCostHint
            : l.maintenanceFuelFormCalculatedHint,
        accent: true,
        mono: true,
      ),
    ];
  }

  String _categoryLabel(AppLocalizations l, String key) => switch (key) {
    'Fuel' => l.maintenanceQuickLogCategoriesFuel,
    'Maintenance' => l.maintenanceQuickLogCategoriesMaintenance,
    'Tolls' => l.maintenanceQuickLogCategoriesTolls,
    'Parking' => l.maintenanceQuickLogCategoriesParking,
    'Insurance' => l.maintenanceQuickLogCategoriesInsurance,
    'Cleaning' => l.maintenanceQuickLogCategoriesCleaning,
    'Other' => l.maintenanceQuickLogCategoriesOther,
    _ => key,
  };

  List<Widget> _expenseFields(AppPalette p, AppLocalizations l) {
    final categoryError = _errors['category'];
    final vehicle = _vehicle;
    return [
      LabeledGroup(
        label: l.maintenanceQuickLogCategory,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: sp(1.5),
          children: [
            PillWrap(
              children: [
                for (final option in quickLogCategories)
                  _pill(
                    p,
                    _categoryLabel(l, option),
                    option == _category.text,
                    () => setState(() => _category.text = option),
                  ),
              ],
            ),
            TextField(
              controller: _category,
              onChanged: (_) => setState(() {}),
              textCapitalization: TextCapitalization.words,
              style: tw(TwSize.base, TwWeight.regular, p.foreground),
              cursorColor: p.brand,
              decoration: InputDecoration(
                isDense: true,
                filled: true,
                fillColor: p.card,
                hintText: l.maintenanceQuickLogCustomCategory,
                hintStyle: tw(TwSize.base, TwWeight.regular, p.foregroundMuted),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: sp(4),
                  vertical: sp(3),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: categoryError != null
                      ? BorderSide(color: p.danger)
                      : BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: categoryError != null
                      ? BorderSide(color: p.danger)
                      : BorderSide.none,
                ),
              ),
            ),
            if (categoryError != null)
              Text(
                categoryError,
                style: tw(TwSize.xs, TwWeight.regular, p.danger),
              ),
          ],
        ),
      ),
      FieldGroup(
        rows: [
          [
            AppFormField(
              label: l.maintenanceQuickLogDescription,
              controller: _description,
              placeholder: l.maintenanceQuickLogDescriptionPlaceholder,
              textCapitalization: TextCapitalization.sentences,
            ),
          ],
          [
            AppFormField(
              label: l.maintenanceQuickLogAmount,
              controller: _amount,
              onChanged: (_) => setState(() {}),
              placeholder: l.maintenanceQuickLogAmountPlaceholder,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              error: _errors['amount'],
              mono: true,
            ),
            AppFormField(
              label: l.maintenanceQuickLogDiscount,
              controller: _discount,
              placeholder: l.maintenanceExpenseFormDiscountPlaceholder,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              error: _errors['expenseDiscount'],
              mono: true,
            ),
          ],
          [
            AppFormField(
              odometerPad: true,
              label: l.maintenanceQuickLogOdometer,
              controller: _expenseOdometer,
              placeholder: l.maintenanceExpenseFormOdometerPlaceholder,
              keyboardType: TextInputType.number,
              error: _errors['expenseOdometer'],
              hint: vehicle != null
                  ? l.maintenanceQuickLogVehicleOdometer(
                      jsNumberString(vehicle.odometer),
                    )
                  : null,
              mono: true,
            ),
          ],
        ],
      ),
    ];
  }
}
