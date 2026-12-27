// Port of legacy-rn/src/app/onboarding/vehicle.tsx: the first vehicle, or
// skip and add one later from the garage. Unlike the vehicle form, legacy
// saves only the first assigned driver here (no vehicle_drivers rows, no
// safety-check sync), and that is kept.
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/onboarding.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/js_number.dart';
import '../../core/platform/purchases/context.dart';
import '../../core/platform/purchases/provider.dart';
import '../../data/vehicles/vehicles.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/alert.dart';
import '../../shared/labels.dart';
import '../../shared/widgets/driver_select_field.dart';
import '../../shared/widgets/form_fields.dart';
import '../../shared/widgets/onboarding.dart';
import '../../shared/widgets/tw.dart';
import '../../shared/widgets/vehicle_form_parts.dart';
import '../../shared/widgets/vehicle_fuel_type_field.dart';
import '../../app/router.dart';

class OnboardingVehicleScreen extends ConsumerStatefulWidget {
  const OnboardingVehicleScreen({super.key});

  @override
  ConsumerState<OnboardingVehicleScreen> createState() =>
      _OnboardingVehicleScreenState();
}

class _Errors {
  String? fuelType, make, model, year, odometer;
  bool get any => [fuelType, make, model, year, odometer].any((e) => e != null);
}

class _OnboardingVehicleScreenState
    extends ConsumerState<OnboardingVehicleScreen>
    with SingleTickerProviderStateMixin, OnboardingEntrance {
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
  var _isPluginHybrid = false;
  var _driverIds = <int>[];
  String? _photoUri;
  var _errors = _Errors();
  var _saving = false;

  @override
  void dispose() {
    for (final c in [_name, _make, _model, _year, _plate, _odometer]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _enterApp() async {
    final router = GoRouter.of(context);
    await ref.read(onboardingProvider.notifier).markComplete();
    router.go('/');
  }

  Future<void> _pickPhoto(bool fromCamera) async {
    final saved = await pickVehiclePhoto(context, ref, fromCamera: fromCamera);
    if (saved != null && mounted) setState(() => _photoUri = saved);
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
    final num? odometerValue = _odometer.text.trim().isEmpty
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
      final repo = VehicleRepository(ref.read(databaseProvider));
      final purchases = ref.read(purchasesProvider);
      if (purchases.supported) {
        if (!purchases.ready ||
            !canAddVehicle((await repo.all()).length, purchases.hasPro)) {
          if (mounted) context.push('/pro');
          return;
        }
      }
      await repo.create(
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
          driverId: _driverIds.firstOrNull,
          photoUri: _photoUri,
        ),
      );
      if (mounted) await _enterApp();
    } catch (_) {
      if (mounted) await showAlert(context, l.commonDialogNotAvailable);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: p.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(sp(4), sp(4), sp(4), sp(20)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: sp(4),
            children: [
              OnboardingReveal(
                animation: entrance,
                begin: 0,
                end: 1,
                offset: 12,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: sp(2)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          l.commonOnboardingVehicleTitle,
                          style: tw(
                            TwSize.x2l,
                            TwWeight.bold,
                            p.foreground,
                          ).copyWith(fontSize: 28),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.only(top: sp(2)),
                        child: Text(
                          l.commonOnboardingVehicleSubtitle,
                          style: tw(
                            TwSize.base,
                            TwWeight.regular,
                            p.foreground,
                          ).copyWith(fontSize: 17),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: sp(2)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: sp(4),
                  children: [
                    VehiclePhotoField(uri: _photoUri, onPick: _pickPhoto),
                    FieldGroup(
                      rows: [
                        [
                          AppFormField(
                            label: l.vehiclesFormName,
                            controller: _name,
                            placeholder: l.vehiclesFormNamePlaceholder,
                            textCapitalization: TextCapitalization.words,
                          ),
                        ],
                        [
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
                        ],
                        [
                          AppFormField(
                            label: l.vehiclesFormYear,
                            controller: _year,
                            placeholder: l.vehiclesFormYearPlaceholder,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              LengthLimitingTextInputFormatter(4),
                            ],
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
                        ],
                      ],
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
                      }),
                      error: _errors.fuelType,
                    ),
                    if (_fuelType.startsWith('Hybrid'))
                      PluginHybridToggle(
                        value: _isPluginHybrid,
                        onChanged: (v) => setState(() => _isPluginHybrid = v),
                      ),
                    AppFormField(
                      odometerPad: true,
                      // Legacy passes the raw unit key, `hrs` for hours.
                      label: l.commonOnboardingVehicleOdometer(
                        _odometerUnit == OdometerUnit.hours
                            ? 'hrs'
                            : _odometerUnit.name,
                      ),
                      controller: _odometer,
                      placeholder: l.vehiclesFormOdometerPlaceholder,
                      keyboardType: TextInputType.number,
                      error: _errors.odometer,
                      mono: true,
                    ),
                    DriverSelectField(
                      label: l.maintenanceDriversAssign,
                      value: _driverIds,
                      onChanged: (ids) => setState(() => _driverIds = ids),
                      placeholder: l.maintenanceDriversAssignPlaceholder,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: sp(2)),
                child: Row(
                  spacing: sp(2),
                  children: [
                    Expanded(
                      child: OnboardingButton(
                        label: l.commonBack,
                        solid: false,
                        onTap: _saving
                            ? null
                            : () => context.canPop()
                                  ? context.popOrHome()
                                  : context.go('/onboarding/language'),
                      ),
                    ),
                    Expanded(
                      child: OnboardingButton(
                        label: _saving
                            ? l.commonSaving
                            : l.commonOnboardingVehicleCreate,
                        onTap: _saving ? null : _save,
                      ),
                    ),
                  ],
                ),
              ),
              // Escape hatch: the vehicle can be added later from the garage.
              OnboardingSkipButton(
                label: l.commonOnboardingVehicleSkip,
                hint: l.commonOnboardingVehicleSkipHint,
                onTap: _enterApp,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
