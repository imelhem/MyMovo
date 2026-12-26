// Port of legacy-rn/src/app/reading-form.tsx.
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/providers.dart';
import '../../core/dates.dart';
import '../../core/js_number.dart';
import '../../data/db/database.dart' show AppDatabase;
import '../../data/lists/lists.dart';
import '../../data/logs/readings.dart';
import '../../data/validation/log_validation.dart';
import '../../data/vehicles/vehicles.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/alert.dart';
import '../../shared/log_form/form_chrome.dart';
import '../../shared/log_form/inactive_vehicle_guard.dart';
import '../../shared/log_form/log_validator.dart';
import '../../shared/meter_labels.dart';
import '../../shared/widgets/attachment_field.dart';
import '../../shared/widgets/form_fields.dart';
import '../../shared/widgets/list_select_field.dart';
import '../../shared/widgets/vehicle_dropdown.dart';
import '../../app/router.dart';

class _Errors {
  String? date, time, odometer;
  bool get any => [date, time, odometer].any((e) => e != null);
}

int? _param(String? value) =>
    value == null || value.isEmpty ? null : int.tryParse(value);

class ReadingFormScreen extends ConsumerStatefulWidget {
  const ReadingFormScreen({super.key, this.idParam, this.vehicleParam});

  final String? idParam;
  final String? vehicleParam;

  @override
  ConsumerState<ReadingFormScreen> createState() => _ReadingFormState();
}

class _ReadingFormState extends ConsumerState<ReadingFormScreen> {
  late final int? _editingId = _param(widget.idParam);
  late final AppDatabase _db = ref.read(databaseProvider);
  late final _validator = LogValidator(
    db: _db,
    format: () => ref.read(appFormatProvider),
  );
  late final _guard = InactiveVehicleGuard(db: _db, adding: _editingId == null);

  int? _vehicleId;
  OdometerUnit? _odometerUnit;
  var _vehicles = <Vehicle>[];
  num? _lastReading;
  var _date = todayIso();
  var _time = nowTime();
  final _odometer = TextEditingController();
  int? _driverId;
  final _notes = TextEditingController();
  var _attachments = <String>[];
  var _errors = _Errors();
  var _saving = false;
  var _attachmentBusy = false;
  var _vehicleRequest = 0;
  var _vehicleLoading = false;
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
    _odometer.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _applyVehicle(Vehicle? vehicle) async {
    if (vehicle == null) return;
    setState(() {
      _vehicleId = vehicle.id;
      _guard.watchVehicle(vehicle.id);
      _odometerUnit = vehicle.odometerUnit;
      _vehicleLoading = true;
    });
    final request = ++_vehicleRequest;
    try {
      final reading = await VehicleRepository(_db).latestOdometer(
        vehicle.id,
        exclude: _editingId != null
            ? (source: OdometerSource.readings, id: _editingId)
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

    final editingId = _editingId;
    if (editingId == null) return;
    final reading = await ReadingRepository(_db).byId(editingId);
    if (!_alive || reading == null) return;
    final recordVehicle = list
        .where((v) => v.id == reading.vehicleId)
        .firstOrNull;
    if (recordVehicle != null) await _applyVehicle(recordVehicle);
    if (!_alive) return;
    setState(() {
      _date = reading.date;
      _time = reading.time ?? '';
      _odometer.text = jsNumberString(reading.odometer);
      _driverId = reading.driverId;
      _notes.text = reading.notes ?? '';
      _attachments = parseAttachments(reading.attachments);
    });
  }

  Future<void> _save() async {
    if (_saving || _vehicleLoading || _attachmentBusy) return;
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
    final odometerValue = _odometer.text.trim().isEmpty
        ? null
        : jsNumber(_odometer.text);
    if (odometerValue == null || odometerValue.isNaN || odometerValue <= 0) {
      next.odometer = l.commonValidationInvalidOdometer;
    }
    setState(() => _errors = next);
    if (next.any) return;

    if (!await _validator.validate(
      LogDraft(
        kind: LogKind.reading,
        vehicleId: vehicleId,
        id: _editingId,
        date: _date,
        time: _time,
        odometer: odometerValue,
      ),
    )) {
      return;
    }

    setState(() => _saving = true);
    try {
      final notes = _notes.text.trim();
      final input = ReadingInput(
        vehicleId: vehicleId,
        date: _date.trim(),
        time: _time.trim().isEmpty ? null : _time.trim(),
        odometer: odometerValue ?? 0,
        driverId: _driverId,
        notes: notes.isEmpty ? null : notes,
        attachments: _attachments.isNotEmpty ? jsonEncode(_attachments) : null,
      );
      final readings = ReadingRepository(_db);
      final editingId = _editingId;
      if (editingId != null) {
        await readings.update(editingId, input);
      } else {
        await readings.create(input);
      }
      if (mounted) context.popOrHome();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(appFormatProvider);
    return FormScreen(
      title: _editingId != null
          ? l.maintenanceReadingFormEdit
          : l.maintenanceReadingFormNew,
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
            setState(() => _errors = _Errors());
            _applyVehicle(vehicle);
            ref.read(settingsRepositoryProvider).setLastVehicleId(id);
          },
        ),
        // App UI design: the reading first, on the brand drums.
        OdometerDrumField(
          label: usageMeterLabelWithUnit(l, f, _odometerUnit?.name),
          controller: _odometer,
          unit: f.odometerUnitSuffix(_odometerUnit?.name),
          placeholder: _lastReading?.round().toString() ?? '0',
          decimal: true,
          error: _errors.odometer,
          last: _lastReading,
          formatDistance: (d) => f.km(d, _odometerUnit?.name),
          title: _odometerUnit == OdometerUnit.hours
              ? l.readingFormQuestionHours
              : l.readingFormQuestion,
          moreThanLast: l.readingFormMoreThanLast,
          hint: _lastReading != null
              ? l.maintenanceReadingFormLastRecorded(
                  f.km(_lastReading!, _odometerUnit?.name),
                )
              : null,
        ),
        FieldGroup(
          rows: [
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
              ListSelectField(
                label: l.maintenanceReadingFormDriver,
                category: ListCategory.driver,
                valueId: _driverId,
                onChanged: (id, _) => setState(() => _driverId = id),
                placeholder: l.maintenanceReadingFormSelectDriver,
              ),
            ],
            [
              AppFormField(
                label: l.maintenanceReadingFormNote,
                controller: _notes,
                placeholder: l.maintenanceReadingFormNotePlaceholder,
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
              : l.maintenanceReadingFormAddReading,
          onTap: _saving || _vehicleLoading || _attachmentBusy ? null : _save,
        ),
      ],
    );
  }
}
