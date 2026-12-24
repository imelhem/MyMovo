// Port of legacy-rn/src/app/maintenance-form.tsx.
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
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
import '../../data/logs/maintenance.dart';
import '../../data/reminders/reminder_logging.dart';
import '../../data/reminders/reminders.dart';
import '../../data/safety/safety_checks.dart';
import '../../data/sql.dart';
import '../../data/validation/log_validation.dart';
import '../../data/vehicles/vehicles.dart';
import '../../l10n/gen/app_localizations.dart';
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

class _Errors {
  String? save, date, time, odometer, serviceTypes, costs, discount;
  bool get any => [
    date,
    time,
    odometer,
    serviceTypes,
    costs,
    discount,
  ].any((e) => e != null);
}

int? _param(String? value) =>
    value == null || value.isEmpty ? null : int.tryParse(value);

class MaintenanceFormScreen extends ConsumerStatefulWidget {
  const MaintenanceFormScreen({
    super.key,
    this.idParam,
    this.vehicleParam,
    this.reminderParam,
  });

  final String? idParam;
  final String? vehicleParam;
  final String? reminderParam;

  @override
  ConsumerState<MaintenanceFormScreen> createState() => _MaintenanceFormState();
}

class _MaintenanceFormState extends ConsumerState<MaintenanceFormScreen> {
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
  var _date = todayIso();
  var _time = nowTime();
  final _odometer = TextEditingController();
  final _title = TextEditingController();
  var _kind = MaintenanceKind.preventive;
  var _selected = <String>[];
  var _extraTypes = <String>[];
  final _costs = <String, TextEditingController>{};
  final _discount = TextEditingController();
  int? _locationId;
  int? _driverId;
  var _paymentName = '';
  var _paymentItems = <ListItem>[];
  final _notes = TextEditingController();
  var _attachments = <String>[];
  int? _reminderId;
  int? _reminderCompletionCount;
  var _safetyCheck = false;
  num _partsCostKeep = 0;
  num _laborCostKeep = 0;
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
            ? (source: OdometerSource.maintenanceRecords, id: _editingId)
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

