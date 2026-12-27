// Port of legacy-rn/src/app/income-form.tsx.
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/ionicons.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/dates.dart';
import '../../core/js_number.dart';
import '../../data/db/database.dart' show AppDatabase;
import '../../data/lists/lists.dart';
import '../../data/logs/incomes.dart';
import '../../data/logs/routes.dart' as rt;
import '../../data/validation/log_validation.dart';
import '../../data/vehicles/vehicles.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/alert.dart';
import '../../shared/log_form/form_chrome.dart';
import '../../shared/log_form/type_cost_fields.dart';
import '../../shared/log_form/inactive_vehicle_guard.dart';
import '../../shared/log_form/log_validator.dart';
import '../../shared/widgets/attachment_field.dart';
import '../../shared/widgets/form_fields.dart';
import '../../shared/widgets/list_select_field.dart';
import '../../shared/widgets/tw.dart';
import '../../shared/widgets/vehicle_dropdown.dart';
import '../../app/router.dart';
import 'share_record.dart';

class _Errors {
  String? date, time, source, amount, odometer;
  bool get any => [date, time, source, amount, odometer].any((e) => e != null);
}

/// Legacy `parseNum`: null when empty or not a finite JS number.
num? _parseNum(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return null;
  final n = jsNumber(trimmed);
  return n.isFinite ? n : null;
}

int? _param(String? value) =>
    value == null || value.isEmpty ? null : int.tryParse(value);

/// `maintenance.income.routeLabel` for one route.
String _routeLabel(AppLocalizations l, rt.Route route) =>
    l.maintenanceIncomeRouteLabel(
      route.endDate ?? route.startDate ?? '',
      jsNumberString(route.distance),
    );

class IncomeFormScreen extends ConsumerStatefulWidget {
  const IncomeFormScreen({super.key, this.idParam, this.vehicleParam});

  final String? idParam;
  final String? vehicleParam;

  @override
  ConsumerState<IncomeFormScreen> createState() => _IncomeFormState();
}

class _IncomeFormState extends ConsumerState<IncomeFormScreen> {
  late final int? _editingId = _param(widget.idParam);
  late final AppDatabase _db = ref.read(databaseProvider);
  late final _validator = LogValidator(
    db: _db,
    format: () => ref.read(appFormatProvider),
  );
  late final _guard = InactiveVehicleGuard(db: _db, adding: _editingId == null);

  Vehicle? _vehicle;
  num? _lastReading;
  var _date = todayIso();
  var _time = nowTime();
  var _source = '';

