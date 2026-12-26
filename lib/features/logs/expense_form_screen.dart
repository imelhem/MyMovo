// Port of legacy-rn/src/app/expense-form.tsx.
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
import '../../data/db/database.dart' show AppDatabase;
import '../../data/lists/lists.dart';
import '../../data/logs/expenses.dart';
import '../../data/reminders/reminder_logging.dart';
import '../../data/reminders/reminders.dart';
import '../../data/sql.dart';
import '../../data/validation/log_validation.dart';
import '../../data/vehicles/vehicles.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/log_form/form_chrome.dart';
import '../../shared/alert.dart';
import '../../shared/log_form/inactive_vehicle_guard.dart';
import '../../shared/log_form/log_submission.dart';
import '../../shared/log_form/log_validator.dart';
import '../../shared/widgets/attachment_field.dart';
import '../../shared/widgets/form_fields.dart';
import '../../shared/widgets/list_select_field.dart';
import '../../shared/widgets/multi_type_picker.dart';
import '../../shared/widgets/tw.dart';
import '../../shared/widgets/vehicle_dropdown.dart';
import '../../app/router.dart';

class _Errors {
  String? save, date, time, categories, costs, discount, total, odometer;
  bool get any => [
    date,
    time,
    categories,
    costs,
    discount,
    total,
    odometer,
  ].any((e) => e != null);
}

int? _param(String? value) =>
    value == null || value.isEmpty ? null : int.tryParse(value);

class ExpenseFormScreen extends ConsumerStatefulWidget {
  const ExpenseFormScreen({
    super.key,
    this.idParam,
    this.vehicleParam,
    this.reminderParam,
  });

  final String? idParam;
  final String? vehicleParam;
  final String? reminderParam;

  @override
  ConsumerState<ExpenseFormScreen> createState() => _ExpenseFormState();
}

class _ExpenseFormState extends ConsumerState<ExpenseFormScreen> {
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
  OdometerUnit? _odometerUnit;
  num? _lastReading;
  final _title = TextEditingController();
  var _date = todayIso();
  var _time = nowTime();
  final _odometer = TextEditingController();
  var _selected = <String>[];
  var _extraTypes = <String>[];

  /// The expense types offered as chips (App UI design).
  var _typeNames = <String>[];

  /// Every type shown so far, so an unticked chip stays in place.
  var _shownTypes = <String, String>{};
  var _description = '';
  final _costs = <String, TextEditingController>{};
  final _discount = TextEditingController();
  int? _locationId;
  int? _driverId;
  var _paymentMethod = '';
  var _paymentItems = <ListItem>[];
  final _notes = TextEditingController();
  var _attachments = <String>[];
  int? _reminderId;
  int? _reminderCompletionCount;
  var _errors = _Errors();
  var _attachmentBusy = false;
  var _vehicleRequest = 0;
  var _vehicleLoading = false;
  var _vehicles = <Vehicle>[];
  var _alive = true;

