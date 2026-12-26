// Port of legacy-rn/src/app/insurance-form.tsx: create or edit a policy.
// The end date is optional (open-ended policy) and can be cleared. The
// status pills write the stored status; the list derives expiry itself.
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/dates.dart';
import '../../core/js_number.dart';
import '../../data/db/database.dart' show AppDatabase;
import '../../data/insurance/insurance.dart';
import '../../data/vehicles/vehicles.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/alert.dart';
import '../../shared/log_form/form_chrome.dart';
import '../../shared/log_form/inactive_vehicle_guard.dart';
import '../../shared/widgets/attachment_field.dart';
import '../../shared/widgets/card_segments.dart';
import '../../shared/widgets/form_fields.dart';
import '../../shared/widgets/tw.dart';
import '../../shared/widgets/vehicle_dropdown.dart';
import 'insurance_labels.dart';
import '../../app/router.dart';

class _Errors {
  String? provider, startDate, endDate, premium, deductible, coverageAmount;
  bool get any => [
    provider,
    startDate,
    endDate,
    premium,
    deductible,
    coverageAmount,
  ].any((e) => e != null);
}

/// Legacy `parseAmount`: null when empty, [invalidAmount] when not a
/// non-negative finite number (JS `Number`).
const invalidAmount = double.nan;
num? parseAmount(String raw) {
  final text = raw.trim();
  if (text.isEmpty) return null;
  final value = jsNumber(text);
  return !value.isFinite || value < 0 ? invalidAmount : value;
}

int? _param(String? value) =>
    value == null || value.isEmpty ? null : int.tryParse(value);

class InsuranceFormScreen extends ConsumerStatefulWidget {
  const InsuranceFormScreen({super.key, this.idParam, this.vehicleParam});

  final String? idParam;
  final String? vehicleParam;

  @override
  ConsumerState<InsuranceFormScreen> createState() => _InsuranceFormState();
}

class _InsuranceFormState extends ConsumerState<InsuranceFormScreen> {
  late final int? _editingId = _param(widget.idParam);
  late final AppDatabase _db = ref.read(databaseProvider);
  late final _guard = InactiveVehicleGuard(db: _db, adding: _editingId == null);

