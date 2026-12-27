// Port of legacy-rn/src/app/vehicle/[id].tsx: one vehicle's details.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/ionicons.dart';
import '../../app/providers.dart';
import '../../app/router.dart';
import '../../app/theme.dart';
import '../../core/js_number.dart';
import '../../core/utils/device_media.dart';
import '../../core/utils/photo.dart';
import '../../data/drivers/drivers.dart';
import '../../data/fleet/fleet.dart' show fleetUnitLabel;
import '../../data/legacy/legacy_files.dart';
import '../../data/patch.dart';
import '../../data/vehicles/vehicles.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/alert.dart';
import '../../shared/focus_task.dart';
import '../../shared/hooks/vehicle_deletion.dart';
import '../../shared/labels.dart';
import '../../shared/widgets/tw.dart';
import '../../shared/widgets/vehicle_dropdown.dart' show documentRootProvider;
import '../../shared/widgets/brand_art.dart';
import '../../shared/widgets/form_fields.dart' show OdometerDrums;

/// Legacy `addedStamp`: SQLite `datetime('now')` as a display date and
/// HH:MM time.
String? addedStamp(AppFormat f, String? createdAt) {
  final clean = (createdAt ?? '').trim();
  if (clean.isEmpty) return null;
  final parts = clean.split(RegExp('[T ]'));
  final date = parts[0];
  if (date.isEmpty) return null;
  final time = parts.length > 1 ? parts[1] : '';
  final clock = time.length > 5 ? time.substring(0, 5) : time;
  return clock.isEmpty ? f.date(date) : '${f.date(date)} · $clock';
}

class VehicleDetailsScreen extends ConsumerStatefulWidget {
  const VehicleDetailsScreen({super.key, this.idParam, this.source});

  final String? idParam;
  final String? source;

  @override
  ConsumerState<VehicleDetailsScreen> createState() => _VehicleDetailsState();
}

