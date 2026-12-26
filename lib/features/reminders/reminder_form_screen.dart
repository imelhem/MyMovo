// Port of legacy-rn/src/app/reminder-form.tsx.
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
import '../../data/patch.dart';
import '../../data/reminders/reminders.dart';
import '../../data/validation/log_validation.dart';
import '../../data/vehicles/vehicles.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/log_form/form_chrome.dart';
import '../../shared/alert.dart';
import '../../shared/log_form/inactive_vehicle_guard.dart';
import '../../shared/log_form/log_validator.dart';
import '../../shared/log_form/task_duplicate_check.dart';
import '../../shared/meter_labels.dart';
import '../../shared/widgets/attachment_field.dart';
import '../../shared/widgets/form_fields.dart';
import '../../shared/widgets/list_select_field.dart';
import '../../shared/widgets/tw.dart';
import '../../shared/widgets/vehicle_dropdown.dart';
import '../../app/router.dart';

enum DueMode { odometer, date, both }

class _Errors {
  String? category, date, time, dueOdometer, interval, repeatCount;
  bool get any => [
    category,
    date,
    time,
    dueOdometer,
    interval,
    repeatCount,
  ].any((e) => e != null);
}

/// Legacy `PERIOD_UNIT_KEYS`.
const _periodUnits = [('day', 1), ('week', 7), ('month', 30)];

int? _param(String? value) =>
    value == null || value.isEmpty ? null : int.tryParse(value);

class ReminderFormScreen extends ConsumerStatefulWidget {
  const ReminderFormScreen({
    super.key,
    this.idParam,
    this.vehicleParam,
    this.suggestion,
  });

  final String? idParam;
  final String? vehicleParam;

  /// 'insurance' or 'taxes' preselects an expense reminder by date.
  final String? suggestion;

  @override
  ConsumerState<ReminderFormScreen> createState() => _ReminderFormState();
}

class _ReminderFormState extends ConsumerState<ReminderFormScreen> {
  late final int? _editingId = _param(widget.idParam);
  late final AppDatabase _db = ref.read(databaseProvider);
  late final _validator = LogValidator(
    db: _db,
    format: () => ref.read(appFormatProvider),
  );
  late final _guard = InactiveVehicleGuard(db: _db, adding: _editingId == null);
  late final _duplicates = TaskDuplicateCheck(db: _db);

  int? _vehicleId;
  num _vehicleOdometer = 0;
  String? _odometerUnit;
  late var _kind =
      widget.suggestion == 'insurance' || widget.suggestion == 'taxes'
      ? ReminderKind.expense
      : ReminderKind.maintenance;
  late var _category = switch (widget.suggestion) {
    'insurance' => 'Insurance',
    'taxes' => 'Taxes',
    _ => '',
  };
  var _categoryItems = <ListItem>[];
  late var _dueMode = widget.suggestion != null
      ? DueMode.date
      : DueMode.odometer;
  var _dueDate = todayIso();
  var _dueTime = nowTime();
  final _dueOdometer = TextEditingController();
  var _recurring = false;
  final _interval = TextEditingController();
  var _periodUnit = 'day';
  final _repeatCount = TextEditingController();
  final _notes = TextEditingController();
  var _errors = _Errors();
  var _saving = false;
  var _attachmentBusy = false;
  var _attachments = <String>[];
  var _templates = <ReminderTemplate>[];
  var _vehicles = <Vehicle>[];
  ReminderTemplate? _selectedTemplate;
  var _showTemplatePicker = false;
  var _alive = true;
  var _categoryRequest = 0;

  @override
  void initState() {
    super.initState();
    _load();
    _loadCategories();
  }