  Future<void> _load() async {
    final vehiclesRepo = VehicleRepository(_db);
    final settings = ref.read(settingsRepositoryProvider);
    final list = await vehiclesRepo.all();
    if (!_alive) return;
    setState(() => _vehicles = list);
    final lastId = await settings.lastVehicleId();
    final wanted = _param(widget.vehicleParam);
    var vehicle = wanted != null
        ? list.where((v) => v.id == wanted).firstOrNull
        : null;
    vehicle ??=
        (lastId != null
            ? list.where((v) => v.id == lastId).firstOrNull
            : null) ??
        list.firstOrNull ??
        await vehiclesRepo.primary();
    if (!_alive) return;
    await _applyVehicle(vehicle);
    if (vehicle != null) settings.setLastVehicleId(vehicle.id);

    final methods = await ListRepository(_db).items(ListCategory.paymentMethod);
    if (!_alive) return;
    setState(() => _paymentItems = methods);

    final editingId = _editingId;
    if (editingId != null) {
      final record = await MaintenanceRepository(_db).byId(editingId);
      if (!_alive || record == null) return;
      final recordVehicle = list
          .where((v) => v.id == record.vehicleId)
          .firstOrNull;
      if (recordVehicle != null) await _applyVehicle(recordVehicle);
      if (!_alive) return;
      setState(() {
        _date = record.date;
        _time = record.time ?? '';
        _odometer.text = record.odometer != null
            ? jsNumberString(record.odometer!)
            : '';
        _title.text = record.title ?? '';
        _kind = record.type;
        _selected = [...record.serviceTypes];
        for (final c in _costs.values) {
          c.dispose();
        }
        _costs.clear();
        for (final item in record.items) {
          _setCost(item.serviceType, jsNumberString(item.amount));
        }
        _discount.text = record.discount > 0
            ? jsNumberString(record.discount)
            : '';
        _locationId = record.locationId;
        _driverId = record.driverId;
        _paymentName = record.paymentMethod ?? '';
        _notes.text = record.notes ?? '';
        _attachments = parseAttachments(record.attachments);
        _partsCostKeep = record.partsCost;
        _laborCostKeep = record.laborCost;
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
      final routine = await SafetyCheckRepository(_db)
          .backsReminder(reminder.id);
      if (!_alive) return;
      setState(() {
        _safetyCheck = routine;
        _reminderId = reminder.id;
        _reminderCompletionCount =
            reminder.completedCount +
            (reminder.status == ReminderStatus.done ? 0 : 1);
        _attachments = parseAttachments(reminder.attachments);
        if (reminder.title.isNotEmpty) _title.text = reminder.title;
        final category = reminder.category;
        final serviceType = category != null && category.isNotEmpty
            ? category
            : reminder.title;
        if (serviceType.isNotEmpty) _selected = [serviceType];
        // The due meter is a target, not the actual meter at service time.
        _odometer.text = jsNumberString(reminderVehicle.odometer);
        final description = reminder.description;
        if (description != null && description.isNotEmpty) {
          _notes.text = reminder.scheduleId != null
              ? description.replaceAll(RegExp(r'\[schedule:\d+\]'), '').trim()
              : description;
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

  void _toggleType(String name) => setState(() {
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
      final odometerText = _odometer.text.trim();
      final odometerValue = odometerText.isEmpty
          ? null
          : jsNumber(odometerText);
      if (odometerValue != null && (odometerValue.isNaN || odometerValue < 0)) {
        next.odometer = l.commonValidationInvalidOdometer;
      }
      if (_selected.isEmpty) {
        next.serviceTypes = l.maintenanceServiceFormSelectType;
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
      setState(() => _errors = next);
      if (next.any) return;

      final total = _total;
      if (!await _validator.validate(
        LogDraft(
          kind: LogKind.service,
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

      await _submission.commit(_db, () async {
        final cleanTitle = _title.text.trim();
        final notes = _notes.text.trim();
        final payment = _paymentName.trim();
        final input = MaintenanceInput(
          vehicleId: vehicleId,
          date: _date.trim(),
          time: _time.trim().isEmpty ? null : _time.trim(),
          title: cleanTitle.isEmpty ? null : cleanTitle,
          type: _kind,
          serviceType: _selected.first,
          serviceTypes: _selected,
          items: [
            for (final name in _selected)
              (serviceType: name, amount: _costOf(name)),
          ],
          description: null,
          cost: total,
          partsCost: _partsCostKeep,
          laborCost: _laborCostKeep,
          totalCost: total,
          discount: _discountClean,
          odometer: odometerValue,
          locationId: _locationId,
          driverId: _driverId,
          paymentMethod: payment.isEmpty ? null : payment,
          notes: notes.isEmpty ? null : notes,
          attachments: _attachments.isNotEmpty
              ? jsonEncode(_attachments)
              : null,
        );
        final records = MaintenanceRepository(_db);
        final editingId = _editingId;
        if (editingId != null) {
          await records.update(editingId, input);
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
            () => records.create(input),
          );
        }
      });
      if (_submission.isCurrent() && mounted) context.pop();
    } catch (error) {
      debugPrint('Service log save failed: $error');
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
                ? l.maintenanceServiceFormEdit
                : l.maintenanceServiceFormNew,
            style: tw(TwSize.xl, TwWeight.bold, p.foreground),
          ),
        ),
        Pressed(
          opacity: 0.7,
          semanticLabel: l.commonClose,
          onTap: _submission.saving ? null : () => context.pop(),
          child: Container(
            width: sp(10),
            height: sp(10),
            decoration: BoxDecoration(
              color: p.backgroundElevated,
              shape: BoxShape.circle,
            ),
            child: Icon(Ionicons.close, size: 22, color: p.foreground),
          ),
        ),
      ],
    ),
  );

  Widget _fields(AppPalette p, AppLocalizations l, AppFormat f) {
    final selectedCount = _selected.length;
    final paymentValueId = _paymentItems
        .where((i) => i.name.toLowerCase() == _paymentName.trim().toLowerCase())
        .firstOrNull
        ?.id;
    final danger = tw(TwSize.xs, TwWeight.regular, p.danger);
    final label = tw(TwSize.sm, TwWeight.medium, p.foreground);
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
              _safetyCheck = false;
            });
            _applyVehicle(vehicle);
            ref.read(settingsRepositoryProvider).setLastVehicleId(id);
          },
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: sp(1.5),
          children: [
            Text(l.maintenanceServiceFormNature, style: label),
            Wrap(
              spacing: sp(2),
              runSpacing: sp(2),
              children: [
                for (final option in MaintenanceKind.values)
                  _kindPill(p, option, _kindLabel(l, option)),
              ],
            ),
          ],
        ),
        AppFormField(
          label: l.maintenanceServiceFormTitle,
          controller: _title,
          placeholder: l.maintenanceServiceFormTitlePlaceholder,
          textCapitalization: TextCapitalization.sentences,
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: sp(3),
          children: [
            Expanded(
              child: DateField(
                label: l.commonDateTimeDate,
                value: _date,
                onChanged: (v) => setState(() => _date = v),
                error: _errors.date,
              ),
            ),
            Expanded(
              child: TimeField(
                label: l.commonDateTimeTime,
                value: _time,
                onChanged: (v) => setState(() => _time = v),
                error: _errors.time,
              ),
            ),
          ],
        ),
        AppFormField(
          label: l.maintenanceServiceFormOdometer(
            f.odometerUnitSuffix(_odometerUnit?.name),
          ),
          controller: _odometer,
          placeholder: l.maintenanceServiceFormOdometerPlaceholder,
          keyboardType: TextInputType.number,
          error: _errors.odometer,
          hint: _lastReading != null
              ? l.maintenanceServiceFormLastRecorded(
                  f.km(_lastReading!, _odometerUnit?.name),
                )
              : null,
          mono: true,
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: sp(1.5),
          children: [
            Text(
              selectedCount > 0
                  ? l.maintenanceServiceFormServiceType(selectedCount)
                  : l.maintenanceServiceFormServiceTypeLabel,
              style: label,
            ),
            Pressed(
              opacity: 1,
              semanticLabel: l.maintenanceServiceFormSelectServiceTypes,
              onTap: _openTypes,
              child: Container(
                padding: EdgeInsetsDirectional.fromSTEB(
                  sp(4),
                  sp(2.5),
                  sp(2.5),
                  sp(2.5),
                ),
                decoration: BoxDecoration(
                  color: p.card,
                  border: Border.all(
                    color: _errors.serviceTypes != null ? p.danger : p.border,
                  ),
                  borderRadius: BorderRadius.circular(radiusXl),
                ),
                child: ExcludeSemantics(
                  child: Row(
                    spacing: sp(3),
                    children: [
                      Expanded(
                        child: Text(
                          l.maintenanceServiceFormSelectServiceTypes,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: tw(
                            TwSize.base,
                            TwWeight.regular,
                            p.foregroundMuted,
                          ),
                        ),
                      ),
                      Container(
                        width: sp(9),
                        height: sp(9),
                        decoration: BoxDecoration(
                          color: p.brand,
                          borderRadius: BorderRadius.circular(radiusLg),
                        ),
                        child: Icon(
                          Ionicons.searchOutline,
                          size: 19,
                          color: p.onBrand,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (selectedCount > 0)
              Padding(
                padding: EdgeInsets.only(top: sp(2)),
                child: Wrap(
                  spacing: sp(2),
                  runSpacing: sp(2),
                  children: [
                    for (final name in _selected) _typeChip(p, l, name),
                  ],
                ),
              ),
            if (_errors.serviceTypes != null)
              Text(_errors.serviceTypes!, style: danger),
          ],
        ),
        if (selectedCount > 0)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: sp(1.5),
            children: [
              Text(l.maintenanceServiceFormCostPerType, style: label),
              for (final name in _selected)
                Row(
                  key: ValueKey('cost-${name.toLowerCase()}'),
                  spacing: sp(2),
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tw(TwSize.sm, TwWeight.regular, p.foreground),
                      ),
                    ),
                    Container(
                      width: sp(28),
                      padding: EdgeInsets.symmetric(
                        horizontal: sp(4),
                        vertical: sp(3),
                      ),
                      decoration: BoxDecoration(
                        color: p.card,
                        border: Border.all(color: p.border),
                        borderRadius: BorderRadius.circular(radius2xl),
                      ),
                      child: Semantics(
                        label: name,
                        textField: true,
                        child: TextField(
                          controller: _costField(name),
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
                      semanticLabel: l.maintenanceServiceFormRemoveType(name),
                      onTap: () => _toggleType(name),
                      child: Container(
                        width: sp(10),
                        height: sp(10),
                        decoration: BoxDecoration(
                          color: p.backgroundElevated,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Ionicons.close,
                          size: 18,
                          color: p.foregroundMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              if (_errors.costs != null) Text(_errors.costs!, style: danger),
            ],
          ),
        AppFormField(
          label: l.maintenanceServiceFormDiscount,
          controller: _discount,
          placeholder: l.maintenanceExpenseFormDiscountPlaceholder,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          error: _errors.discount,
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
                l.maintenanceServiceFormTotal,
                style: tw(TwSize.sm, TwWeight.medium, p.foregroundMuted),
              ),
              Text(
                f.money(_total),
                key: const Key('service-total'),
                style: tw(TwSize.x2l, TwWeight.bold, p.brand, mono: true),
              ),
            ],
          ),
        ),
        ListSelectField(
          label: l.maintenanceServiceFormLocation,
          category: ListCategory.place,
          valueId: _locationId,
          onChanged: (id, _) => setState(() => _locationId = id),
          placeholder: l.maintenanceServiceFormSelectLocation,
        ),
        ListSelectField(
          label: l.maintenanceServiceFormDriver,
          category: ListCategory.driver,
          valueId: _driverId,
          onChanged: (id, _) => setState(() => _driverId = id),
          placeholder: l.maintenanceServiceFormSelectDriver,
        ),
        ListSelectField(
          label: l.maintenanceServiceFormPayment,
          category: ListCategory.paymentMethod,
          valueId: paymentValueId,
          onChanged: (_, item) => setState(() {
            _paymentName = item?.name ?? '';
            if (item != null && !_paymentItems.any((e) => e.id == item.id)) {
              _paymentItems = [..._paymentItems, item];
            }
          }),
          placeholder: l.maintenanceServiceFormSelectPayment,
        ),
        AppFormField(
          label: l.maintenanceServiceFormNotes,
          controller: _notes,
          placeholder: l.maintenanceFormNotesPlaceholder,
          textCapitalization: TextCapitalization.sentences,
          maxLines: null,
          minLines: 3,
        ),
        if (_safetyCheck)
          Text(
            l.maintenanceSafetyFree,
            style: tw(TwSize.xs, TwWeight.regular, p.foregroundMuted),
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
        Pressed(
          opacity: 0.9,
          onTap: _submission.saving || _vehicleLoading || _attachmentBusy
              ? null
              : _save,
          child: Container(
            alignment: Alignment.center,
            padding: EdgeInsets.symmetric(vertical: sp(4)),
            decoration: BoxDecoration(
              color: p.brand,
              borderRadius: BorderRadius.circular(radius2xl),
            ),
            child: Text(
              _submission.saving
                  ? l.maintenanceServiceFormSaving
                  : _editingId != null
                  ? l.maintenanceServiceFormSaveChanges
                  : l.maintenanceServiceFormAddService,
              style: tw(TwSize.base, TwWeight.semibold, p.onBrand),
            ),
          ),
        ),
      ],
    );
  }

  String _kindLabel(AppLocalizations l, MaintenanceKind kind) => switch (kind) {
    MaintenanceKind.preventive => l.maintenanceServiceFormKindPreventive,
    MaintenanceKind.corrective => l.maintenanceServiceFormKindCorrective,
    MaintenanceKind.other => l.maintenanceServiceFormKindOther,
  };

  Widget _kindPill(AppPalette p, MaintenanceKind option, String text) {
    final active = option == _kind;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: active,
      child: Pressed(
        opacity: 1,
        semanticLabel: text,
        onTap: () => setState(() => _kind = option),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: sp(3), vertical: sp(1.5)),
          decoration: BoxDecoration(
            color: active ? p.brand : p.card,
            border: Border.all(color: active ? p.brand : p.border),
            borderRadius: BorderRadius.circular(999),
          ),
          child: ExcludeSemantics(
            child: Text(
              text,
              style: tw(
                TwSize.sm,
                active ? TwWeight.semibold : TwWeight.regular,
                active ? p.onBrand : p.foreground,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _typeChip(AppPalette p, AppLocalizations l, String name) => Pressed(
    opacity: 1,
    semanticLabel: '${l.commonRemove}: $name',
    onTap: () => _toggleType(name),
    child: Container(
      constraints: BoxConstraints(minHeight: sp(11)),
      padding: EdgeInsets.symmetric(horizontal: sp(3), vertical: sp(2)),
      decoration: BoxDecoration(
        color: p.card,
        border: Border.all(color: p.brand),
        borderRadius: BorderRadius.circular(999),
      ),
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: sp(2),
          children: [
            Text(name, style: tw(TwSize.sm, TwWeight.medium, p.brand)),
            Icon(Ionicons.close, size: 18, color: p.brand),
          ],
        ),
      ),
    ),
  );

  void _openTypes() => showMultiTypePicker(
    context,
    db: _db,
    title: AppLocalizations.of(context).maintenanceServiceFormTypesTitle,
    category: ListCategory.serviceType,
    selected: _selected,
    onToggle: _toggleType,
    onAdded: _addedType,
    extraNames: _extraTypes,
  );
}
