// Port of legacy-rn/src/app/maintenance-schedule-form.tsx: create or edit a
// recurring maintenance plan. A template only prefills the fields.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/ionicons.dart';
import '../../app/providers.dart';
import '../../app/router.dart';
import '../../app/theme.dart';
import '../../core/dates.dart';
import '../../core/js_number.dart';
import '../../data/attention/attention.dart';
import '../../data/db/database.dart' show AppDatabase;
import '../../data/schedules/schedule_engine.dart';
import '../../data/schedules/schedule_reminders.dart';
import '../../data/schedules/schedules.dart';
import '../../data/vehicles/vehicles.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/log_form/form_chrome.dart';
import '../../shared/alert.dart';
import '../../shared/log_form/inactive_vehicle_guard.dart';
import '../../shared/log_form/task_duplicate_check.dart';
import '../../shared/widgets/form_fields.dart';
import '../../shared/widgets/tw.dart';
import '../../shared/widgets/vehicle_dropdown.dart';

class _Errors {
  String? name, distanceInterval, timeIntervalDays, lastServiceDate;
  String? lastDistance;
  bool get any => [
    name,
    distanceInterval,
    timeIntervalDays,
    lastServiceDate,
    lastDistance,
  ].any((e) => e != null);
}

/// Legacy `parseInterval`: null for empty, [invalidInterval] for anything
/// but a positive number, else the rounded value.
const invalidInterval = -1;
int? parseInterval(String raw) {
  final text = raw.trim();
  if (text.isEmpty) return null;
  final value = jsNumber(text);
  if (!value.isFinite || value <= 0) return invalidInterval;
  return jsRound(value);
}

/// `t('schedules.templates.<key>', { defaultValue: name })`.
String scheduleTemplateLabel(AppLocalizations l, ScheduleTemplate t) =>
    switch (t.key) {
      'oil_change' => l.schedulesTemplatesOilChange,
      'air_filter' => l.schedulesTemplatesAirFilter,
      'fuel_filter' => l.schedulesTemplatesFuelFilter,
      'cabin_filter' => l.schedulesTemplatesCabinFilter,
      'brake_pads' => l.schedulesTemplatesBrakePads,
      'brake_fluid' => l.schedulesTemplatesBrakeFluid,
      'coolant' => l.schedulesTemplatesCoolant,
      'transmission_oil' => l.schedulesTemplatesTransmissionOil,
      'timing_belt' => l.schedulesTemplatesTimingBelt,
      'spark_plugs' => l.schedulesTemplatesSparkPlugs,
      'battery' => l.schedulesTemplatesBattery,
      'tire_rotation' => l.schedulesTemplatesTireRotation,
      'tire_replacement' => l.schedulesTemplatesTireReplacement,
      'custom' => l.schedulesTemplatesCustom,
      _ => t.name,
    };

int? _param(String? value) =>
    value == null || value.isEmpty ? null : int.tryParse(value);

class ScheduleFormScreen extends ConsumerStatefulWidget {
  const ScheduleFormScreen({
    super.key,
    this.idParam,
    this.vehicleParam,
    this.templateParam,
  });

  final String? idParam;
  final String? vehicleParam;
  final String? templateParam;

  @override
  ConsumerState<ScheduleFormScreen> createState() => _ScheduleFormState();
}

class _ScheduleFormState extends ConsumerState<ScheduleFormScreen> {
  late final int? _editingId = _param(widget.idParam);
  late final AppDatabase _db = ref.read(databaseProvider);
  late final _guard = InactiveVehicleGuard(db: _db, adding: _editingId == null);
  late final _duplicates = TaskDuplicateCheck(db: _db);

