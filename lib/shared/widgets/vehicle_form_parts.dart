// Pieces shared by the vehicle form (legacy vehicle-form.tsx) and the
// onboarding vehicle step (onboarding/vehicle.tsx), which legacy wrote out
// twice with the same markup.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/ionicons.dart';
import '../../app/theme.dart';
import '../../core/utils/device_media.dart';
import '../../core/utils/photo.dart';
import '../../data/vehicles/vehicles.dart';
import '../../l10n/gen/app_localizations.dart';
import '../alert.dart';
import '../log_form/form_chrome.dart';
import 'tw.dart';
import 'vehicle_dropdown.dart';

/// Legacy `pickVehiclePhoto`: picks or takes a photo and saves it into the
/// photo folder. Null when cancelled or failed (the user was told why).
Future<String?> pickVehiclePhoto(
  BuildContext context,
  WidgetRef ref, {
  required bool fromCamera,
}) async {
  final l = AppLocalizations.of(context);
  final media = ref.read(deviceMediaProvider);
  final List<String> picked;
  try {
    picked = fromCamera
        ? [?await media.takePhoto()]
        : (await media.pickImages()).take(1).toList();
  } on MediaAccessDenied {
    if (context.mounted) {
      await showAlert(
        context,
        l.commonPermissionsRequired,
        fromCamera
            ? l.vehiclesFormPhotoCameraAccess
            : l.vehiclesFormPhotoLibraryAccess,
      );
    }
    return null;
  } catch (_) {
    if (context.mounted) {
      await showAlert(
        context,
        l.commonPermissionsCouldNotAddPhoto,
        l.vehiclesFormCouldNotSavePhoto,
      );
    }
    return null;
  }
  if (picked.isEmpty || !context.mounted) return null;
  try {
    final root = await ref.read(documentRootProvider.future);
    return await saveVehiclePhoto(picked.first, root);
  } catch (_) {
    if (context.mounted) {
      await showAlert(
        context,
        l.commonPermissionsCouldNotAddPhoto,
        l.vehiclesFormCouldNotSavePhoto,
      );
    }
    return null;
  }
}

/// The dashed photo square with Library / Camera (and Remove) chips.
class VehiclePhotoField extends StatelessWidget {
  const VehiclePhotoField({
    super.key,
    required this.uri,
    required this.onPick,
    this.onRemove,
  });

  final String? uri;

  /// Called with `true` for the camera.
  final ValueChanged<bool> onPick;

