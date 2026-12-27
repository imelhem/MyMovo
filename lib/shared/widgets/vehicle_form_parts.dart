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
import '../../data/legacy/legacy_files.dart';
import 'brand_art.dart';
import 'card_segments.dart';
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

/// App UI design: a brand band showing the photo (whole, uncropped) or the
/// brand car on hills, with a Photo button that offers Library, Camera and
/// (with a photo) Remove.
class VehiclePhotoField extends ConsumerWidget {
  const VehiclePhotoField({
    super.key,
    required this.uri,
    required this.onPick,
    this.onRemove,
  });

  final String? uri;

  /// Called with `true` for the camera.
  final ValueChanged<bool> onPick;

  /// Offers Remove while there is a photo (the vehicle form only).
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final root = ref.watch(documentRootProvider).value;
    final photoUri = uri;
    final file = photoUri == null || root == null
        ? null
        : LegacyFiles.resolve(photoUri, root);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final label = photoUri != null
        ? l.vehiclesFormChangePhoto
        : l.vehiclesFormAddPhoto;
    Future<void> menu() async {
      final choice = await showAlertButtons<String>(context, label, null, [
        AlertButton(l.vehiclesFormLibrary, 'library'),
        AlertButton(l.vehiclesFormCamera, 'camera'),
        if (photoUri != null && onRemove != null)
          AlertButton(
            l.vehiclesFormRemovePhoto,
            'remove',
            style: AlertButtonStyle.destructive,
          ),
        AlertButton(l.commonCancel, '', style: AlertButtonStyle.cancel),
      ]);
      switch (choice) {
        case 'library':
          onPick(false);
        case 'camera':
          onPick(true);
        case 'remove':
          onRemove?.call();
      }
    }

    return Container(
      height: 168,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: p.brand,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (file != null)
            Image.file(
              file,
              key: ValueKey(photoUri),
              fit: BoxFit.contain,
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            )
          else ...[
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 86,
              child: CustomPaint(painter: StoreHillsPainter()),
            ),
            Positioned(
              left: 20,
              bottom: 14,
              width: 200,
              child: AspectRatio(
                aspectRatio:
                    StoreScene.carBounds.width / StoreScene.carBounds.height,
                child: Transform.flip(
                  flipX: !rtl,
                  child: CustomPaint(painter: StoreCarPainter()),
                ),
              ),
            ),
          ],
          PositionedDirectional(
            end: 14,
            bottom: 14,
            child: Pressed(
              opacity: 0.8,
              semanticLabel: label,
              onTap: menu,
              child: Container(
                height: 44,
                padding: EdgeInsets.symmetric(horizontal: sp(4)),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFFFF),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: ExcludeSemantics(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: sp(2),
                    children: [
                      Icon(Ionicons.cameraOutline, size: 18, color: p.brand),
                      Text(
                        label,
                        style: tw(TwSize.base, TwWeight.semibold, p.brand),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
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
    final l = AppLocalizations.of(context);
    return LabeledGroup(
      label: l.vehiclesFormOdometerUnit,
      child: CardSegments<OdometerUnit>(
        options: [
          (OdometerUnit.km, l.vehiclesFormUnitKm),
          (OdometerUnit.mi, l.vehiclesFormUnitMi),
          (OdometerUnit.hours, l.vehiclesFormUnitHrs),
        ],
        selected: value,
        onSelect: onChanged,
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
            borderRadius: BorderRadius.circular(20),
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
