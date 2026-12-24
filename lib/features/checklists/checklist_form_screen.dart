// Port of legacy-rn/src/app/checklist-form.tsx: starts a checklist run from
// a template. Runs are only created here; the run screen edits them.
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/ionicons.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/dates.dart';
import '../../data/checklists/checklists.dart';
import '../../data/db/database.dart' show AppDatabase;
import '../../data/validation/log_validation.dart';
import '../../data/vehicles/vehicles.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/alert.dart';
import '../../shared/log_form/form_chrome.dart';
import '../../shared/log_form/inactive_vehicle_guard.dart';
import '../../shared/log_form/log_validator.dart';
import '../../shared/widgets/attachment_field.dart';
import '../../shared/widgets/form_fields.dart';
import '../../shared/widgets/tw.dart';
import '../../shared/widgets/vehicle_dropdown.dart';

class _Errors {
  String? date, time, template;
  bool get any => [date, time, template].any((e) => e != null);
}

int? _param(String? value) =>
    value == null || value.isEmpty ? null : int.tryParse(value);

class ChecklistFormScreen extends ConsumerStatefulWidget {
  const ChecklistFormScreen({super.key, this.vehicleParam, this.templateParam});

  final String? vehicleParam;
  final String? templateParam;

  @override
  ConsumerState<ChecklistFormScreen> createState() => _ChecklistFormState();
}

class _ChecklistFormState extends ConsumerState<ChecklistFormScreen> {
  late final AppDatabase _db = ref.read(databaseProvider);
  late final _validator = LogValidator(
    db: _db,
    format: () => ref.read(appFormatProvider),
  );
  late final _guard = InactiveVehicleGuard(db: _db, adding: true);

  int? _vehicleId;
  var _vehicles = <Vehicle>[];
  var _templates = <ChecklistTemplate>[];
  late int? _templateId = _param(widget.templateParam);
  var _checks = <({String label, bool checked})>[];
  var _date = todayIso();
  var _time = nowTime();
  final _notes = TextEditingController();
  var _errors = _Errors();
  var _saving = false;
  var _attachmentBusy = false;
  var _attachments = <String>[];
  var _alive = true;
  var _itemsRequest = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _alive = false;
    _validator.dispose();
    _guard.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _applyVehicle(Vehicle? vehicle) {
    if (vehicle == null) return;
    _vehicleId = vehicle.id;
    _guard.watchVehicle(vehicle.id);
  }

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
    setState(() => _applyVehicle(vehicle));
    if (vehicle != null) settings.setLastVehicleId(vehicle.id);