  var _vehicles = <Vehicle>[];
  int? _vehicleId;
  String? _unit;
  String? _templateKey;
  final _name = TextEditingController();
  final _category = TextEditingController();
  final _distanceInterval = TextEditingController();
  final _timeIntervalDays = TextEditingController();
  var _lastServiceDate = '';
  final _lastDistance = TextEditingController();
  final _notes = TextEditingController();
  var _errors = _Errors();
  var _saving = false;
  var _servicing = false;
  var _alive = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _alive = false;
    _guard.dispose();
    _duplicates.dispose();
    for (final c in [
      _name,
      _category,
      _distanceInterval,
      _timeIntervalDays,
      _lastDistance,
      _notes,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _setVehicle(int id) {
    _vehicleId = id;
    _guard.watchVehicle(id);
  }

  Future<void> _load() async {
    final list = await VehicleRepository(_db).all();
    if (!_alive || !mounted) return;
    // Read after the first await: inherited widgets are off limits in
    // initState.
    final l = AppLocalizations.of(context);
    setState(() => _vehicles = list);

    final editingId = _editingId;
    if (editingId != null) {
      final schedule = await ScheduleRepository(_db).byId(editingId);
      if (!_alive || schedule == null) return;
      final owner = list.where((v) => v.id == schedule.vehicleId).firstOrNull;
      setState(() {
        _setVehicle(schedule.vehicleId);
        _unit = owner?.odometerUnit.name;
        _name.text = schedule.name;
        _category.text = schedule.category;
        _distanceInterval.text = schedule.distanceInterval != null
            ? jsNumberString(schedule.distanceInterval!)
            : '';
        _timeIntervalDays.text = schedule.timeIntervalDays != null
            ? jsNumberString(schedule.timeIntervalDays!)
            : '';
        _lastServiceDate = schedule.lastServiceDate ?? '';
        _lastDistance.text = schedule.lastDistance != null
            ? jsNumberString(schedule.lastDistance!)
            : '';
        _notes.text = schedule.notes ?? '';
      });
      return;
    }

    final wanted = _param(widget.vehicleParam);
    final requested = wanted != null
        ? list.where((v) => v.id == wanted).firstOrNull
        : null;
    final lastId = await ref.read(settingsRepositoryProvider).lastVehicleId();
    final remembered = lastId != null
        ? list.where((v) => v.id == lastId).firstOrNull
        : null;
    final vehicle =
        requested ??
        remembered ??
        list.firstOrNull ??
        await VehicleRepository(_db).primary();
    if (!_alive || vehicle == null) return;
    final template = scheduleTemplates
        .where((t) => t.key == widget.templateParam)
        .firstOrNull;
    setState(() {
      _setVehicle(vehicle.id);
      _unit = vehicle.odometerUnit.name;
      if (template == null) return;
      _templateKey = template.key;
      _name.text = template.key == 'custom'
          ? l.maintenanceSuggestedCustom
          : scheduleTemplateLabel(l, template);
      _category.text = template.category;
      final km = template.distanceKm;
      _distanceInterval.text =
          km != null && vehicle.odometerUnit != OdometerUnit.hours
          ? '${vehicle.odometerUnit == OdometerUnit.mi ? jsRound(km * 0.621371) : km}'
          : '';
      _timeIntervalDays.text = template.days == null ? '' : '${template.days}';
    });
  }

  void _selectVehicle(int id, [Vehicle? returned]) {
    final owner = returned ?? _vehicles.where((v) => v.id == id).firstOrNull;
    setState(() {
      _vehicles = withReturnedVehicle(_vehicles, id, returned);
      _setVehicle(id);
      // The interval is in the vehicle's own unit, so the label follows it.
      if (owner != null) _unit = owner.odometerUnit.name;
    });
    if (owner != null) {
      ref.read(settingsRepositoryProvider).setLastVehicleId(id);
    }
  }

  /// A template overwrites name, category and intervals; tapping the active
  /// one only deselects it. Unlike the prefill from a link, this keeps the
  /// distance in kilometres (legacy).
  void _applyTemplate(ScheduleTemplate template) {
    final l = AppLocalizations.of(context);
    setState(() {
      if (template.key == _templateKey) {
        _templateKey = null;
        return;
      }
      _templateKey = template.key;
      _name.text = scheduleTemplateLabel(l, template);
      _category.text = template.category;
      _distanceInterval.text = template.distanceKm != null
          ? '${template.distanceKm}'
          : '';
      _timeIntervalDays.text = template.days != null ? '${template.days}' : '';
    });
  }

  Future<void> _save() async {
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

    final nameText = _name.text.trim();
    final next = _Errors();
    if (nameText.isEmpty) next.name = l.commonValidationRequired;
    final distance = parseInterval(_distanceInterval.text);
    if (distance == invalidInterval) {
      next.distanceInterval = l.commonValidationInvalidNumber;
    }
    final time = parseInterval(_timeIntervalDays.text);
    if (time == invalidInterval) {
      next.timeIntervalDays = l.commonValidationInvalidNumber;
    }
    // Legacy `distanceValue == null && timeValue == null`, where `== null`
    // also matches an invalid (undefined) value. The message goes on the
    // distance field when that one is invalid, else on the time field.
    bool unset(int? v) => v == null || v == invalidInterval;
    if (unset(distance) && unset(time)) {
      if (distance == invalidInterval) {
        next.distanceInterval = l.schedulesFormNoTrigger;
      } else {
        next.timeIntervalDays = l.schedulesFormNoTrigger;
      }
    }
    final lastDateText = _lastServiceDate.trim();
    if (lastDateText.isNotEmpty && !isValidIsoDate(lastDateText)) {
      next.lastServiceDate = l.commonValidationInvalidDate;
    }
    final lastDistance = parseInterval(_lastDistance.text);
    if (lastDistance == invalidInterval) {
      next.lastDistance = l.commonValidationInvalidNumber;
    }
    setState(() => _errors = next);
    if (next.any) return;

    setState(() => _saving = true);
    try {
      final editingId = _editingId;
      if (editingId == null && !await _duplicates.check(vehicleId, nameText)) {
        return;
      }
      final category = _category.text.trim();
      final notes = _notes.text.trim();
      final input = MaintenanceScheduleInput(
        vehicleId: vehicleId,
        name: nameText,
        category: category.isEmpty ? null : category,
        distanceInterval: distance,
        timeIntervalDays: time,
        lastServiceDate: lastDateText.isEmpty ? null : lastDateText,
        lastDistance: lastDistance,
        notes: notes.isEmpty ? null : notes,
      );
      final schedules = ScheduleRepository(_db);
      final result = editingId != null
          ? await schedules.update(editingId, input)
          : await schedules.create(input);
      if (result == null) {
        // The repository can still refuse, e.g. a row deleted meanwhile.
        if (mounted) {
          setState(
            () =>
                _errors = _Errors()
                  ..timeIntervalDays = l.schedulesFormNoTrigger,
          );
        }
        return;
      }
      // Reminders are generated from schedules: reconcile on every write.
      await syncScheduleReminders(_db, vehicleId: vehicleId);
      await ref.read(settingsRepositoryProvider).setLastVehicleId(vehicleId);
      if (mounted) context.popOrHome();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _logService() async {
    final editingId = _editingId;
    final vehicleId = _vehicleId;
    if (editingId == null || vehicleId == null || _servicing) return;
    final l = AppLocalizations.of(context);
    setState(() => _servicing = true);
    try {
      final item = (await loadAttention(
        _db,
        vehicleId,
      )).where((i) => i.schedule?.id == editingId).firstOrNull;
      if (item != null) {
        final location = await attentionLogRoute(_db, item);
        if (mounted) context.openLegacy(location);
      }
    } catch (_) {
      if (mounted) await showAlert(context, l.maintenanceLogSaveFailed);
    } finally {
      if (mounted) setState(() => _servicing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final f = ref.watch(appFormatProvider);
    final unitSuffix = f.odometerUnitSuffix(_unit);
    final heading = tw(TwSize.lg, TwWeight.bold, p.foreground);
    return Scaffold(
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
                    child: Padding(
                      padding: EdgeInsets.all(sp(4)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: sp(4),
                        children: [
                          // App UI design: vehicle first, then the template
                          // pills under a heading.
                          Semantics(
                            label: l.schedulesFormVehicle,
                            container: true,
                            child: _vehicles.isNotEmpty && _vehicleId != null
                                ? VehicleDropdown(
                                    vehicles: _vehicles,
                                    selectedId: _vehicleId,
                                    onSelect: _selectVehicle,
                                  )
                                : _addVehicle(p, l),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: sp(3),
                            children: [
                              Text(l.schedulesFormTemplate, style: heading),
                              PillWrap(
                                children: [
                                  for (final t in scheduleTemplates)
                                    ChoicePill(
                                      label: scheduleTemplateLabel(l, t),
                                      active: t.key == _templateKey,
                                      onTap: () => _applyTemplate(t),
                                    ),
                                ],
                              ),
                              Text(
                                l.schedulesFormTemplateHint,
                                style: tw(
                                  TwSize.xs,
                                  TwWeight.regular,
                                  p.foregroundMuted,
                                ),
                              ),
                            ],
                          ),
                          FieldGroup(
                            rows: [
                              [
                                AppFormField(
                                  label: l.schedulesFormName,
                                  controller: _name,
                                  placeholder: l.schedulesFormNamePlaceholder,
                                  textCapitalization: TextCapitalization.words,
                                  error: _errors.name,
                                ),
                              ],
                              [
                                AppFormField(
                                  label: l.schedulesFormCategory,
                                  controller: _category,
                                  placeholder:
                                      l.schedulesFormCategoryPlaceholder,
                                  textCapitalization: TextCapitalization.words,
                                ),
                              ],
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: sp(2),
                            children: [
                              Text(
                                l.schedulesFormWhicheverFirst,
                                style: heading,
                              ),
                              FieldGroup(
                                rows: [
                                  [
                                    AppFormField(
                                      label: l.schedulesFormDistanceInterval(
                                        unitSuffix,
                                      ),
                                      controller: _distanceInterval,
                                      onChanged: (_) => setState(() {}),
                                      placeholder: l
                                          .schedulesFormDistanceIntervalPlaceholder,
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                            decimal: true,
                                          ),
                                      error: _errors.distanceInterval,
                                      mono: true,
                                    ),
                                    AppFormField(
                                      label: l.schedulesFormTimeIntervalDays,
                                      controller: _timeIntervalDays,
                                      onChanged: (_) => setState(() {}),
                                      placeholder: l
                                          .schedulesFormTimeIntervalPlaceholder,
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                            decimal: true,
                                          ),
                                      error: _errors.timeIntervalDays,
                                      mono: true,
                                    ),
                                  ],
                                ],
                              ),
                              Text(
                                l.schedulesFormIntervalHint,
                                style: tw(
                                  TwSize.xs,
                                  TwWeight.regular,
                                  p.foregroundMuted,
                                ),
                              ),
                            ],
                          ),
                          FieldGroup(
                            rows: [
                              [
                                DateField(
                                  label: l.schedulesFormLastServiceDate,
                                  value: _lastServiceDate,
                                  onChanged: (v) =>
                                      setState(() => _lastServiceDate = v),
                                  error: _errors.lastServiceDate,
                                  hint: _lastServiceDate.isEmpty
                                      ? l.schedulesFormLastServiceDateHint
                                      : null,
                                ),
                              ],
                              [
                                AppFormField(
                                  label: l.schedulesFormLastDistance(
                                    unitSuffix,
                                  ),
                                  controller: _lastDistance,
                                  onChanged: (_) => setState(() {}),
                                  placeholder:
                                      l.schedulesFormLastDistancePlaceholder,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  error: _errors.lastDistance,
                                  mono: true,
                                ),
                              ],
                              [
                                AppFormField(
                                  label: l.schedulesFormNotes,
                                  controller: _notes,
                                  placeholder: l.schedulesFormNotesPlaceholder,
                                  textCapitalization:
                                      TextCapitalization.sentences,
                                  maxLines: null,
                                  minLines: 3,
                                ),
                              ],
                            ],
                          ),
                          if (_lastServiceDate.isNotEmpty)
                            Pressed(
                              opacity: 0.7,
                              semanticLabel:
                                  l.schedulesFormClearLastServiceDate,
                              onTap: () =>
                                  setState(() => _lastServiceDate = ''),
                              child: ExcludeSemantics(
                                child: Text(
                                  l.schedulesFormClearLastServiceDate,
                                  style: tw(
                                    TwSize.sm,
                                    TwWeight.medium,
                                    p.brand,
                                  ),
                                ),
                              ),
                            ),
                          ?_nextDue(p, l, f),
                          _saveButton(p, l),
                          if (_editingId != null) _logServiceButton(p, l),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          InactiveVehicleDialog(guard: _guard),
          DuplicateCheckDialog(check: _duplicates),
        ],
      ),
    );
  }

  Widget _header(AppPalette p, AppLocalizations l) => Padding(
    padding: EdgeInsets.fromLTRB(sp(4), sp(4), sp(4), sp(2)),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Semantics(
          header: true,
          child: Text(
            _editingId != null
                ? l.maintenanceUnifiedEditRepeating
                : l.maintenanceUnifiedNewService,
            style: tw(
              TwSize.xl,
              TwWeight.bold,
              p.foreground,
            ).copyWith(fontSize: 22),
          ),
        ),
        Pressed(
          opacity: 0.7,
          semanticLabel: l.commonClose,
          onTap: () => context.popOrHome(),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(Ionicons.close, size: 22, color: p.foreground),
          ),
        ),
      ],
    ),
  );

  /// App UI design: a live preview of when the schedule comes due, on the
  /// brand fill (null until an interval is set).
  Widget? _nextDue(AppPalette p, AppLocalizations l, AppFormat f) {
    final vehicle = _vehicles.where((v) => v.id == _vehicleId).firstOrNull;
    final next = computeNextDue(
      distanceInterval: parseInterval(_distanceInterval.text),
      timeIntervalDays: parseInterval(_timeIntervalDays.text),
      lastDistance: parseInterval(_lastDistance.text),
      lastServiceDate: _lastServiceDate.isEmpty ? null : _lastServiceDate,
      fallbackOdometer: vehicle?.odometer ?? 0,
      fallbackToday: todayIso(),
    );
    final lines = [
      if (next.nextDueDistance case final d?) f.km(d, _unit),
      if (next.nextDueDate case final d?) f.date(d),
    ];
    if (lines.isEmpty) return null;
    return MergeSemantics(
      child: Container(
        padding: EdgeInsets.all(sp(5)),
        decoration: BoxDecoration(
          color: p.brand,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Row(
          spacing: sp(3),
          children: [
            Expanded(
              child: Text(
                l.schedulesListNextDue,
                style: tw(TwSize.base, TwWeight.semibold, p.onBrand),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final line in lines)
                  Text(
                    line,
                    style: tw(
                      TwSize.lg,
                      TwWeight.semibold,
                      p.onBrand,
                      mono: true,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _addVehicle(AppPalette p, AppLocalizations l) => Pressed(
    opacity: 0.8,
    semanticLabel: l.schedulesFormAddVehicle,
    onTap: () => context.openLegacy('/vehicle-form'),
    child: CustomPaint(
      foregroundPainter: DashedBorderPainter(p.border),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: sp(4), vertical: sp(3)),
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(radius2xl),
        ),
        child: ExcludeSemantics(
          child: Row(
            spacing: sp(3),
            children: [
              Icon(Ionicons.add, size: 20, color: p.brand),
              Expanded(
                child: Text(
                  l.schedulesFormAddVehicle,
                  style: tw(TwSize.base, TwWeight.medium, p.brand),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _saveButton(AppPalette p, AppLocalizations l) => FormPrimaryButton(
    label: _saving
        ? l.schedulesFormSaving
        : _editingId != null
        ? l.schedulesFormSaveChanges
        : l.schedulesFormAddSchedule,
    onTap: _saving ? null : _save,
  );

  Widget _logServiceButton(AppPalette p, AppLocalizations l) => Pressed(
    opacity: 0.8,
    onTap: _servicing ? null : _logService,
    child: Container(
      padding: EdgeInsets.symmetric(vertical: sp(3.5)),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        spacing: sp(1),
        children: [
          Text(
            l.maintenanceUnifiedLogService,
            style: tw(TwSize.base, TwWeight.semibold, p.foreground),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: sp(6)),
            child: Text(
              l.maintenanceUnifiedLogServiceHint,
              textAlign: TextAlign.center,
              style: tw(TwSize.xs, TwWeight.regular, p.foregroundMuted),
            ),
          ),
        ],
      ),
    ),
  );
}
