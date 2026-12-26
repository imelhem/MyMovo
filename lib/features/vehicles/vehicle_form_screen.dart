// Port of legacy-rn/src/app/vehicle-form.tsx: add or edit a vehicle, its
// photo, fuel type and assigned drivers.
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/js_number.dart';
import '../../core/platform/purchases/context.dart';
import '../../core/platform/purchases/provider.dart';
import '../../core/utils/photo.dart';
import '../../data/patch.dart';
import '../../data/safety/safety_checks.dart';
import '../../data/vehicles/vehicles.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/vehicle_dropdown.dart' show documentRootProvider;
import '../../shared/labels.dart';
import '../../shared/widgets/driver_select_field.dart';
import '../../shared/widgets/form_fields.dart';
import '../../shared/widgets/tw.dart';
import '../../shared/widgets/vehicle_form_parts.dart';
import '../../shared/widgets/vehicle_fuel_type_field.dart';
import '../../app/router.dart';

class _Errors {
  String? fuelType, make, model, year, odometer;
  bool get any => [fuelType, make, model, year, odometer].any((e) => e != null);
}

int? _param(String? value) =>
    value == null || value.isEmpty ? null : int.tryParse(value);

class VehicleFormScreen extends ConsumerStatefulWidget {
  const VehicleFormScreen({super.key, this.idParam});
  final String? idParam;

  @override
  ConsumerState<VehicleFormScreen> createState() => _VehicleFormState();
}