    final checklists = ChecklistRepository(_db);
    final templates = await checklists.templates();
    if (!_alive) return;
    final initial = _param(widget.templateParam);
    final resolved = initial != null && templates.any((t) => t.id == initial)
        ? initial
        : templates.firstOrNull?.id;
    setState(() {
      _templates = templates;
      _templateId = resolved;
    });
    if (resolved != null) await _loadItems(resolved);
  }

  Future<void> _loadItems(int templateId) async {
    final request = ++_itemsRequest;
    final items = await ChecklistRepository(_db).templateItems(templateId);
    if (!_alive || request != _itemsRequest) return;
    setState(
      () => _checks = [for (final i in items) (label: i.label, checked: false)],
    );
  }

  void _selectTemplate(int id) {
    setState(() => _templateId = id);
    _loadItems(id);
  }

  void _toggle(int index) => setState(() {
    _checks = [
      for (final (i, item) in _checks.indexed)
        i == index ? (label: item.label, checked: !item.checked) : item,
    ];
  });

  int get _doneCount => _checks.where((c) => c.checked).length;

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

    final next = _Errors();
    if (!isValidIsoDate(_date)) next.date = l.commonValidationInvalidDate;
    if (_time.trim().isNotEmpty && !isValidTime(_time)) {
      next.time = l.commonValidationInvalidTime;
    }
    final templateId = _templateId;
    if (templateId == null) {
      next.template = l.maintenanceChecklistFormSelectChecklist;
    }
    setState(() => _errors = next);
    if (next.any) return;

    if (!await _validator.validate(
      LogDraft(
        kind: LogKind.checklist,
        vehicleId: vehicleId,
        date: _date,
        time: _time,
        category: '$templateId',
      ),
    )) {
      return;
    }

    setState(() => _saving = true);
    try {
      final notes = _notes.text.trim();
      await ChecklistRepository(_db).createRun(
        ChecklistRunInput(
          vehicleId: vehicleId,
          templateId: templateId,
          date: _date.trim(),
          time: _time.trim().isEmpty ? null : _time.trim(),
          attachments: _attachments.isNotEmpty
              ? jsonEncode(_attachments)
              : null,
          notes: notes.isEmpty ? null : notes,
          items: _checks,
        ),
      );
      if (mounted) context.pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final label = tw(TwSize.sm, TwWeight.medium, p.foreground);
    return FormScreen(
      title: l.maintenanceChecklistFormNew,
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
            final vehicle =
                returned ?? _vehicles.where((v) => v.id == id).firstOrNull;
            if (vehicle == null || (id == _vehicleId && returned == null)) {
              return;
            }
            setState(() {
              _errors = _Errors();
              _applyVehicle(vehicle);
            });
            ref.read(settingsRepositoryProvider).setLastVehicleId(id);
          },
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: sp(1.5),
          children: [
            Text(l.maintenanceChecklistFormChecklist, style: label),
            Wrap(
              spacing: sp(2),
              runSpacing: sp(2),
              children: [for (final t in _templates) _templatePill(p, t)],
            ),
            if (_errors.template != null)
              Text(
                _errors.template!,
                style: tw(TwSize.xs, TwWeight.regular, p.danger),
              ),
          ],
        ),
        DateTimeRow(
          date: DateField(
            label: l.commonDateTimeDate,
            value: _date,
            onChanged: (v) => setState(() => _date = v),
            error: _errors.date,
          ),
          time: TimeField(
            label: l.commonDateTimeTime,
            value: _time,
            onChanged: (v) => setState(() => _time = v),
            error: _errors.time,
          ),
        ),
        if (_checks.isNotEmpty)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: sp(1.5),
            children: [
              Text(
                l.maintenanceChecklistFormItems(_doneCount, _checks.length),
                style: label,
              ),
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
                    for (final (i, item) in _checks.indexed)
                      _checkRow(p, i, item),
                  ],
                ),
              ),
            ],
          ),
        AppFormField(
          label: l.maintenanceChecklistFormNotes,
          controller: _notes,
          placeholder: l.maintenanceFormNotesPlaceholder,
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
              : l.maintenanceChecklistFormSave(_doneCount, _checks.length),
          onTap: _saving || _attachmentBusy ? null : _save,
        ),
      ],
    );
  }

  Widget _templatePill(AppPalette p, ChecklistTemplate t) {
    final active = t.id == _templateId;
    final text = '${t.name} (${t.itemCount})';
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: active,
      child: Pressed(
        opacity: 1,
        semanticLabel: text,
        onTap: () => _selectTemplate(t.id),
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

  Widget _checkRow(
    AppPalette p,
    int index,
    ({String label, bool checked}) item,
  ) => Semantics(
    checked: item.checked,
    child: Pressed(
      opacity: 1,
      semanticLabel: item.label,
      onTap: () => _toggle(index),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: sp(4), vertical: sp(3)),
        decoration: BoxDecoration(
          border: index > 0 ? Border(top: BorderSide(color: p.border)) : null,
        ),
        child: ExcludeSemantics(
          child: Row(
            spacing: sp(3),
            children: [
              Container(
                width: sp(6),
                height: sp(6),
                decoration: BoxDecoration(
                  color: item.checked ? p.brand : null,
                  border: Border.all(color: item.checked ? p.brand : p.border),
                  borderRadius: BorderRadius.circular(radiusMd),
                ),
                child: item.checked
                    ? Icon(Ionicons.checkmark, size: 16, color: p.onBrand)
                    : null,
              ),
              Expanded(
                child: Text(
                  item.label,
                  style:
                      tw(
                        TwSize.base,
                        TwWeight.regular,
                        item.checked ? p.foregroundMuted : p.foreground,
                      ).copyWith(
                        decoration: item.checked
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