  @override
  void dispose() {
    _alive = false;
    _validator.dispose();
    _guard.dispose();
    _duplicates.dispose();
    for (final c in [_dueOdometer, _interval, _repeatCount, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  ListCategory get _listCategory => _kind == ReminderKind.expense
      ? ListCategory.expenseCategory
      : ListCategory.serviceType;

  /// Legacy effect on `kind`: the items that resolve the selected name.
  Future<void> _loadCategories() async {
    final request = ++_categoryRequest;
    final list = await ListRepository(_db).items(_listCategory);
    if (_alive && request == _categoryRequest) {
      setState(() => _categoryItems = list);
    }
  }

  void _applyVehicle(Vehicle? vehicle) {
    if (vehicle == null) return;
    _vehicleId = vehicle.id;
    _guard.watchVehicle(vehicle.id);
    _vehicleOdometer = vehicle.odometer;
    _odometerUnit = vehicle.odometerUnit.name;
  }

  void _applyTemplate(ReminderTemplate template) {
    final kindChanged = template.kind != _kind;
    setState(() {
      _selectedTemplate = template;
      _showTemplatePicker = false;
      _kind = template.kind;
      _category = template.category ?? '';
      if (template.dueMode == 'odometer') {
        _dueMode = DueMode.odometer;
        if (template.dueOdometer != null) {
          _dueOdometer.text = jsNumberString(template.dueOdometer!);
        }
      } else if (template.dueMode == 'date') {
        _dueMode = DueMode.date;
        _dueTime = template.time ?? nowTime();
      }
      switch (template.frequencyType) {
        case 'days' || 'km':
          _recurring = true;
          if (template.frequencyType == 'days' &&
              template.periodValue != null) {
            _interval.text = jsNumberString(template.periodValue!);
            if (template.periodUnit case final unit?) _periodUnit = unit;
          } else if (template.frequencyType == 'km' &&
              template.frequencyValue != null) {
            _interval.text = jsNumberString(template.frequencyValue!);
          }
          if (template.repeatCount != null) {
            _repeatCount.text = '${template.repeatCount}';
          }
        case 'hours':
          _recurring = true;
          if (template.frequencyValue != null) {
            _interval.text = jsNumberString(template.frequencyValue!);
          }
          _repeatCount.text = '0';
        default:
          _recurring = false;
      }
    });
    if (kindChanged) _loadCategories();
  }

  Future<void> _load() async {
    final settings = ref.read(settingsRepositoryProvider);
    final vehiclesRepo = VehicleRepository(_db);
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
    setState(() => _applyVehicle(vehicle));
    if (vehicle != null) settings.setLastVehicleId(vehicle.id);

    try {
      final templates = await ReminderRepository(_db).templates();
      if (_alive) setState(() => _templates = templates);
    } catch (_) {
      // Legacy ignores a failed template read.
    }

    final editingId = _editingId;
    if (editingId == null) return;
    final reminder = await ReminderRepository(_db).byId(editingId);
    if (!_alive || reminder == null) return;
    final kind = reminder.kind ?? ReminderKind.maintenance;
    final kindChanged = kind != _kind;
    setState(() {
      _applyVehicle(list.where((v) => v.id == reminder.vehicleId).firstOrNull);
      _attachments = parseAttachments(reminder.attachments);
      _kind = kind;
      _category = reminder.category ?? '';
      final due = reminder.dueOdometer;
      final date = reminder.dueDate;
      if (due != null && date != null && date.isNotEmpty) {
        _dueMode = DueMode.both;
        _dueOdometer.text = jsNumberString(due);
        _dueDate = date;
        _dueTime = reminder.time ?? '';
      } else if (due != null) {
        _dueMode = DueMode.odometer;
        _dueOdometer.text = jsNumberString(due);
      } else if (date != null && date.isNotEmpty) {
        _dueMode = DueMode.date;
        _dueDate = date;
        _dueTime = reminder.time ?? '';
      }
      final type = reminder.frequencyType;
      _recurring = type == 'days' || type == 'km' || type == 'hours';
      if (_recurring) {
        if (type == 'km' || type == 'hours') {
          _interval.text = reminder.frequencyValue != null
              ? jsNumberString(reminder.frequencyValue!)
              : '';
        } else {
          _periodUnit = reminder.periodUnit ?? 'day';
          final value = reminder.periodValue ?? reminder.frequencyValue;
          _interval.text = value != null ? jsNumberString(value) : '';
        }
      }
      final repeat = reminder.repeatCount;
      _repeatCount.text = repeat != null && repeat > 0 ? '$repeat' : '';
      _notes.text = reminder.description ?? '';
    });
    if (kindChanged) _loadCategories();
  }

  void _selectKind(String next) {
    if (next == _kind) return;
    setState(() {
      _kind = next;
      _category = '';
    });
    _loadCategories();
  }

  double? get _intervalValue =>
      _interval.text.trim().isEmpty ? null : jsNumber(_interval.text);
  double? get _repeatValue =>
      _repeatCount.text.trim().isEmpty ? null : jsNumber(_repeatCount.text);
  int get _periodDays =>
      _periodUnits.where((u) => u.$1 == _periodUnit).firstOrNull?.$2 ?? 1;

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

    final interval = _intervalValue;
    final repeat = _repeatValue;
    final dueOdometerText = _dueOdometer.text.trim();
    final next = _Errors();
    if (_category.trim().isEmpty) {
      next.category = _kind == ReminderKind.expense
          ? l.maintenanceReminderFormSelectExpenseType
          : l.maintenanceReminderFormSelectServiceType;
    }
    if (_dueMode != DueMode.odometer &&
        _dueDate.trim().isNotEmpty &&
        !isValidIsoDate(_dueDate.trim())) {
      next.date = l.commonValidationInvalidDate;
    }
    if (_dueMode != DueMode.odometer &&
        _dueTime.trim().isNotEmpty &&
        !isValidTime(_dueTime)) {
      next.time = l.commonValidationInvalidTime;
    }
    if (_dueMode != DueMode.date && dueOdometerText.isNotEmpty) {
      final odo = jsNumber(_dueOdometer.text);
      if (odo.isNaN || odo < 0) {
        next.dueOdometer = l.commonValidationInvalidOdometer;
      }
    }
    if (_recurring) {
      if (interval == null || interval.isNaN || interval <= 0) {
        next.interval = l.maintenanceReminderFormIntervalInvalid;
      }
      if (repeat != null &&
          (repeat.isNaN ||
              !repeat.isFinite ||
              repeat != repeat.truncateToDouble() ||
              repeat <= 0)) {
        next.repeatCount = l.maintenanceReminderFormRepeatInvalid;
      }
    }
    setState(() => _errors = next);
    if (next.any) return;

    final cleanCategory = _category.trim();
    final title = cleanCategory.isNotEmpty
        ? cleanCategory
        : _kind == ReminderKind.expense
        ? l.maintenanceReminderFormExpense
        : l.maintenanceReminderFormMaintenance;
    final byDate = _dueMode == DueMode.date;
    final frequencyType = _recurring
        ? byDate
              ? 'days'
              : _odometerUnit == 'hours'
              ? 'hours'
              : 'km'
        : null;
    final num? frequencyValue = _recurring && interval != null
        ? byDate
              ? jsRound(interval * _periodDays)
              : interval
        : null;
    final periodUnit = _recurring && byDate ? _periodUnit : null;
    final num? periodValue = _recurring ? interval : null;
    final repeatCount = repeat != null && repeat > 0 ? repeat.truncate() : null;
    final dueDate = _dueMode != DueMode.odometer && _dueDate.trim().isNotEmpty
        ? _dueDate.trim()
        : null;
    final time = _dueMode != DueMode.odometer && _dueTime.trim().isNotEmpty
        ? _dueTime.trim()
        : null;
    final num? dueOdometer =
        _dueMode != DueMode.date && dueOdometerText.isNotEmpty
        ? jsNumber(_dueOdometer.text)
        : null;
    final attachments = _attachments.isNotEmpty
        ? jsonEncode(_attachments)
        : null;
    final notes = _notes.text.trim();
    final description = notes.isEmpty ? null : notes;
    final category = cleanCategory.isEmpty ? null : cleanCategory;

    if (!await _validator.validate(
      LogDraft(
        kind: LogKind.reminder,
        numericValues: _recurring
            ? {'interval': interval, 'repeatCount': repeat}
            : const {},
        vehicleId: vehicleId,
        id: _editingId,
        date: _dueMode != DueMode.odometer ? _dueDate : '',
        category: '$_kind:${_category.trim()}',
        odometer: dueOdometer,
      ),
    )) {
      return;
    }

    setState(() => _saving = true);
    try {
      final editingId = _editingId;
      if (editingId == null && !await _duplicates.check(vehicleId, title)) {
        return;
      }
      final reminders = ReminderRepository(_db);
      if (editingId != null) {
        await reminders.update(
          editingId,
          ReminderPatch(
            vehicleId: vehicleId,
            title: title,
            attachments: Patch(attachments),
            description: Patch(description),
            kind: Patch(_kind),
            category: Patch(category),
            frequencyType: Patch(frequencyType),
            frequencyValue: Patch(frequencyValue),
            periodUnit: Patch(periodUnit),
            periodValue: Patch(periodValue),
            repeatCount: Patch(repeatCount),
            dueDate: Patch(dueDate),
            time: Patch(time),
            dueOdometer: Patch(dueOdometer),
          ),
        );
      } else {
        await reminders.create(
          ReminderInput(
            vehicleId: vehicleId,
            title: title,
            attachments: attachments,
            description: description,
            kind: _kind,
            category: category,
            frequencyType: frequencyType,
            frequencyValue: frequencyValue,
            periodUnit: periodUnit,
            periodValue: periodValue,
            repeatCount: repeatCount,
            dueDate: dueDate,
            time: time,
            dueOdometer: dueOdometer,
          ),
        );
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
                      child: _fields(p, l, f),
                    ),
                  ),
                ),
              ],
            ),
          ),
          InactiveVehicleDialog(guard: _guard),
          DuplicateCheckDialog(check: _duplicates),
          LogValidationDialog(validator: _validator),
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
                ? l.maintenanceReminderFormEdit
                : l.maintenanceReminderFormNew,
            style: formTitleStyle(p),
          ),
        ),
        Pressed(
          opacity: 0.7,
          semanticLabel: l.commonClose,
          onTap: () => context.popOrHome(),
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

  /// The legacy `rounded-xl bg-background-elevated p-1` tab strip.
  Widget _tabs<T>(
    AppPalette p,
    List<(T, String)> options,
    T selected,
    void Function(T) onSelect,
  ) => Container(
    // App UI design: a segmented control; the chosen option is a card.
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: p.backgroundElevated,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      spacing: 4,
      children: [
        for (final (key, label) in options)
          Expanded(
            child: Semantics(
              selected: key == selected,
              child: Pressed(
                opacity: 1,
                semanticLabel: label,
                onTap: () => onSelect(key),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 40),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: key == selected ? p.card : null,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: ExcludeSemantics(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: tw(
                        TwSize.base,
                        key == selected ? TwWeight.semibold : TwWeight.medium,
                        p.foreground,
                      ).copyWith(fontSize: 15),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );

  Widget _labelled(AppPalette p, String label, Widget child) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: sp(1.5),
    children: [
      Text(label, style: tw(TwSize.sm, TwWeight.semibold, p.foregroundMuted)),
      child,
    ],
  );

  Widget _fields(AppPalette p, AppLocalizations l, AppFormat f) {
    final unit = _odometerUnit ?? f.settings.odometerUnit;
    final categoryValueId = _categoryItems
        .where((i) => i.name.toLowerCase() == _category.trim().toLowerCase())
        .firstOrNull
        ?.id;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: sp(4),
      children: [
        VehicleDropdown(
          vehicles: _vehicles,
          selectedId: _vehicleId,
          onSelect: (id, returned) {
            final vehicle =
                returned ?? _vehicles.where((v) => v.id == id).firstOrNull;
            setState(() {
              _vehicles = withReturnedVehicle(_vehicles, id, returned);
              _vehicleId = id;
              _guard.watchVehicle(id);
              _applyVehicle(vehicle);
            });
            if (vehicle != null) {
              ref.read(settingsRepositoryProvider).setLastVehicleId(id);
            }
          },
        ),
        // App UI design: the kind switch carries no visible label.
        Semantics(
          label: l.maintenanceReminderFormReminderType,
          container: true,
          child: _tabs(
            p,
            [
              (ReminderKind.maintenance, l.maintenanceReminderFormMaintenance),
              (ReminderKind.expense, l.maintenanceReminderFormExpense),
            ],
            _kind,
            _selectKind,
          ),
        ),
        ListSelectField(
          key: ValueKey('category-$_kind'),
          label: _kind == ReminderKind.expense
              ? l.maintenanceReminderFormExpenseType
              : l.maintenanceReminderFormServiceType,
          category: _listCategory,
          valueId: categoryValueId,
          onChanged: (_, item) => setState(() {
            _category = item?.name ?? '';
            if (item != null && !_categoryItems.any((e) => e.id == item.id)) {
              _categoryItems = [..._categoryItems, item];
            }
          }),
          placeholder: l.maintenanceReminderFormSelectType,
          error: _errors.category,
        ),
        _labelled(
          p,
          l.maintenanceReminderFormRemindMeBy,
          _tabs(
            p,
            [
              (
                DueMode.odometer,
                '${usageMeterLabel(l, f, unit)} (${f.odometerUnitSuffix(unit)})',
              ),
              (DueMode.date, l.maintenanceReminderFormByDate),
              if (!_recurring)
                (DueMode.both, l.maintenanceUnifiedWhicheverFirst),
            ],
            _dueMode,
            (mode) => setState(() => _dueMode = mode),
          ),
        ),
        // App UI design: when it is due, in one card.
        FieldGroup(
          rows: [
            if (_dueMode != DueMode.odometer)
              [
                DateField(
                  label: l.commonDateTimeDueDate,
                  value: _dueDate,
                  onChanged: (v) => setState(() => _dueDate = v),
                  error: _errors.date,
                ),
                TimeField(
                  label: l.commonDateTimeTime,
                  value: _dueTime,
                  onChanged: (v) => setState(() => _dueTime = v),
                  error: _errors.time,
                ),
              ],
            if (_dueMode != DueMode.date)
              [
                AppFormField(
                  odometerPad: true,
                  label: usageMeterLabelWithUnit(l, f, unit),
                  controller: _dueOdometer,
                  placeholder: l.maintenanceReminderFormDueOdometerPlaceholder,
                  keyboardType: TextInputType.number,
                  error: _errors.dueOdometer,
                  hint: l.maintenanceReminderFormCurrent(
                    f.km(_vehicleOdometer, _odometerUnit),
                  ),
                  mono: true,
                ),
              ],
          ],
        ),
        _labelled(
          p,
          l.maintenanceReminderFormFrequency,
          _tabs(
            p,
            [
              (false, l.maintenanceReminderFormOneTime),
              (true, l.maintenanceReminderFormRecurring),
            ],
            _recurring,
            (value) => setState(() {
              _recurring = value;
              if (value && _dueMode == DueMode.both) _dueMode = DueMode.date;
            }),
          ),
        ),
        if (_templates.isNotEmpty) _templateSection(p, l),
        // App UI design: the repeat fields in one card.
        if (_recurring)
          FieldGroup(
            rows: [
              if (_dueMode == DueMode.date)
                [
                  AppFormField(
                    label: l.maintenanceReminderFormEvery,
                    controller: _interval,
                    placeholder: l.maintenanceReminderFormEveryPlaceholder,
                    keyboardType: TextInputType.number,
                    error: _errors.interval,
                    mono: true,
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: sp(1.5),
                      children: [
                        Text(
                          l.maintenanceReminderFormPeriod,
                          style: tw(
                            TwSize.xs,
                            TwWeight.regular,
                            p.foregroundMuted,
                          ),
                        ),
                        _periodPicker(p, l),
                      ],
                    ),
                  ),
                ]
              else
                [
                  AppFormField(
                    label: l.maintenanceReminderFormRepeatEvery(
                      f.odometerUnitSuffix(unit),
                    ),
                    controller: _interval,
                    placeholder:
                        l.maintenanceReminderFormRepeatEveryPlaceholder,
                    keyboardType: TextInputType.number,
                    error: _errors.interval,
                    mono: true,
                  ),
                ],
              [
                AppFormField(
                  label: l.maintenanceReminderFormRepeatTimes,
                  controller: _repeatCount,
                  placeholder: l.maintenanceReminderFormRepeatTimesPlaceholder,
                  keyboardType: TextInputType.number,
                  error: _errors.repeatCount,
                  mono: true,
                ),
              ],
            ],
          ),
        AppFormField(
          label: l.maintenanceReminderFormNotes,
          controller: _notes,
          placeholder: l.maintenanceFormNotesPlaceholder,
          textCapitalization: TextCapitalization.sentences,
          maxLines: null,
          minLines: 3,
        ),
        Container(
          padding: EdgeInsets.all(sp(3)),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(radius2xl),
          ),
          child: Text(
            _kind == ReminderKind.expense
                ? _recurring
                      ? l.maintenanceReminderFormDoneHintExpenseRecurring
                      : l.maintenanceReminderFormDoneHintExpense
                : _recurring
                ? l.maintenanceReminderFormDoneHintServiceRecurring
                : l.maintenanceReminderFormDoneHintService,
            style: tw(TwSize.xs, TwWeight.regular, p.foregroundMuted),
          ),
        ),
        AttachmentField(
          value: _attachments,
          onChanged: (v) => setState(() => _attachments = v),
          onBusyChanged: (busy) => setState(() => _attachmentBusy = busy),
        ),
        FormPrimaryButton(
          label: _saving
              ? l.maintenanceReminderFormSaving
              : _editingId != null
              ? l.maintenanceReminderFormSaveChanges
              : l.maintenanceReminderFormCreate,
          onTap: _saving || _attachmentBusy ? null : _save,
        ),
      ],
    );
  }

  Widget _periodPicker(AppPalette p, AppLocalizations l) => Container(
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(
      color: p.backgroundElevated,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      spacing: 3,
      children: [
        for (final (key, _) in _periodUnits)
          Expanded(
            child: Semantics(
              inMutuallyExclusiveGroup: true,
              checked: key == _periodUnit,
              child: Pressed(
                opacity: 1,
                semanticLabel: _periodLabel(l, key),
                onTap: () => setState(() => _periodUnit = key),
                child: Container(
                  alignment: Alignment.center,
                  padding: EdgeInsets.symmetric(vertical: sp(2.5)),
                  decoration: BoxDecoration(
                    color: key == _periodUnit ? p.card : null,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: ExcludeSemantics(
                    child: Text(
                      _periodLabel(l, key),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tw(
                        TwSize.xs,
                        key == _periodUnit
                            ? TwWeight.semibold
                            : TwWeight.medium,
                        p.foreground,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );

  String _periodLabel(AppLocalizations l, String key) => switch (key) {
    'week' => l.maintenanceReminderFormWeeks,
    'month' => l.maintenanceReminderFormMonths,
    _ => l.maintenanceReminderFormDays,
  };

  /// Legacy template summary, shown beside each template's name.
  String _templateSummary(AppLocalizations l, ReminderTemplate t) {
    final category = t.category != null && t.category!.isNotEmpty
        ? '${t.category} · '
        : '';
    final String rest;
    if (t.dueMode == 'odometer') {
      final every = t.frequencyValue;
      final due = t.dueOdometer;
      rest = t.frequencyType == 'km' && every != null && every != 0
          ? '${jsNumberString(every)} km'
          : due != null && due != 0
          ? '${jsNumberString(due)} km'
          : '';
    } else {
      final period = t.periodValue;
      rest = t.frequencyType == 'days' && period != null && period != 0
          ? '${l.maintenanceReminderFormEvery} ${jsNumberString(period)} ${t.periodUnit}(s)'
          : t.dueMode == 'date'
          // Legacy has no `maintenance.reminderForm.dueDate` string, so
          // i18next shows the humanized key.
          ? humanizeKey('dueDate')
          : '';
    }
    return '$category$rest';
  }

  Widget _templateSection(AppPalette p, AppLocalizations l) => Padding(
    padding: EdgeInsets.only(bottom: sp(4)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: sp(1.5),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              l.maintenanceReminderFormTemplate,
              style: tw(TwSize.sm, TwWeight.semibold, p.foregroundMuted),
            ),
            Pressed(
              opacity: 0.7,
              // Legacy reuses the reports "change vehicle" label here.
              semanticLabel: l.reportsHeaderChangeVehicle,
              onTap: () =>
                  setState(() => _showTemplatePicker = !_showTemplatePicker),
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: sp(2),
                  vertical: sp(1),
                ),
                decoration: BoxDecoration(
                  color: p.backgroundElevated,
                  borderRadius: BorderRadius.circular(radiusLg),
                ),
                child: ExcludeSemantics(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: sp(1),
                    children: [
                      Text(
                        _selectedTemplate?.name ??
                            l.maintenanceReminderFormSelectTemplate,
                        style: tw(TwSize.sm, TwWeight.regular, p.foreground),
                      ),
                      Icon(
                        _showTemplatePicker
                            ? Ionicons.chevronUp
                            : Ionicons.chevronDown,
                        size: 16,
                        color: p.foregroundMuted,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        if (_showTemplatePicker)
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: p.card,
              border: Border.all(color: p.border),
              borderRadius: BorderRadius.circular(radius2xl),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, t) in _templates.indexed)
                  Pressed(
                    opacity: 0.7,
                    onTap: () => _applyTemplate(t),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: sp(3),
                        vertical: sp(2.5),
                      ),
                      decoration: BoxDecoration(
                        border: i > 0
                            ? Border(top: BorderSide(color: p.border))
                            : null,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            spacing: sp(2),
                            children: [
                              Flexible(
                                child: Text(
                                  t.name,
                                  style: tw(
                                    TwSize.sm,
                                    TwWeight.medium,
                                    p.foreground,
                                  ),
                                ),
                              ),
                              Text(
                                _templateSummary(l, t),
                                style: tw(
                                  TwSize.xs,
                                  TwWeight.regular,
                                  p.foregroundMuted,
                                ),
                              ),
                            ],
                          ),
                          if (t.description != null &&
                              t.description!.isNotEmpty)
                            Padding(
                              padding: EdgeInsets.only(top: sp(0.5)),
                              child: Text(
                                t.description!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: tw(
                                  TwSize.xs,
                                  TwWeight.regular,
                                  p.foregroundMuted,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    ),
  );
}