class _VehicleFormState extends ConsumerState<VehicleFormScreen> {
  late final int? _editingId = _param(widget.idParam);
  final _name = TextEditingController();
  final _make = TextEditingController();
  final _model = TextEditingController();
  final _year = TextEditingController();
  final _plate = TextEditingController();
  final _odometer = TextEditingController();
  late var _odometerUnit = OdometerUnit.parse(
    ref.read(appFormatProvider).settings.odometerUnit,
  );
  var _fuelType = '';
  var _vehicleType = 'Car';
  var _hasAdblue = false;
  var _isPluginHybrid = false;
  var _driverIds = <int>[];
  String? _photoUri;
  var _odometerLocked = false;
  num? _originalOdometer;
  var _errors = _Errors();
  var _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in [_name, _make, _model, _year, _plate, _odometer]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    final id = _editingId;
    if (id == null) return;
    final repo = VehicleRepository(ref.read(databaseProvider));
    final vehicle = await repo.byId(id);
    if (!mounted || vehicle == null) return;
    final locked = await repo.hasLogRecords(id);
    final drivers = await repo.driverIds(vehicle.id);
    if (!mounted) return;
    setState(() {
      _name.text = vehicle.name ?? '';
      _make.text = vehicle.make;
      _model.text = vehicle.model;
      _year.text = vehicle.year != null ? '${vehicle.year}' : '';
      _plate.text = vehicle.plate ?? '';
      _odometer.text = vehicle.odometer > 0
          ? jsNumberString(vehicle.odometer)
          : '';
      _originalOdometer = vehicle.odometer;
      _odometerLocked = locked;
      _odometerUnit = vehicle.odometerUnit;
      _fuelType = vehicle.fuelType ?? '';
      _vehicleType = vehicle.vehicleType;
      _isPluginHybrid = vehicle.isPluginHybrid;
      _hasAdblue = vehicle.hasAdblue;
      _driverIds = drivers;
      _photoUri = vehicle.photoUri;
    });
  }

  Future<void> _pickPhoto(bool fromCamera) async {
    final saved = await pickVehiclePhoto(context, ref, fromCamera: fromCamera);
    if (saved == null || !mounted) return;
    // Remove the replaced photo so it doesn't leak storage.
    removePhoto(_photoUri, ref.read(documentRootProvider).value);
    setState(() => _photoUri = saved);
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    final next = _Errors();
    if (!vehicleFuelTypes.contains(_fuelType)) {
      next.fuelType = l.vehiclesFormFuelTypeRequired;
    }
    if (_make.text.trim().isEmpty) next.make = l.vehiclesFormMakeRequired;
    if (_model.text.trim().isEmpty) next.model = l.vehiclesFormModelRequired;
    final year = _year.text.trim();
    if (year.isNotEmpty &&
        (!RegExp(r'^\d{4}$').hasMatch(year) ||
            int.parse(year) < 1900 ||
            int.parse(year) > 2100)) {
      next.year = l.commonValidationInvalidYear;
    }
    final num? odometerValue = _odometerLocked && _originalOdometer != null
        ? _originalOdometer
        : _odometer.text.trim().isEmpty
        ? null
        : jsNumber(_odometer.text);
    if (odometerValue != null &&
        (!odometerValue.isFinite || odometerValue < 0)) {
      next.odometer = l.commonValidationInvalidOdometer;
    }
    setState(() => _errors = next);
    if (next.any) return;

    setState(() => _saving = true);
    try {
      final db = ref.read(databaseProvider);
      final repo = VehicleRepository(db);
      final purchases = ref.read(purchasesProvider);
      final editingId = _editingId;
      if (purchases.supported && editingId == null) {
        if (!purchases.ready ||
            !canAddVehicle((await repo.all()).length, purchases.hasPro)) {
          if (mounted) context.push('/pro');
          return;
        }
      }
      final hasAdblue = isDieselFuel(_fuelType) && _hasAdblue;
      final driverId = _driverIds.firstOrNull;
      final safety = SafetyCheckRepository(db);
      if (editingId != null) {
        await repo.update(
          editingId,
          VehiclePatch(
            name: Patch(_name.text),
            make: _make.text,
            model: _model.text,
            year: Patch(_year.text),
            plate: Patch(_plate.text),
            vehicleType: Patch(_vehicleType),
            odometer: odometerValue,
            odometerUnit: _odometerUnit,
            fuelType: Patch(_fuelType),
            isPluginHybrid: Patch(_isPluginHybrid),
            hasAdblue: hasAdblue,
            driverId: Patch(driverId),
            photoUri: Patch(_photoUri),
          ),
        );
        // A vehicle can be shared by several drivers; the links have their
        // own table, and setDrivers mirrors the first one.
        await repo.setDrivers(editingId, _driverIds);
        await safety.sync(editingId);
      } else {
        final created = await repo.create(
          NewVehicle(
            name: _name.text,
            make: _make.text,
            model: _model.text,
            year: _year.text,
            plate: _plate.text,
            vehicleType: _vehicleType,
            odometer: odometerValue,
            odometerUnit: _odometerUnit,
            fuelType: _fuelType,
            isPluginHybrid: _isPluginHybrid,
            hasAdblue: hasAdblue,
            driverId: driverId,
            photoUri: _photoUri,
          ),
        );
        if (created != null) {
          await safety.sync(created.id);
          if (_driverIds.isNotEmpty) {
            await repo.setDrivers(created.id, _driverIds);
          }
        }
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
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.manual,
          padding: const EdgeInsets.only(bottom: 40),
          child: Padding(
            padding: EdgeInsets.all(sp(4)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: sp(4),
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    _editingId != null
                        ? l.vehiclesEditVehicle
                        : l.vehiclesAddVehicle,
                    style: tw(TwSize.x2l, TwWeight.bold, p.foreground),
                  ),
                ),
                VehiclePhotoField(
                  uri: _photoUri,
                  onPick: _pickPhoto,
                  onRemove: () {
                    removePhoto(
                      _photoUri,
                      ref.read(documentRootProvider).value,
                    );
                    setState(() => _photoUri = null);
                  },
                ),
                AppFormField(
                  label: l.vehiclesFormName,
                  controller: _name,
                  placeholder: l.vehiclesFormNamePlaceholder,
                  textCapitalization: TextCapitalization.words,
                ),
                AppFormField(
                  label: l.vehiclesFormMake,
                  controller: _make,
                  placeholder: l.vehiclesFormMakePlaceholder,
                  textCapitalization: TextCapitalization.words,
                  error: _errors.make,
                ),
                AppFormField(
                  label: l.vehiclesFormModel,
                  controller: _model,
                  placeholder: l.vehiclesFormModelPlaceholder,
                  textCapitalization: TextCapitalization.words,
                  error: _errors.model,
                ),
                AppFormField(
                  label: l.vehiclesFormYear,
                  controller: _year,
                  placeholder: l.vehiclesFormYearPlaceholder,
                  keyboardType: TextInputType.number,
                  inputFormatters: [LengthLimitingTextInputFormatter(4)],
                  error: _errors.year,
                  mono: true,
                ),
                AppFormField(
                  label: l.vehiclesFormPlate,
                  controller: _plate,
                  placeholder: l.vehiclesFormPlatePlaceholder,
                  textCapitalization: TextCapitalization.characters,
                  mono: true,
                ),
                AppFormField(
                  odometerPad: true,
                  label: l.vehiclesFormOdometer(
                    f.odometerUnitSuffix(_odometerUnit.name),
                  ),
                  controller: _odometer,
                  placeholder: l.vehiclesFormOdometerPlaceholder,
                  keyboardType: TextInputType.number,
                  error: _errors.odometer,
                  hint: _odometerLocked
                      ? l.vehiclesFormLockedOdometer
                      : l.vehiclesFormInitialReadingHint,
                  editable: !_odometerLocked,
                  mono: true,
                ),
                OdometerUnitSelector(
                  value: _odometerUnit,
                  onChanged: (unit) => setState(() => _odometerUnit = unit),
                ),
                VehicleTypePicker(
                  value: _vehicleType,
                  label: (type) => vehicleTypeLabel(l, type),
                  onChanged: (type) => setState(() => _vehicleType = type),
                ),
                VehicleFuelTypeField(
                  value: _fuelType,
                  onChanged: (value) => setState(() {
                    _fuelType = value;
                    _errors.fuelType = null;
                    if (!isDieselFuel(value)) _hasAdblue = false;
                  }),
                  error: _errors.fuelType,
                ),
                if (isDieselFuel(_fuelType)) _adblue(p, l),
                if (_fuelType.startsWith('Hybrid'))
                  PluginHybridToggle(
                    value: _isPluginHybrid,
                    onChanged: (v) => setState(() => _isPluginHybrid = v),
                  ),
                DriverSelectField(
                  label: l.maintenanceDriversAssign,
                  value: _driverIds,
                  onChanged: (ids) => setState(() => _driverIds = ids),
                  placeholder: l.maintenanceDriversAssignPlaceholder,
                ),
                Row(
                  spacing: sp(2),
                  children: [
                    Expanded(
                      child: _button(
                        p,
                        l.commonCancel,
                        solid: false,
                        onTap: _saving ? null : () => context.popOrHome(),
                      ),
                    ),
                    Expanded(
                      child: _button(
                        p,
                        _saving
                            ? l.commonSaving
                            : _editingId != null
                            ? l.vehiclesFormSaveChanges
                            : l.vehiclesFormAddVehicle,
                        solid: true,
                        onTap: _saving ? null : _save,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _adblue(AppPalette p, AppLocalizations l) => Container(
    padding: EdgeInsets.all(sp(4)),
    decoration: BoxDecoration(
      color: p.card,
      border: Border.all(color: p.border),
      borderRadius: BorderRadius.circular(radius2xl),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: sp(2),
      children: [
        Text(
          l.vehiclesFormAdblueQuestion,
          style: tw(TwSize.base, TwWeight.semibold, p.foreground),
        ),
        Text(
          l.vehiclesFormAdblueHint,
          style: tw(TwSize.sm, TwWeight.regular, p.foregroundMuted),
        ),
        Row(
          spacing: sp(3),
          children: [
            for (final (value, text) in [
              (true, l.vehiclesFormAdblueYes),
              (false, l.vehiclesFormAdblueNo),
            ])
              Semantics(
                inMutuallyExclusiveGroup: true,
                checked: _hasAdblue == value,
                child: Pressed(
                  semanticLabel: text,
                  onTap: () => setState(() => _hasAdblue = value),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: sp(5),
                      vertical: sp(3),
                    ),
                    decoration: BoxDecoration(
                      color: _hasAdblue == value ? p.brand : p.background,
                      border: Border.all(
                        color: _hasAdblue == value ? p.brand : p.border,
                      ),
                      borderRadius: BorderRadius.circular(radiusXl),
                    ),
                    child: ExcludeSemantics(
                      child: Text(
                        text,
                        // No size class: RN's default 14px, which is text-base.
                        style: tw(
                          TwSize.base,
                          TwWeight.semibold,
                          _hasAdblue == value ? p.onBrand : p.foreground,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    ),
  );

  Widget _button(
    AppPalette p,
    String text, {
    required bool solid,
    VoidCallback? onTap,
  }) => Pressed(
    opacity: 0.9,
    onTap: onTap,
    child: Container(
      alignment: Alignment.center,
      padding: EdgeInsets.symmetric(vertical: sp(4)),
      decoration: BoxDecoration(
        color: solid ? p.brand : p.card,
        border: solid ? null : Border.all(color: p.border),
        borderRadius: BorderRadius.circular(radius2xl),
      ),
      child: Text(
        text,
        style: tw(
          TwSize.base,
          TwWeight.semibold,
          solid ? p.onBrand : p.foreground,
        ),
      ),
    ),
  );
}