  /// Source chips shown so far, so an unpicked one stays in place.
  final _shownSources = <String, String>{};
  final _description = TextEditingController();
  final _amount = TextEditingController();
  int? _driverId;
  int? _routeId;
  var _routes = <rt.Route>[];
  final _odometer = TextEditingController();
  var _paymentMethod = '';
  var _paymentItems = <ListItem>[];
  var _sources = <ListItem>[];
  final _notes = TextEditingController();
  var _errors = _Errors();
  var _saving = false;
  var _attachmentBusy = false;
  var _attachments = <String>[];
  var _vehicleRequest = 0;
  var _vehicleLoading = false;
  var _vehicles = <Vehicle>[];
  var _alive = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _alive = false;
    _vehicleRequest++;
    _validator.dispose();
    _guard.dispose();
    for (final c in [_description, _amount, _odometer, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _applyVehicle(Vehicle? selected) async {
    setState(() {
      _vehicle = selected;
      _guard.watchVehicle(selected?.id);
      _routes = [];
      _lastReading = null;
    });
    if (selected == null) return;
    final request = ++_vehicleRequest;
    setState(() => _vehicleLoading = true);
    try {
      final reading = await VehicleRepository(_db).latestOdometer(selected.id);
      final routeList = await rt.RouteRepository(_db).list(selected.id);
      if (request != _vehicleRequest || !mounted) return;
      setState(() {
        _lastReading = reading;
        _routes = routeList;
        if (_editingId == null) {
          _odometer.text = reading != null ? jsNumberString(reading + 1) : '';
        }
      });
    } finally {
      if (request == _vehicleRequest && mounted) {
        setState(() => _vehicleLoading = false);
      }
    }
  }

  Future<void> _load() async {
    final vehiclesRepo = VehicleRepository(_db);
    final settings = ref.read(settingsRepositoryProvider);
    final list = await vehiclesRepo.all();
    if (!_alive) return;
    setState(() => _vehicles = list);
    final wanted = _param(widget.vehicleParam);
    var found = wanted != null
        ? list.where((v) => v.id == wanted).firstOrNull
        : null;
    if (found == null) {
      final lastId = await settings.lastVehicleId();
      found = lastId != null
          ? list.where((v) => v.id == lastId).firstOrNull
          : null;
    }
    found ??= list.firstOrNull ?? await vehiclesRepo.primary();
    if (!_alive) return;
    if (found != null) settings.setLastVehicleId(found.id);
    await _applyVehicle(found);
    final lists = ListRepository(_db);
    final sourceItems = await lists.items(ListCategory.incomeSource);
    if (!_alive) return;
    setState(() => _sources = sourceItems);
    final methods = await lists.items(ListCategory.paymentMethod);
    if (!_alive) return;
    setState(() => _paymentItems = methods);
    final editingId = _editingId;
    if (editingId == null) return;
    final income = await IncomeRepository(_db).byId(editingId);
    if (!_alive || income == null) return;
    await _applyVehicle(
      list.where((v) => v.id == income.vehicleId).firstOrNull,
    );
    if (!_alive) return;
    setState(() {
      _attachments = parseAttachments(income.attachments);
      _date = income.date;
      _time = income.time ?? '';
      _source = income.source;
      _description.text = income.description ?? '';
      _amount.text = income.amount > 0 ? jsNumberString(income.amount) : '';
      _driverId = income.driverId;
      _routeId = income.routeId;
      _odometer.text = income.odometer != null
          ? jsNumberString(income.odometer!)
          : '';
      _paymentMethod = income.paymentMethod ?? '';
      _notes.text = income.notes ?? '';
    });
  }

  int? _idByName(List<ListItem> items, String name) => items
      .where((i) => i.name.toLowerCase() == name.trim().toLowerCase())
      .firstOrNull
      ?.id;

  Future<void> _save() async {
    if (_saving || _vehicleLoading || _attachmentBusy) return;
    final l = AppLocalizations.of(context);
    final vehicle = _vehicle;
    if (vehicle == null) {
      await showAlert(
        context,
        l.maintenanceNoVehicle,
        l.maintenanceCreateVehicleFirst,
      );
      return;
    }
    if (!await _guard.ensureVehicleActive()) return;
    final next = _Errors();
    if (!isValidIsoDate(_date)) next.date = l.commonValidationInvalidDate;
    if (_time.trim().isNotEmpty && !isValidTime(_time)) {
      next.time = l.commonValidationInvalidTime;
    }
    final amountValue = _parseNum(_amount.text);
    if (amountValue == null || amountValue <= 0) {
      next.amount = l.maintenanceIncomeAmountRequired;
    }
    final odometerText = _odometer.text.trim();
    final odometerValue = odometerText.isEmpty ? null : _parseNum(odometerText);
    if (odometerText.isNotEmpty &&
        (odometerValue == null || odometerValue < 0)) {
      next.odometer = l.commonValidationInvalidOdometer;
    }
    setState(() => _errors = next);
    if (next.any) return;

    if (!await _validator.validate(
      LogDraft(
        kind: LogKind.income,
        vehicleId: vehicle.id,
        id: _editingId,
        date: _date,
        time: _time,
        category: _source,
        amount: amountValue,
        odometer: odometerValue,
      ),
    )) {
      return;
    }

    setState(() => _saving = true);
    try {
      String? orNull(String s) => s.trim().isEmpty ? null : s.trim();
      final input = IncomeInput(
        vehicleId: vehicle.id,
        date: _date.trim(),
        time: orNull(_time),
        source: _source.trim(),
        description: orNull(_description.text),
        amount: amountValue ?? 0,
        routeId: _routeId,
        driverId: _driverId,
        odometer: odometerValue,
        paymentMethod: orNull(_paymentMethod),
        attachments: _attachments.isNotEmpty ? jsonEncode(_attachments) : null,
        notes: orNull(_notes.text),
      );
      final repo = IncomeRepository(_db);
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
    final unit = _vehicle?.odometerUnit;
    final selectedRoute = _routes.where((r) => r.id == _routeId).firstOrNull;
    return FormScreen(
      title: _editingId != null
          ? l.maintenanceIncomeEdit
          : l.maintenanceIncomeNew,
      actions: [
        if (_editingId case final id?)
          ShareRecordButton(kind: ShareRecordKind.income, id: id),
      ],
      overlays: [
        InactiveVehicleDialog(guard: _guard),
        LogValidationDialog(validator: _validator),
      ],
      children: [
        VehicleDropdown(
          vehicles: _vehicles,
          selectedId: _vehicle?.id,
          onSelect: (id, returned) {
            setState(
              () => _vehicles = withReturnedVehicle(_vehicles, id, returned),
            );
            final selected =
                returned ?? _vehicles.where((v) => v.id == id).firstOrNull;
            if (selected == null || (id == _vehicle?.id && returned == null)) {
              return;
            }
            setState(() {
              _errors = _Errors();
              _routeId = null;
            });
            _applyVehicle(selected);
            ref.read(settingsRepositoryProvider).setLastVehicleId(id);
          },
        ),
        // App UI design: the amount as the hero, the source as chips, then
        // the details in two cards.
        _AmountHero(
          label: l.maintenanceIncomeAmount,
          controller: _amount,
          error: _errors.amount,
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: sp(2),
          children: [
            Text(
              l.maintenanceIncomeSource,
              style: tw(TwSize.sm, TwWeight.semibold, p.foregroundMuted),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final name in typeChipNames(
                  listed: [for (final s in _sources) s.name],
                  extras: const [],
                  selected: [if (_source.trim().isNotEmpty) _source.trim()],
                  shown: _shownSources,
                  last: 'Other',
                ))
                  TypeChip(
                    label: name,
                    selected:
                        name.toLowerCase() == _source.trim().toLowerCase(),
                    onTap: () => setState(
                      () => _source =
                          name.toLowerCase() == _source.trim().toLowerCase()
                          ? ''
                          : name,
                    ),
                  ),
                ListSelectField(
                  label: l.maintenanceIncomeSource,
                  category: ListCategory.incomeSource,
                  valueId: _idByName(_sources, _source),
                  onChanged: (_, item) => setState(() {
                    _source = item?.name ?? '';
                    if (item != null && !_sources.any((e) => e.id == item.id)) {
                      _sources = [..._sources, item];
                    }
                  }),
                  trigger: (open) => TypeChip(
                    label: l.expenseFormNewType,
                    semanticLabel: l.maintenanceIncomeSource,
                    selected: false,
                    onTap: open,
                  ),
                ),
              ],
            ),
            if (_errors.source != null)
              Text(
                _errors.source!,
                style: tw(TwSize.xs, TwWeight.regular, p.danger),
              ),
          ],
        ),
        FieldGroup(
          rows: [
            [
              AppFormField(
                label: l.maintenanceIncomeDescription,
                controller: _description,
                placeholder: l.maintenanceIncomeDescriptionPlaceholder,
                textCapitalization: TextCapitalization.sentences,
              ),
            ],
            [
              DateField(
                label: l.commonDateTimeDate,
                value: _date,
                onChanged: (v) => setState(() => _date = v),
                error: _errors.date,
              ),
              TimeField(
                label: l.commonDateTimeTime,
                value: _time,
                onChanged: (v) => setState(() => _time = v),
                error: _errors.time,
              ),
            ],
            [
              Pressed(
                opacity: 0.8,
                semanticLabel: selectedRoute != null
                    ? _routeLabel(l, selectedRoute)
                    : l.maintenanceIncomeSelectRoute,
                onTap: _routes.isEmpty ? () {} : _openRoutes,
                child: Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    sp(4),
                    sp(2.5),
                    sp(2.5),
                    sp(2.5),
                  ),
                  child: ExcludeSemantics(
                    child: Row(
                      spacing: sp(3),
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 2,
                            children: [
                              Text(
                                l.maintenanceIncomeRoute,
                                style: tw(
                                  TwSize.sm,
                                  TwWeight.regular,
                                  p.foregroundMuted,
                                ),
                              ),
                              Text(
                                selectedRoute != null
                                    ? _routeLabel(l, selectedRoute)
                                    : l.maintenanceIncomeSelectRoute,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: tw(
                                  TwSize.base,
                                  TwWeight.regular,
                                  selectedRoute != null
                                      ? p.foreground
                                      : p.foregroundMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Ionicons.chevronDown,
                          size: 18,
                          color: p.foregroundMuted,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
        FieldGroup(
          rows: [
            [
              ListSelectField(
                label: l.maintenanceIncomeDriver,
                category: ListCategory.driver,
                valueId: _driverId,
                onChanged: (id, _) => setState(() => _driverId = id),
                placeholder: l.maintenanceIncomeSelectDriver,
              ),
            ],
            [
              AppFormField(
                odometerPad: true,
                label: l.maintenanceIncomeOdometerWithUnit(switch (unit) {
                  OdometerUnit.mi => 'mi',
                  OdometerUnit.hours => 'hrs',
                  _ => 'km',
                }),
                controller: _odometer,
                placeholder: 'e.g. 45000',
                keyboardType: TextInputType.number,
                error: _errors.odometer,
                hint: _lastReading != null
                    ? l.maintenanceIncomeLastRecorded(
                        f.km(_lastReading!, unit?.name),
                      )
                    : null,
                mono: true,
              ),
            ],
            [
              ListSelectField(
                label: l.maintenanceIncomePaymentMethod,
                category: ListCategory.paymentMethod,
                valueId: _idByName(_paymentItems, _paymentMethod),
                onChanged: (_, item) => setState(() {
                  _paymentMethod = item?.name ?? '';
                  if (item != null &&
                      !_paymentItems.any((e) => e.id == item.id)) {
                    _paymentItems = [..._paymentItems, item];
                  }
                }),
                placeholder: l.maintenanceIncomeSelectPayment,
              ),
            ],
            [
              AppFormField(
                label: l.maintenanceIncomeNotes,
                controller: _notes,
                placeholder: l.maintenanceIncomeNotesPlaceholder,
                maxLines: null,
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
              : l.maintenanceIncomeAdd,
          onTap: _saving || _vehicleLoading || _attachmentBusy ? null : _save,
        ),
      ],
    );
  }

  /// The route picker (legacy `Modal`): clear, pick one (tapping the
  /// selected route clears it), or Done.
  Future<void> _openRoutes() => showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: const Color(0x99000000),
    transitionDuration: const Duration(milliseconds: 200),
    transitionBuilder: (context, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
    pageBuilder: (dialog, _, _) {
      final p = dialog.palette;
      final l = AppLocalizations.of(dialog);
      void pick(int? id) {
        setState(() => _routeId = id);
        Navigator.of(dialog).pop();
      }

      Widget row({
        required IconData icon,
        required Color iconColor,
        required String text,
        required Color textColor,
        required VoidCallback onTap,
        bool? selected,
      }) => Semantics(
        inMutuallyExclusiveGroup: selected != null,
        checked: selected,
        child: Pressed(
          opacity: 0.7,
          semanticLabel: text,
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: sp(3), vertical: sp(3)),
            child: ExcludeSemantics(
              child: Row(
                spacing: sp(3),
                children: [
                  Icon(icon, size: 20, color: iconColor),
                  Expanded(
                    child: Text(
                      text,
                      style: tw(TwSize.base, TwWeight.regular, textColor),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      return SafeArea(
        child: Center(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: sp(6)),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(dialog).height * 0.8,
              ),
              child: Material(
                type: MaterialType.transparency,
                child: Container(
                  padding: EdgeInsets.all(sp(4)),
                  decoration: BoxDecoration(
                    color: p.card,
                    border: Border.all(color: p.border),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: EdgeInsets.only(bottom: sp(3)),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              l.maintenanceIncomeRoute,
                              style: tw(TwSize.lg, TwWeight.bold, p.foreground),
                            ),
                            Pressed(
                              semanticLabel: l.commonClose,
                              onTap: () => Navigator.of(dialog).pop(),
                              child: Container(
                                width: sp(9),
                                height: sp(9),
                                decoration: BoxDecoration(
                                  color: p.backgroundElevated,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Ionicons.close,
                                  size: 20,
                                  color: p.foreground,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Flexible(
                        child: SingleChildScrollView(
                          padding: EdgeInsets.only(bottom: sp(1)),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: sp(1),
                            children: [
                              if (_routeId != null)
                                row(
                                  icon: Ionicons.closeCircleOutline,
                                  iconColor: p.foregroundMuted,
                                  text: l.commonListSelectClearSelection,
                                  textColor: p.foregroundMuted,
                                  onTap: () => pick(null),
                                ),
                              for (final route in _routes)
                                row(
                                  icon: route.routeType == rt.RouteType.freight
                                      ? Ionicons.cube
                                      : Ionicons.navigate,
                                  iconColor: p.brand,
                                  text: _routeLabel(l, route),
                                  textColor: p.foreground,
                                  selected: route.id == _routeId,
                                  onTap: () => pick(
                                    route.id == _routeId ? null : route.id,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.only(top: sp(3)),
                        child: Pressed(
                          opacity: 0.9,
                          onTap: () => Navigator.of(dialog).pop(),
                          child: Container(
                            alignment: Alignment.center,
                            padding: EdgeInsets.symmetric(vertical: sp(3.5)),
                            decoration: BoxDecoration(
                              color: p.brand,
                              borderRadius: BorderRadius.circular(radius2xl),
                            ),
                            child: Text(
                              l.commonListSelectDone,
                              style: tw(
                                TwSize.base,
                                TwWeight.semibold,
                                p.onBrand,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

/// App UI design: the amount received, large, in its own card.
class _AmountHero extends StatelessWidget {
  const _AmountHero({
    required this.label,
    required this.controller,
    this.error,
  });

  final String label;
  final TextEditingController controller;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final big = tw(
      TwSize.base,
      TwWeight.semibold,
      p.foreground,
      mono: true,
    ).copyWith(fontSize: 44, height: 1.15);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: sp(1.5),
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
          decoration: BoxDecoration(
            color: p.card,
            border: error != null ? Border.all(color: p.danger) : null,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Semantics(
            label: label,
            textField: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                ExcludeSemantics(
                  child: Text(
                    label,
                    style: tw(TwSize.base, TwWeight.regular, p.foreground),
                  ),
                ),
                TextField(
                  controller: controller,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  cursorColor: p.brand,
                  style: big,
                  decoration: InputDecoration.collapsed(
                    hintText: '0.00',
                    hintStyle: big.copyWith(color: p.foregroundMuted),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (error != null)
          Text(error!, style: tw(TwSize.xs, TwWeight.regular, p.danger)),
      ],
    );
  }
}