  @override
  void initState() {
    super.initState();
    for (final c in [_odometer, _discount]) {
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
    _submission.dispose();
    _validator.dispose();
    _guard.dispose();
    for (final c in [_title, _odometer, _discount, _notes, ..._costs.values]) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _costField(String name) => _costs.putIfAbsent(
    name.toLowerCase(),
    () => TextEditingController(text: '0')..addListener(_rebuild),
  );

  void _setCost(String name, String text) {
    final c = _costs[name.toLowerCase()];
    if (c == null) {
      _costs[name.toLowerCase()] = TextEditingController(text: text)
        ..addListener(_rebuild);
    } else {
      c.text = text;
    }
  }

  /// `costs[name.toLowerCase()] ?? '0'`.
  String _costText(String name) => _costs[name.toLowerCase()]?.text ?? '0';

  void _setVehicleId(int id) {
    _vehicleId = id;
    _guard.watchVehicle(id);
  }

  Future<void> _applyVehicle(Vehicle? vehicle) async {
    if (vehicle == null) return;
    setState(() {
      _setVehicleId(vehicle.id);
      _odometerUnit = vehicle.odometerUnit;
      _vehicleLoading = true;
    });
    final request = ++_vehicleRequest;
    try {
      final reading = await VehicleRepository(_db).latestOdometer(
        vehicle.id,
        exclude: _editingId != null
            ? (source: OdometerSource.expenses, id: _editingId)
            : null,
      );
      if (request != _vehicleRequest || !mounted) return;
      setState(() {
        _lastReading = reading;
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

  /// The chips: list types, extras and the chosen, then any shown before
  /// (an unticked chip stays), with Other last.
  List<String> _chipNames() {
    final names = <String, String>{
      for (final n in [..._typeNames, ..._extraTypes, ..._selected])
        n.toLowerCase(): n,
    };
    for (final e in _shownTypes.entries) {
      names.putIfAbsent(e.key, () => e.value);
    }
    names.remove('other');
    names['other'] = _shownTypes['other'] ?? 'Other';
    _shownTypes = names;
    return names.values.toList();
  }

  Future<void> _loadTypeNames() async {
    final items = await ListRepository(_db).items(ListCategory.expenseCategory);
    if (!_alive) return;
    setState(() => _typeNames = [for (final i in items) i.name]);
  }

  Future<void> _load() async {
    unawaited(_loadTypeNames());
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
    await _applyVehicle(vehicle);
    if (vehicle != null) settings.setLastVehicleId(vehicle.id);

    final methods = await ListRepository(_db).items(ListCategory.paymentMethod);
    if (!_alive) return;
    setState(() => _paymentItems = methods);

    final editingId = _editingId;
    if (editingId != null) {
      final expense = await ExpenseRepository(_db).byId(editingId);
      if (!_alive || expense == null) return;
      final recordVehicle = list
          .where((v) => v.id == expense.vehicleId)
          .firstOrNull;
      if (recordVehicle != null) await _applyVehicle(recordVehicle);
      if (!_alive) return;
      setState(() {
        _title.text = expense.title ?? '';
        _date = expense.date;
        _time = expense.time ?? '';
        _selected = [...expense.categories];
        _description = expense.description ?? '';
        for (final item in expense.items) {
          _setCost(item.category, jsNumberString(item.amount));
        }
        _discount.text = expense.discount > 0
            ? jsNumberString(expense.discount)
            : '';
        _odometer.text = expense.odometer != null
            ? jsNumberString(expense.odometer!)
            : '';
        _locationId = expense.locationId;
        _driverId = expense.driverId;
        _paymentMethod = expense.paymentMethod ?? '';
        _notes.text = expense.notes ?? '';
        _attachments = parseAttachments(expense.attachments);
      });
    }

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
        _reminderCompletionCount =
            reminder.completedCount +
            (reminder.status == ReminderStatus.done ? 0 : 1);
        _attachments = parseAttachments(reminder.attachments);
        if (reminder.title.isNotEmpty) _title.text = reminder.title;
        final category = reminder.category;
        if (category != null && category.isNotEmpty) _selected = [category];
        final due = reminder.dueOdometer;
        if (due != null) {
          final current = jsNumber(_odometer.text);
          final base = current.isNaN ? 0 : current;
          _odometer.text = jsNumberString(base > due ? base : due);
        }
        final description = reminder.description;
        if (description != null && description.isNotEmpty) {
          _notes.text = description;
        }
      });
    }
  }

  double _costOf(String name) => positiveOrZero(jsParseFloat(_costText(name)));

  String get _discountText => _discount.text.trim();
  double get _discountParsed =>
      _discountText.isEmpty ? 0 : jsNumber(_discountText);
  double get _discountClean => positiveOrZero(_discountParsed);
  double get _itemsTotal => _selected.fold(0, (sum, n) => sum + _costOf(n));
  double get _total {
    final t = _itemsTotal - _discountClean;
    return t > 0 ? t : 0;
  }

  bool _has(List<String> list, String name) =>
      list.any((c) => c.toLowerCase() == name.toLowerCase());

  void _toggleCategory(String name) => setState(() {
    _selected = _has(_selected, name)
        ? [
            for (final c in _selected)
              if (c.toLowerCase() != name.toLowerCase()) c,
          ]
        : [..._selected, name];
  });

  void _addedType(String name) => setState(() {
    if (!_has(_extraTypes, name)) _extraTypes = [..._extraTypes, name];
    if (!_has(_selected, name)) _selected = [..._selected, name];
  });

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    if (_vehicleLoading || _attachmentBusy || !_submission.begin()) return;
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

      final next = _Errors();
      if (!isValidIsoDate(_date)) next.date = l.commonValidationInvalidDate;
      if (_time.trim().isNotEmpty && !isValidTime(_time)) {
        next.time = l.commonValidationInvalidTime;
      }
      if (_selected.isEmpty) {
        next.categories = l.maintenanceExpenseFormSelectType;
      }
      for (final name in _selected) {
        final text = _costText(name).trim();
        final value = jsNumber(text);
        if (text.isEmpty || !(value.isFinite && value >= 0)) {
          next.costs = l.commonValidationItemPriceRequired;
          break;
        }
      }
      if (_discountText.isNotEmpty &&
          !(_discountParsed.isFinite && _discountParsed >= 0)) {
        next.discount = l.commonValidationInvalidDiscount;
      } else if (_discountClean > _itemsTotal) {
        next.discount = l.commonValidationDiscountTooHigh;
      }
      final odometerText = _odometer.text.trim();
      final odometerValue = odometerText.isEmpty
          ? null
          : jsNumber(odometerText);
      if (odometerValue != null && (odometerValue.isNaN || odometerValue < 0)) {
        next.odometer = l.commonValidationInvalidOdometer;
      }
      setState(() => _errors = next);
      if (next.any) return;

      final total = _total;
      if (!await _validator.validate(
        LogDraft(
          kind: LogKind.expense,
          vehicleId: vehicleId,
          id: _editingId,
          date: _date,
          time: _time,
          category: ([
            for (final v in _selected) v.trim().toLowerCase(),
          ]..sort()).join('|'),
          amount: total,
          odometer: odometerValue,
        ),
      )) {
        return;
      }

      final lists = ListRepository(_db);
      await _submission.commit(_db, () async {
        for (final name in _selected) {
          await lists.add(ListCategory.expenseCategory, name);
        }
        final cleanMethod = _paymentMethod.trim();
        if (cleanMethod.isNotEmpty) {
          await lists.add(ListCategory.paymentMethod, cleanMethod);
        }
        final cleanTitle = _title.text.trim();
        final notes = _notes.text.trim();
        final input = ExpenseInput(
          vehicleId: vehicleId,
          date: _date.trim(),
          time: _time.trim().isEmpty ? null : _time.trim(),
          title: cleanTitle.isEmpty ? null : cleanTitle,
          category: _selected.first,
          categories: _selected,
          items: [
            for (final name in _selected)
              (category: name, amount: _costOf(name)),
          ],
          description: _description.trim().isEmpty ? null : _description.trim(),
          amount: total,
          discount: _discountClean,
          odometer: odometerValue,
          locationId: _locationId,
          driverId: _driverId,
          paymentMethod: cleanMethod.isEmpty ? null : cleanMethod,
          notes: notes.isEmpty ? null : notes,
          attachments: _attachments.isNotEmpty
              ? jsonEncode(_attachments)
              : null,
        );
        final expenses = ExpenseRepository(_db);
        final editingId = _editingId;
        if (editingId != null) {
          await expenses.update(editingId, input);
        } else {
          await createLogAndCompleteReminder(
            _db,
            ReminderLogLink(
              reminderId: _reminderId,
              vehicleId: vehicleId,
              odometer: odometerValue,
              date: input.date,
              allowCompleted: true,
              completionCount: _reminderCompletionCount,
            ),
            () => expenses.create(input),
          );
        }
      });
      if (_submission.isCurrent() && mounted) context.popOrHome();
    } catch (error) {
      debugPrint('Expense log save failed: $error');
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
            LogValidationDialog(validator: _validator),
          ],
        ),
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
                ? l.maintenanceExpenseFormEdit
                : l.maintenanceExpenseFormNew,
            style: formTitleStyle(p),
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

  Widget _fields(AppPalette p, AppLocalizations l, AppFormat f) {
    final paymentValueId = _paymentItems
        .where(
          (i) => i.name.toLowerCase() == _paymentMethod.trim().toLowerCase(),
        )
        .firstOrNull
        ?.id;
    final danger = tw(TwSize.xs, TwWeight.regular, p.danger);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: sp(4),
      children: [
        VehicleDropdown(
          vehicles: _vehicles,
          selectedId: _vehicleId,
          onSelect: (id, returned) {
            setState(
              () => _vehicles = withReturnedVehicle(_vehicles, id, returned),
            );
            final vehicle =
                returned ?? _vehicles.where((v) => v.id == id).firstOrNull;
            if (vehicle == null || (id == _vehicleId && returned == null)) {
              return;
            }
            setState(() {
              _errors = _Errors();
              if (id != _vehicleId) _reminderId = null;
            });
            _applyVehicle(vehicle);
            ref.read(settingsRepositoryProvider).setLastVehicleId(id);
          },
        ),
        // App UI design: title, date, time and odometer share one card.
        FieldGroup(
          rows: [
            [
              AppFormField(
                label: l.maintenanceExpenseFormTitle,
                controller: _title,
                placeholder: l.maintenanceExpenseFormTitlePlaceholder,
                textCapitalization: TextCapitalization.sentences,
              ),
            ],
            [
              DateField(
                label: l.maintenanceExpenseFormDate,
                value: _date,
                onChanged: (v) => setState(() => _date = v),
                error: _errors.date,
              ),
              TimeField(
                label: l.maintenanceExpenseFormTime,
                value: _time,
                onChanged: (v) => setState(() => _time = v),
                error: _errors.time,
              ),
            ],
            [
              AppFormField(
                odometerPad: true,
                label: l.maintenanceExpenseFormOdometer,
                controller: _odometer,
                placeholder: l.maintenanceExpenseFormOdometerPlaceholder,
                keyboardType: TextInputType.number,
                error: _errors.odometer,
                hint: _lastReading != null
                    ? l.maintenanceExpenseFormLastRecorded(
                        f.km(_lastReading!, _odometerUnit?.name),
                      )
                    : null,
                mono: true,
              ),
            ],
          ],
        ),
        // App UI design: the types as chips under a question, then each
        // chosen type's cost and the discount in one card.
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Semantics(
              header: true,
              child: Text(
                l.expenseFormWhatFor,
                style: tw(
                  TwSize.lg,
                  TwWeight.bold,
                  p.foreground,
                ).copyWith(fontSize: 20),
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final name in _chipNames())
                  _TypeChip(
                    label: name,
                    selected: _has(_selected, name),
                    onTap: () => _toggleCategory(name),
                  ),
                _TypeChip(
                  label: l.expenseFormNewType,
                  semanticLabel: l.maintenanceExpenseFormSelectExpenseTypes,
                  selected: false,
                  onTap: _openTypes,
                ),
              ],
            ),
            if (_errors.categories != null)
              Text(_errors.categories!, style: danger),
          ],
        ),
        FieldGroup(
          rows: [
            for (final name in _selected)
              [
                Padding(
                  key: ValueKey('cost-${name.toLowerCase()}'),
                  padding: const EdgeInsetsDirectional.fromSTEB(18, 10, 10, 10),
                  child: Row(
                    spacing: 10,
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: tw(
                            TwSize.base,
                            TwWeight.regular,
                            p.foreground,
                          ).copyWith(fontSize: 17),
                        ),
                      ),
                      Container(
                        width: 112,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: p.backgroundElevated,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Semantics(
                          label: name,
                          textField: true,
                          child: TextField(
                            controller: _costField(name),
                            textAlign: TextAlign.end,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            cursorColor: p.brand,
                            style: tw(
                              TwSize.base,
                              TwWeight.regular,
                              p.foreground,
                              mono: true,
                            ),
                            decoration: InputDecoration.collapsed(
                              hintText: '0.00',
                              hintStyle: tw(
                                TwSize.base,
                                TwWeight.regular,
                                p.foregroundMuted,
                                mono: true,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Pressed(
                        opacity: 0.7,
                        semanticLabel: l.maintenanceExpenseFormRemoveType(name),
                        onTap: () => _toggleCategory(name),
                        child: SizedBox(
                          width: 36,
                          height: 36,
                          child: Icon(
                            Ionicons.close,
                            size: 20,
                            color: p.foregroundMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            [
              AppFormField(
                label: l.maintenanceExpenseFormDiscount,
                controller: _discount,
                placeholder: l.maintenanceExpenseFormDiscountPlaceholder,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                error: _errors.discount,
                mono: true,
              ),
            ],
          ],
        ),
        if (_errors.costs != null) Text(_errors.costs!, style: danger),
        FormTotalCard(
          label: l.maintenanceExpenseFormTotal,
          value: f.money(_total),
          valueKey: const Key('expense-total'),
        ),
        if (_errors.total != null) Text(_errors.total!, style: danger),
        FieldGroup(
          rows: [
            [
              ListSelectField(
                label: l.maintenanceExpenseFormLocation,
                category: ListCategory.place,
                valueId: _locationId,
                onChanged: (id, _) => setState(() => _locationId = id),
                placeholder: l.maintenanceExpenseFormSelectLocation,
              ),
            ],
            [
              ListSelectField(
                label: l.maintenanceExpenseFormDriver,
                category: ListCategory.driver,
                valueId: _driverId,
                onChanged: (id, _) => setState(() => _driverId = id),
                placeholder: l.maintenanceExpenseFormSelectDriver,
              ),
            ],
            [
              ListSelectField(
                label: l.maintenanceExpenseFormPayment,
                category: ListCategory.paymentMethod,
                valueId: paymentValueId,
                onChanged: (_, item) => setState(() {
                  _paymentMethod = item?.name ?? '';
                  if (item != null &&
                      !_paymentItems.any((e) => e.id == item.id)) {
                    _paymentItems = [..._paymentItems, item];
                  }
                }),
                placeholder: l.maintenanceExpenseFormSelectPayment,
              ),
            ],
          ],
        ),
        AppFormField(
          label: l.maintenanceExpenseFormNotes,
          controller: _notes,
          placeholder: l.maintenanceExpenseFormNotesPlaceholder,
          textCapitalization: TextCapitalization.sentences,
          maxLines: null,
          minLines: 3,
        ),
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
              ? l.maintenanceExpenseFormSaving
              : _editingId != null
              ? l.maintenanceExpenseFormSaveChanges
              : l.maintenanceExpenseFormAddExpense,
          onTap: _submission.saving || _vehicleLoading || _attachmentBusy
              ? null
              : _save,
        ),
      ],
    );
  }

  void _openTypes() => showMultiTypePicker(
    context,
    db: _db,
    title: AppLocalizations.of(context).maintenanceExpenseFormTypesTitle,
    category: ListCategory.expenseCategory,
    selected: _selected,
    onToggle: _toggleCategory,
    onAdded: _addedType,
    extraNames: ['Other', ..._extraTypes],
  );
}

/// App UI design: an expense type chip; filled when chosen.
class _TypeChip extends StatelessWidget {
  const _TypeChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.semanticLabel,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel ?? label,
      excludeSemantics: true,
      child: Pressed(
        opacity: 0.8,
        onTap: onTap,
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: selected ? p.brand : p.card,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Center(
            widthFactor: 1,
            child: Text(
              label,
              style: tw(
                TwSize.base,
                selected ? TwWeight.semibold : TwWeight.medium,
                selected ? p.onBrand : p.foreground,
              ).copyWith(fontSize: 15),
            ),
          ),
        ),
      ),
    );
  }
}
