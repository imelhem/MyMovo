// Port of legacy-rn/src/app/route-form.tsx: a trip (distance × rate) or a
// freight run, with income and driver pay.
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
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
import '../../shared/widgets/card_segments.dart';
import '../../shared/log_form/inactive_vehicle_guard.dart';
import '../../shared/log_form/log_validator.dart';
import '../../shared/widgets/attachment_field.dart';
import '../../shared/widgets/form_fields.dart';
import '../../shared/widgets/list_select_field.dart';
import '../../shared/widgets/tw.dart';
import '../../shared/widgets/vehicle_dropdown.dart';
import '../../app/router.dart';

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
      if (mounted) context.popOrHome();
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
        CardSegments(
          semanticLabel: l.maintenanceRouteFormRouteType,
          options: [
            (rt.RouteType.trip, l.maintenanceRouteFormTrip),
            (rt.RouteType.freight, l.maintenanceRouteFormFreight),
          ],
          selected: _routeType,
          onSelect: (type) => setState(() => _routeType = type),
        ),
        // App UI design: a rail joins the start and end cards.
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _RailStop(
              first: true,
              color: p.brand,
              child: FieldGroup(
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
            ),
            _RailStop(
              first: false,
              color: p.brand,
              endColor: p.danger,
              child: FieldGroup(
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
            ),
          ],
        ),
        if (_errors.datetime != null)
          Text(
            _errors.datetime!,
            style: tw(TwSize.xs, TwWeight.regular, p.danger),
          ),
        _DistanceCard(
          label: l.maintenanceActivityDistance,
          value: '${f.integer(distance)} $suffix',
        ),
        if (_routeType == rt.RouteType.trip) ...[
          FieldGroup(
            rows: [
              [
                AppFormField(
                  label: l.maintenanceRouteFormValuePer(suffix),
                  controller: _rate,
                  placeholder: 'e.g. 0.50',
                  keyboardType: decimal,
                  error: _errors.rate,
                  mono: true,
                ),
              ],
              [
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: sp(4),
                    vertical: sp(3.5),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        l.maintenanceRouteFormTotal,
                        style: tw(
                          TwSize.sm,
                          TwWeight.regular,
                          p.foregroundMuted,
                        ),
                      ),
                      Text(
                        f.money(tripTotal),
                        style: tw(
                          TwSize.xl,
                          TwWeight.bold,
                          p.foreground,
                          mono: true,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ] else ...[
          // App UI design: the freight details in grouped cards.
          FieldGroup(
            rows: [
              [
                ListSelectField(
                  label: l.maintenanceRouteFormCargoType,
                  category: ListCategory.cargoType,
                  valueId: _idByName(_cargoItems, _cargoType),
                  onChanged: (_, item) => setState(() {
                    _cargoType = item?.name ?? '';
                    if (item != null &&
                        !_cargoItems.any((e) => e.id == item.id)) {
                      _cargoItems = [..._cargoItems, item];
                    }
                  }),
                  placeholder: l.maintenanceRouteFormSelectCargo,
                  error: _errors.cargoType,
                ),
              ],
              [
                AppFormField(
                  label: l.maintenanceRouteFormContractor,
                  controller: _contractor,
                  placeholder: l.maintenanceRouteFormContractorPlaceholder,
                  textCapitalization: TextCapitalization.words,
                ),
              ],
              [
                ListSelectField(
                  label: l.maintenanceRouteFormUnit,
                  category: ListCategory.unit,
                  valueId: _idByName(_unitItems, _unit),
                  onChanged: (_, item) => setState(() {
                    _unit = item?.name ?? '';
                    if (item != null &&
                        !_unitItems.any((e) => e.id == item.id)) {
                      _unitItems = [..._unitItems, item];
                    }
                  }),
                  placeholder: l.maintenanceRouteFormSelectUnit,
                ),
              ],
            ],
          ),
          FieldGroup(
            rows: [
              [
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
              ],
            ],
          ),
          FieldGroup(
            rows: [
              [
                AppFormField(
                  label: l.maintenanceRouteFormFreightValue,
                  controller: _freightValue,
                  placeholder: l.maintenanceRouteFormFreightPlaceholder,
                  keyboardType: decimal,
                  error: _errors.freightValue,
                  mono: true,
                ),
              ],
              [
                AppFormField(
                  label: l.maintenanceRouteFormInstallments,
                  controller: _installments,
                  placeholder: 'e.g. 3',
                  keyboardType: TextInputType.number,
                  error: _errors.installments,
                  mono: true,
                ),
              ],
            ],
          ),
        ],
        FieldGroup(
          rows: [
            [
              ListSelectField(
                label: l.maintenanceRouteFormDriver,
                category: ListCategory.driver,
                valueId: _driverId,
                onChanged: (id, _) => setState(() => _driverId = id),
                placeholder: l.maintenanceRouteFormSelectDriver,
              ),
            ],
            [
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
            ],
            [
              ListSelectField(
                label: l.maintenanceRouteFormReason,
                category: ListCategory.reason,
                valueId: _idByName(_reasonItems, _reason),
                onChanged: (_, item) => setState(() {
                  _reason = item?.name ?? '';
                  if (item != null &&
                      !_reasonItems.any((e) => e.id == item.id)) {
                    _reasonItems = [..._reasonItems, item];
                  }
                }),
                placeholder: l.maintenanceRouteFormSelectReason,
              ),
            ],
            [
              AppFormField(
                label: l.maintenanceRouteFormNote,
                controller: _notes,
                placeholder: l.maintenanceRouteFormNotePlaceholder,
                textCapitalization: TextCapitalization.sentences,
                maxLines: null,
                minLines: 3,
              ),
            ],
          ],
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

/// One end of the route: a dot on the rail, beside its card.
class _RailStop extends StatelessWidget {
  const _RailStop({
    required this.first,
    required this.color,
    required this.child,
    this.endColor,
  });

  final bool first;
  final Color color;
  final Color? endColor;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final dotColor = endColor ?? color;
    final dot = Container(
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        color: p.card,
        shape: BoxShape.circle,
        border: Border.all(color: dotColor, width: 4),
      ),
    );
    final line = Container(width: 3, color: color);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          SizedBox(
            width: 22,
            child: Column(
              children: first
                  ? [const SizedBox(height: 24), dot, Expanded(child: line)]
                  : [SizedBox(height: 24, child: line), dot, const Spacer()],
            ),
          ),
          Expanded(
            child: Padding(
              // The gap to the next stop sits inside, so the rail runs on.
              padding: EdgeInsets.only(bottom: first ? sp(3) : 0),
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}

/// The trip's distance, on the brand fill.
class _DistanceCard extends StatelessWidget {
  const _DistanceCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: sp(5), vertical: sp(4.5)),
      decoration: BoxDecoration(
        color: p.brand,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: tw(TwSize.base, TwWeight.medium, p.onBrand),
            ),
          ),
          Text(
            value,
            style: tw(TwSize.x2l, TwWeight.bold, p.onBrand, mono: true),
          ),
        ],
      ),
    );
  }
}