class _VehicleDetailsState extends ConsumerState<VehicleDetailsScreen>
    with FocusTask<VehicleDetailsScreen> {
  Vehicle? _vehicle;
  String? _driverName;
  var _driverNames = <String>[];
  var _isActive = true;
  late final _deletion = VehicleDeletion(
    db: ref.read(databaseProvider),
    documentRoot: () => ref.read(documentRootProvider).value,
    onDeleted: () async {
      if (mounted) context.popOrHome();
    },
  );

  int get _id => jsNumber(widget.idParam ?? '').toInt();

  @override
  String get focusPath => '/vehicle/${widget.idParam}';

  @override
  void dispose() {
    _deletion.dispose();
    super.dispose();
  }

  @override
  Future<void> load(bool Function() isCurrent) async {
    final db = ref.read(databaseProvider);
    final repo = VehicleRepository(db);
    final found = jsNumber(widget.idParam ?? '').isFinite
        ? await repo.byId(_id)
        : null;
    if (!isCurrent()) return;
    setState(() => _vehicle = found);
    final names = await repo.driverNames(_id);
    if (!isCurrent()) return;
    setState(() {
      _driverNames = names;
      if (found != null) _isActive = found.isActive;
    });
    final driverId = found?.driverId;
    final name = driverId != null
        ? (await DriverRepository(db).byId(driverId))?.name
        : null;
    if (isCurrent()) setState(() => _driverName = name);
  }

  void _close() {
    if (widget.source == 'widget' || !context.canPop()) {
      context.go('/');
    } else {
      context.popOrHome();
    }
  }

  Future<void> _pickPhoto() async {
    final vehicle = _vehicle;
    if (vehicle == null) return;
    final l = AppLocalizations.of(context);
    Future<void> failed() => showAlert(
      context,
      l.commonPermissionsCouldNotAddPhoto,
      l.vehiclesFormCouldNotSavePhoto,
    );
    final List<String> picked;
    try {
      picked = (await ref.read(deviceMediaProvider).pickImages())
          .take(1)
          .toList();
    } on MediaAccessDenied {
      if (mounted) {
        await showAlert(
          context,
          l.commonPermissionsRequired,
          l.vehiclesFormPhotoLibraryAccess,
        );
      }
      return;
    } catch (_) {
      if (mounted) await failed();
      return;
    }
    if (picked.isEmpty || !mounted) return;
    try {
      final root = await ref.read(documentRootProvider.future);
      final saved = await saveVehiclePhoto(picked.first, root);
      // Legacy removed the old photo before copying the new one; removing it
      // after keeps the old photo if the copy fails.
      removePhoto(vehicle.photoUri, root);
      final updated = await VehicleRepository(ref.read(databaseProvider))
          .update(
            _id,
            VehiclePatch(
              photoUri: Patch(saved),
              make: vehicle.make,
              model: vehicle.model,
            ),
          );
      if (mounted) setState(() => _vehicle = updated ?? _vehicle);
    } catch (_) {
      if (mounted) await failed();
    }
  }

  Future<void> _toggleActive() async {
    final vehicle = _vehicle;
    if (vehicle == null) return;
    final next = !vehicle.isActive;
    final updated = await VehicleRepository(ref.read(databaseProvider)).update(
      _id,
      VehiclePatch(
        make: vehicle.make,
        model: vehicle.model,
        isActive: Patch(next),
      ),
    );
    if (mounted) {
      setState(() {
        _vehicle = updated ?? _vehicle;
        _isActive = next;
      });
    }
  }

  bool _pastHero = false;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final vehicle = _vehicle;
    if (vehicle == null) {
      return Scaffold(
        backgroundColor: p.background,
        body: Center(
          child: Text(
            l.commonLoading,
            style: tw(TwSize.base, TwWeight.regular, p.foregroundMuted),
          ),
        ),
      );
    }
    final f = ref.watch(appFormatProvider);
    return Scaffold(
      backgroundColor: p.background,
      body: Stack(
        children: [
          NotificationListener<ScrollNotification>(
            onNotification: (n) {
              final past = n.metrics.pixels > 200;
              if (n.depth == 0 && past != _pastHero) {
                setState(() => _pastHero = past);
              }
              return false;
            },
            child: ListView(
              padding: EdgeInsets.only(bottom: sp(32)),
              children: [
                _hero(p, l, vehicle),
                Padding(
                  padding: EdgeInsets.fromLTRB(sp(4), sp(4), sp(4), 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: sp(4),
                    children: _content(p, l, f, vehicle),
                  ),
                ),
              ],
            ),
          ),
          // Keeps the status bar readable once the hero scrolls away.
          if (_pastHero)
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: MediaQuery.paddingOf(context).top,
              child: ColoredBox(color: p.background),
            ),
          VehicleDeletionDialog(deletion: _deletion),
        ],
      ),
    );
  }

  /// App UI design: a full-width band with the vehicle's photo, or the brand
  /// car on hills, and round back and camera buttons.
  Widget _hero(AppPalette p, AppLocalizations l, Vehicle vehicle) {
    final root = ref.watch(documentRootProvider).value;
    final file = vehicle.photoUri == null || root == null
        ? null
        : LegacyFiles.resolve(vehicle.photoUri!, root);
    final top = MediaQuery.paddingOf(context).top;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    Widget roundButton(IconData icon, String label, VoidCallback onTap) =>
        Pressed(
          opacity: 0.7,
          semanticLabel: label,
          onTap: onTap,
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFFFFFFFF),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, size: 22, color: const Color(0xFF102524)),
          ),
        );
    return SizedBox(
      height: top + 230,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: p.brand),
          if (file != null)
            Image.file(
              file,
              key: ValueKey('${vehicle.id}:${vehicle.photoUri}'),
              // Legacy shows the whole photo, uncropped.
              fit: BoxFit.contain,
              semanticLabel: vehicle.displayName,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            )
          else ...[
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 120,
              child: CustomPaint(painter: StoreHillsPainter()),
            ),
            Positioned(
              left: 40,
              right: 40,
              bottom: 22,
              child: AspectRatio(
                aspectRatio:
                    StoreScene.carBounds.width / StoreScene.carBounds.height,
                child: Transform.flip(
                  flipX: rtl,
                  child: CustomPaint(painter: StoreCarPainter()),
                ),
              ),
            ),
          ],
          PositionedDirectional(
            start: sp(4),
            top: top + sp(4),
            child: roundButton(
              rtl ? Ionicons.chevronForward : Ionicons.chevronBack,
              l.commonClose,
              _close,
            ),
          ),
          PositionedDirectional(
            end: sp(4),
            top: top + sp(4),
            child: roundButton(
              Ionicons.cameraOutline,
              file == null ? l.vehiclesFormAddPhoto : l.vehiclesFormChangePhoto,
              _pickPhoto,
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _content(
    AppPalette p,
    AppLocalizations l,
    AppFormat f,
    Vehicle vehicle,
  ) {
    Widget outlined(String label, Color color, VoidCallback onTap) => Pressed(
      opacity: 0.9,
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        alignment: Alignment.center,
        padding: EdgeInsets.symmetric(horizontal: sp(3), vertical: sp(3)),
        decoration: BoxDecoration(
          border: Border.all(color: color, width: 1.5),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: tw(TwSize.base, TwWeight.semibold, color),
        ),
      ),
    );
    final driverValue = _driverNames.isNotEmpty
        ? _driverNames.join(' · ')
        : _driverName;
    final hours = vehicle.odometerUnit == OdometerUnit.hours;
    final hybrid = vehicle.fuelType?.startsWith('Hybrid') ?? false;
    final plate = (vehicle.plate ?? '').trim();
    final subtitle = [
      vehicle.make,
      vehicle.model,
      if (vehicle.year != null) '${vehicle.year}',
    ].where((s) => s.trim().isNotEmpty).join(' ');
    final digits = vehicle.odometer
        .floor()
        .toString()
        .padLeft(6, '0')
        .characters
        .toList();
    Widget hairline() => Container(height: 1, color: p.background);
    return [
      Row(
        spacing: sp(3),
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    vehicle.displayName,
                    style: tw(
                      TwSize.x2l,
                      TwWeight.bold,
                      p.foreground,
                    ).copyWith(fontSize: 28),
                  ),
                ),
                if (subtitle.isNotEmpty && subtitle != vehicle.displayName)
                  Text(
                    subtitle,
                    style: tw(TwSize.base, TwWeight.regular, p.foreground),
                  ),
              ],
            ),
          ),
          if (plate.isNotEmpty)
            _Plate(label: l.vehiclesDetailPlate, plate: plate),
        ],
      ),
      // Odometer on drums.
      Container(
        padding: EdgeInsets.all(sp(5)),
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: sp(3),
          children: [
            Text(
              hours ? l.commonMeterHourMeter : l.vehiclesDetailOdometer,
              style: tw(TwSize.base, TwWeight.medium, p.foreground),
            ),
            Semantics(
              container: true,
              label: f.km(vehicle.odometer, vehicle.odometerUnit.name),
              child: ExcludeSemantics(
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      spacing: sp(2),
                      children: [
                        Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: p.hero,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: OdometerDrums(digits: digits, large: true),
                        ),
                        Text(
                          fleetUnitLabel(vehicle.odometerUnit),
                          style: tw(TwSize.lg, TwWeight.bold, p.foreground),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      // Details in one card.
      Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (n, row) in [
              _InfoRow(
                label: l.vehiclesDetailFuelType,
                value: vehicle.fuelType == null
                    ? null
                    : [
                        fuelTypeLabel(l, vehicle.fuelType),
                        if (hybrid && vehicle.isPluginHybrid) 'PHEV',
                      ].join(' · '),
              ),
              if (vehicle.hasAdblue && isDieselFuel(vehicle.fuelType))
                _InfoRow(
                  label: l.vehiclesDetailAdblueSystem,
                  value: l.vehiclesFormAdblueYes,
                ),
              _InfoRow(label: l.vehiclesDetailMake, value: vehicle.make),
              _InfoRow(label: l.vehiclesDetailModel, value: vehicle.model),
              _InfoRow(
                label: l.vehiclesDetailYear,
                value: vehicle.year?.toString(),
                mono: true,
              ),
              _InfoRow(label: l.maintenanceDriversAssign, value: driverValue),
              _InfoRow(
                label: l.vehiclesDetailAdded,
                value: addedStamp(f, vehicle.createdAt),
                mono: true,
              ),
            ].indexed) ...[if (n > 0) hairline(), row],
            hairline(),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: sp(5), vertical: sp(3)),
              child: Row(
                spacing: sp(3),
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.vehiclesDetailActive,
                          style: tw(TwSize.base, TwWeight.bold, p.foreground),
                        ),
                        Text(
                          l.vehiclesDetailActiveHint,
                          style: tw(TwSize.sm, TwWeight.regular, p.foreground),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: _isActive,
                    onChanged: (_) => _toggleActive(),
                    activeTrackColor: p.brand,
                    inactiveTrackColor: p.border,
                    thumbColor: const WidgetStatePropertyAll(Color(0xFFFFFFFF)),
                    trackOutlineColor: const WidgetStatePropertyAll(
                      Color(0x00000000),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      Row(
        spacing: sp(3),
        children: [
          if (hours)
            Expanded(
              child: outlined(
                l.commonMeterLogHours,
                p.brand,
                () =>
                    context.openLegacy('/reading-form?vehicleId=${vehicle.id}'),
              ),
            ),
          Expanded(
            child: outlined(
              l.vehiclesDetailEdit,
              p.brand,
              () => context.openLegacy('/vehicle-form?id=${vehicle.id}'),
            ),
          ),
        ],
      ),
      outlined(
        l.vehiclesDetailDeleteVehicle,
        p.danger,
        () => _deletion.requestDelete(vehicle),
      ),
    ];
  }
}

/// A small licence plate (App UI design); a physical graphic, so it does not
/// mirror.
class _Plate extends StatelessWidget {
  const _Plate({required this.label, required this.plate});

  final String label;
  final String plate;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      label: '$label: $plate',
      child: ExcludeSemantics(
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 190, minHeight: 50),
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: const Color(0xFFFCFCF5),
              border: Border.all(color: const Color(0xFF26343A), width: 2.5),
              borderRadius: BorderRadius.circular(10),
            ),
            child: IntrinsicHeight(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(width: 14, color: p.brand),
                  Flexible(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            plate,
                            maxLines: 1,
                            style: tw(
                              TwSize.base,
                              TwWeight.bold,
                              const Color(0xFF18252B),
                              mono: true,
                            ).copyWith(fontSize: 20, letterSpacing: 1.5),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value, this.mono = false});

  final String label;
  final String? value;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: EdgeInsets.symmetric(horizontal: sp(5), vertical: sp(3)),
      child: Row(
        spacing: sp(3),
        children: [
          Text(label, style: tw(TwSize.base, TwWeight.regular, p.foreground)),
          Expanded(
            child: Text(
              (value ?? '').isEmpty ? '—' : value!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
              style: tw(TwSize.base, TwWeight.medium, p.foreground, mono: mono),
            ),
          ),
        ],
      ),
    );
  }
}