  /// Shows a Remove chip while there is a photo (the vehicle form only).
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    Widget chip(String text, VoidCallback onTap, {Color? color}) => Pressed(
      opacity: 0.7,
      semanticLabel: text,
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: sp(3), vertical: sp(1.5)),
        decoration: BoxDecoration(
          border: Border.all(color: p.border),
          borderRadius: BorderRadius.circular(9999),
        ),
        child: ExcludeSemantics(
          child: Text(
            text,
            style: tw(TwSize.sm, TwWeight.regular, color ?? p.foreground),
          ),
        ),
      ),
    );
    final size = sp(28);
    final photoUri = uri;
    return Column(
      children: [
        Pressed(
          opacity: 0.8,
          semanticLabel: photoUri != null
              ? l.vehiclesFormChangePhoto
              : l.vehiclesFormAddPhoto,
          onTap: () => onPick(false),
          child: CustomPaint(
            foregroundPainter: DashedBorderPainter(p.border),
            child: Container(
              width: size,
              height: size,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: p.backgroundElevated,
                borderRadius: BorderRadius.circular(radius2xl),
              ),
              child: VehiclePhoto(
                uri: photoUri,
                size: size,
                radius: radius2xl,
                fallback: ExcludeSemantics(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: sp(1),
                    children: [
                      Icon(Ionicons.camera, size: 28, color: p.foregroundMuted),
                      Text(
                        l.vehiclesFormAddPhoto,
                        style: tw(
                          TwSize.xs,
                          TwWeight.regular,
                          p.foregroundMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.only(top: sp(2)),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: sp(2),
            children: [
              chip(l.vehiclesFormLibrary, () => onPick(false)),
              chip(l.vehiclesFormCamera, () => onPick(true)),
              if (photoUri != null && onRemove != null)
                chip(l.vehiclesFormRemovePhoto, onRemove!, color: p.danger),
            ],
          ),
        ),
      ],
    );
  }
}

/// The km / mi / hrs segmented control, under its label.
class OdometerUnitSelector extends StatelessWidget {
  const OdometerUnitSelector({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final OdometerUnit value;
  final ValueChanged<OdometerUnit> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    Widget option(OdometerUnit unit, String text) {
      final active = unit == value;
      return Semantics(
        inMutuallyExclusiveGroup: true,
        checked: active,
        child: Pressed(
          opacity: 1,
          semanticLabel: text,
          onTap: () => onChanged(unit),
          child: Container(
            alignment: Alignment.center,
            padding: EdgeInsets.symmetric(vertical: sp(2)),
            decoration: BoxDecoration(
              color: active ? p.brand : null,
              borderRadius: BorderRadius.circular(9999),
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

    return LabeledGroup(
      label: l.vehiclesFormOdometerUnit,
      child: Container(
        padding: EdgeInsets.all(sp(1)),
        decoration: BoxDecoration(
          color: p.backgroundElevated,
          borderRadius: BorderRadius.circular(9999),
        ),
        child: Row(
          children: [
            for (final (unit, text) in [
              (OdometerUnit.km, l.vehiclesFormUnitKm),
              (OdometerUnit.mi, l.vehiclesFormUnitMi),
              (OdometerUnit.hours, l.vehiclesFormUnitHrs),
            ])
              Expanded(child: option(unit, text)),
          ],
        ),
      ),
    );
  }
}

/// The plug-in hybrid checkbox card.
class PluginHybridToggle extends StatelessWidget {
  const PluginHybridToggle({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    return Semantics(
      checked: value,
      child: Pressed(
        opacity: 0.8,
        semanticLabel: l.vehiclesFormPluginHybrid,
        onTap: () => onChanged(!value),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: sp(4), vertical: sp(3)),
          decoration: BoxDecoration(
            color: p.card,
            border: Border.all(color: p.border),
            borderRadius: BorderRadius.circular(radius2xl),
          ),
          child: ExcludeSemantics(
            child: Row(
              spacing: sp(3),
              children: [
                Container(
                  width: sp(6),
                  height: sp(6),
                  decoration: BoxDecoration(
                    color: value ? p.brand : p.backgroundElevated,
                    border: Border.all(
                      color: value ? p.brand : p.border,
                      width: 2,
                    ),
                    borderRadius: BorderRadius.circular(radiusMd),
                  ),
                  child: value
                      // Legacy hardcodes the checkmark colour.
                      ? const Icon(
                          Ionicons.checkmark,
                          size: 16,
                          color: Color(0xFF12161A),
                        )
                      : null,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l.vehiclesFormPluginHybrid,
                        style: tw(TwSize.base, TwWeight.regular, p.foreground),
                      ),
                      Text(
                        l.vehiclesFormPluginHybridHint,
                        style: tw(
                          TwSize.sm,
                          TwWeight.regular,
                          p.foregroundMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The vehicle type pills, under their label.
class VehicleTypePicker extends StatelessWidget {
  const VehicleTypePicker({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
  });

  final String value;
  final ValueChanged<String> onChanged;
  final String Function(String type) label;

  @override
  Widget build(BuildContext context) => LabeledGroup(
    label: AppLocalizations.of(context).vehiclesFormVehicleType,
    child: PillWrap(
      children: [
        for (final type in vehicleTypes)
          ChoicePill(
            label: label(type),
            active: type == value,
            onTap: () => onChanged(type),
          ),
      ],
    ),
  );
}