  var _vehicles = <Vehicle>[];
  int? _vehicleId;
  final _provider = TextEditingController();
  final _policyNumber = TextEditingController();
  var _policyType = policyTypes.first;
  final _premium = TextEditingController();
  final _deductible = TextEditingController();
  final _coverage = TextEditingController();
  var _startDate = todayIso();
  var _endDate = '';
  var _status = PolicyStatus.active;
  final _notes = TextEditingController();
  var _attachments = <String>[];
  var _errors = _Errors();
  var _saving = false;
  var _attachmentBusy = false;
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
    for (final c in [
      _provider,
      _policyNumber,
      _premium,
      _deductible,
      _coverage,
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
    final vehiclesRepo = VehicleRepository(_db);
    final list = await vehiclesRepo.all();
    if (!_alive) return;
    setState(() => _vehicles = list);
    final wanted = _param(widget.vehicleParam);
    var vehicle = wanted != null
        ? list.where((v) => v.id == wanted).firstOrNull
        : null;
    if (vehicle == null) {
      final lastId = await ref.read(settingsRepositoryProvider).lastVehicleId();
      vehicle =
          (lastId != null
              ? list.where((v) => v.id == lastId).firstOrNull
              : null) ??
          list.firstOrNull ??
          await vehiclesRepo.primary();
    }
    if (!_alive) return;
    // The record wins over the remembered vehicle.
    final editingId = _editingId;
    if (editingId != null) {
      final policy = await InsuranceRepository(_db).byId(editingId);
      if (!_alive || policy == null) return;
      setState(() {
        _setVehicle(policy.vehicleId);
        _provider.text = policy.provider;
        _policyNumber.text = policy.policyNumber ?? '';
        _policyType = policy.policyType;
        _premium.text = policy.premium > 0
            ? jsNumberString(policy.premium)
            : '';
        _deductible.text = policy.deductible != null
            ? jsNumberString(policy.deductible!)
            : '';
        _coverage.text = policy.coverageAmount != null
            ? jsNumberString(policy.coverageAmount!)
            : '';
        _startDate = policy.startDate;
        _endDate = policy.endDate ?? '';
        _status = policy.status;
        _notes.text = policy.notes ?? '';
        _attachments = parseAttachments(policy.attachments);
      });
      return;
    }
    if (vehicle != null) setState(() => _setVehicle(vehicle!.id));
  }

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

    final providerText = _provider.text.trim();
    final startText = _startDate.trim();
    final endText = _endDate.trim();
    final next = _Errors();
    if (providerText.isEmpty) next.provider = l.commonValidationRequired;
    if (startText.isEmpty) {
      next.startDate = l.commonValidationRequired;
    } else if (!isValidIsoDate(startText)) {
      next.startDate = l.commonValidationInvalidDate;
    }
    if (endText.isNotEmpty) {
      if (!isValidIsoDate(endText)) {
        next.endDate = l.commonValidationInvalidDate;
      } else if (isValidIsoDate(startText) &&
          endText.compareTo(startText) < 0) {
        next.endDate = l.commonValidationEndBeforeStart;
      }
    }
    final premium = parseAmount(_premium.text);
    final deductible = parseAmount(_deductible.text);
    final coverage = parseAmount(_coverage.text);
    bool bad(num? v) => v != null && v.isNaN;
    if (bad(premium)) next.premium = l.commonValidationInvalidNumber;
    if (bad(deductible)) next.deductible = l.commonValidationInvalidNumber;
    if (bad(coverage)) next.coverageAmount = l.commonValidationInvalidNumber;
    setState(() => _errors = next);
    if (next.any) return;

    setState(() => _saving = true);
    try {
      final number = _policyNumber.text.trim();
      final notes = _notes.text.trim();
      final input = InsurancePolicyInput(
        vehicleId: vehicleId,
        provider: providerText,
        policyNumber: number.isEmpty ? null : number,
        policyType: _policyType,
        premium: premium ?? 0,
        deductible: deductible,
        coverageAmount: coverage,
        startDate: startText,
        endDate: endText.isEmpty ? null : endText,
        status: _status,
        notes: notes.isEmpty ? null : notes,
        attachments: _attachments.isNotEmpty ? jsonEncode(_attachments) : null,
      );
      final repo = InsuranceRepository(_db);
      final editingId = _editingId;
      if (editingId != null) {
        await repo.update(editingId, input);
      } else {
        await repo.create(input);
      }
      await ref.read(settingsRepositoryProvider).setLastVehicleId(vehicleId);
      if (mounted) context.popOrHome();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    const decimal = TextInputType.numberWithOptions(decimal: true);
    return FormScreen(
      title: _editingId != null ? l.insuranceFormEdit : l.insuranceFormNew,
      overlays: [InactiveVehicleDialog(guard: _guard)],
      children: [
        // App UI design: the vehicle pill carries no caption.
        Semantics(
          label: l.insuranceFormVehicle,
          container: true,
          child: _vehicles.isNotEmpty && _vehicleId != null
              ? VehicleDropdown(
                  vehicles: _vehicles,
                  selectedId: _vehicleId,
                  onSelect: (id, returned) {
                    setState(() {
                      _vehicles = withReturnedVehicle(_vehicles, id, returned);
                      _setVehicle(id);
                    });
                    ref.read(settingsRepositoryProvider).setLastVehicleId(id);
                  },
                )
              : AddVehicleButton(label: l.insuranceFormAddVehicle),
        ),
        FieldGroup(
          rows: [
            [
              AppFormField(
                label: l.insuranceFormProvider,
                controller: _provider,
                placeholder: l.insuranceFormProviderPlaceholder,
                textCapitalization: TextCapitalization.words,
                error: _errors.provider,
              ),
            ],
            [
              AppFormField(
                label: l.insuranceFormPolicyNumber,
                controller: _policyNumber,
                placeholder: l.insuranceFormPolicyNumberPlaceholder,
                textCapitalization: TextCapitalization.characters,
                mono: true,
              ),
            ],
          ],
        ),
        LabeledGroup(
          label: l.insuranceFormPolicyType,
          child: PillWrap(
            children: [
              for (final option in policyTypes)
                ChoicePill(
                  label: policyTypeLabel(l, option),
                  active: option == _policyType,
                  onTap: () => setState(() => _policyType = option),
                ),
            ],
          ),
        ),
        FieldGroup(
          rows: [
            [
              AppFormField(
                label: l.insuranceFormPremium,
                controller: _premium,
                placeholder: l.insuranceFormPremiumPlaceholder,
                keyboardType: decimal,
                error: _errors.premium,
                mono: true,
              ),
            ],
            [
              AppFormField(
                label: l.insuranceFormDeductible,
                controller: _deductible,
                placeholder: '0',
                keyboardType: decimal,
                error: _errors.deductible,
                mono: true,
              ),
              AppFormField(
                label: l.insuranceFormCoverageAmount,
                controller: _coverage,
                placeholder: '0',
                keyboardType: decimal,
                error: _errors.coverageAmount,
                mono: true,
              ),
            ],
          ],
        ),
        FieldGroup(
          rows: [
            [
              DateField(
                label: l.insuranceFormStartDate,
                value: _startDate,
                onChanged: (v) => setState(() => _startDate = v),
                error: _errors.startDate,
              ),
              DateField(
                label: l.insuranceFormEndDate,
                value: _endDate,
                onChanged: (v) => setState(() => _endDate = v),
                error: _errors.endDate,
              ),
            ],
            [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
                child: Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: Text(
                        l.insuranceFormEndDateOptional,
                        style: tw(TwSize.sm, TwWeight.regular, p.foreground),
                      ),
                    ),
                    if (_endDate.isNotEmpty)
                      Pressed(
                        opacity: 0.7,
                        semanticLabel: l.insuranceFormClearEndDate,
                        onTap: () => setState(() => _endDate = ''),
                        child: ExcludeSemantics(
                          child: Text(
                            l.insuranceFormClearEndDate,
                            style: tw(TwSize.sm, TwWeight.medium, p.brand),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
        LabeledGroup(
          label: l.insuranceFormStatus,
          child: CardSegments(
            options: [
              for (final option in PolicyStatus.values)
                (option, policyStatusLabel(l, option)),
            ],
            selected: _status,
            onSelect: (option) => setState(() => _status = option),
          ),
        ),
        AppFormField(
          label: l.insuranceFormNotes,
          controller: _notes,
          placeholder: l.insuranceFormNotesPlaceholder,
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
              ? l.insuranceFormSaving
              : _editingId != null
              ? l.insuranceFormSaveChanges
              : l.insuranceFormAddPolicy,
          onTap: _saving || _attachmentBusy ? null : _save,
        ),
      ],
    );
  }
}
