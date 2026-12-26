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
import '../../data/legacy/legacy_files.dart';
import '../../data/patch.dart';
import '../../data/vehicles/vehicles.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/alert.dart';
import '../../shared/focus_task.dart';
import '../../shared/hooks/vehicle_deletion.dart';
import '../../shared/widgets/tw.dart';
import '../../shared/widgets/vehicle_dropdown.dart'
    show DashedBorderPainter, documentRootProvider;
import '../../shared/widgets/vehicle_identity_board.dart';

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
          SafeArea(
            child: ListView(
              padding: EdgeInsets.fromLTRB(sp(4), sp(4), sp(4), sp(32)),
              children: [
                for (final child in _content(p, l, f, vehicle))
                  Padding(
                    padding: EdgeInsets.only(bottom: sp(4)),
                    child: child,
                  ),
              ],
            ),
          ),
          VehicleDeletionDialog(deletion: _deletion),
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
        constraints: BoxConstraints(minHeight: sp(12)),
        alignment: Alignment.center,
        padding: EdgeInsets.symmetric(horizontal: sp(3), vertical: sp(3.5)),
        decoration: BoxDecoration(
          border: Border.all(color: color),
          borderRadius: BorderRadius.circular(radius2xl),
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
    return [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: FractionallySizedBox(
              widthFactor: 0.7,
              alignment: AlignmentDirectional.centerStart,
              child: Semantics(
                header: true,
                child: Text(
                  vehicle.displayName,
                  style: tw(TwSize.x2l, TwWeight.bold, p.foreground),
                ),
              ),
            ),
          ),
          Pressed(
            opacity: 0.7,
            semanticLabel: l.commonClose,
            onTap: _close,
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
      _photo(p, l, vehicle),
      VehicleIdentityBoard(vehicle: vehicle),
      Column(
        spacing: sp(2),
        children: [
          _InfoRow(label: l.vehiclesDetailMake, value: vehicle.make),
          _InfoRow(label: l.vehiclesDetailModel, value: vehicle.model),
          _InfoRow(
            label: l.vehiclesDetailYear,
            value: vehicle.year?.toString(),
            mono: true,
          ),
          if (vehicle.hasAdblue && isDieselFuel(vehicle.fuelType))
            _InfoRow(
              label: l.vehiclesDetailAdblueSystem,
              value: l.vehiclesFormAdblueYes,
            ),
          _InfoRow(label: l.maintenanceDriversAssign, value: driverValue),
          _InfoRow(
            label: l.vehiclesDetailAdded,
            value: addedStamp(f, vehicle.createdAt),
            mono: true,
          ),
        ],
      ),
      Container(
        padding: EdgeInsets.symmetric(horizontal: sp(4), vertical: sp(3)),
        decoration: BoxDecoration(
          color: p.card,
          border: Border.all(color: p.border),
          borderRadius: BorderRadius.circular(radius2xl),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                l.vehiclesDetailActive,
                style: tw(TwSize.base, TwWeight.regular, p.foreground),
              ),
            ),
            Switch(
              value: _isActive,
              onChanged: (_) => _toggleActive(),
              activeTrackColor: p.brand,
              inactiveTrackColor: p.border,
              thumbColor: WidgetStatePropertyAll(p.foreground),
              trackOutlineColor: const WidgetStatePropertyAll(
                Color(0x00000000),
              ),
            ),
          ],
        ),
      ),
      if (vehicle.odometerUnit == OdometerUnit.hours)
        Padding(
          padding: EdgeInsets.only(top: sp(3)),
          child: Pressed(
            opacity: 0.9,
            onTap: () =>
                context.openLegacy('/reading-form?vehicleId=${vehicle.id}'),
            child: Container(
              padding: EdgeInsets.symmetric(vertical: sp(3.5)),
              decoration: BoxDecoration(
                border: Border.all(color: p.brand),
                borderRadius: BorderRadius.circular(radius2xl),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: sp(2),
                children: [
                  Icon(Ionicons.time, size: 18, color: p.brand),
                  Text(
                    l.commonMeterLogHours,
                    style: tw(TwSize.base, TwWeight.semibold, p.brand),
                  ),
                ],
              ),
            ),
          ),
        ),
      Row(
        spacing: sp(3),
        children: [
          Expanded(
            child: outlined(
              l.vehiclesDetailEdit,
              p.brand,
              () => context.openLegacy('/vehicle-form?id=${vehicle.id}'),
            ),
          ),
          Expanded(
            child: outlined(
              l.vehiclesDetailDelete,
              p.danger,
              () => _deletion.requestDelete(vehicle),
            ),
          ),
        ],
      ),
    ];
  }

  Widget _photo(AppPalette p, AppLocalizations l, Vehicle vehicle) {
    final root = ref.watch(documentRootProvider).value;
    final file = vehicle.photoUri == null || root == null
        ? null
        : LegacyFiles.resolve(vehicle.photoUri!, root);
    Widget empty() => Pressed(
      opacity: 0.8,
      semanticLabel: l.vehiclesFormAddPhoto,
      onTap: _pickPhoto,
      child: CustomPaint(
        foregroundPainter: DashedBorderPainter(p.border),
        child: Container(
          height: sp(52),
          decoration: BoxDecoration(
            color: p.backgroundElevated,
            borderRadius: BorderRadius.circular(radius2xl),
          ),
          child: ExcludeSemantics(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: sp(2),
              children: [
                Icon(
                  Ionicons.cameraOutline,
                  size: 56,
                  color: p.foregroundMuted,
                ),
                Text(
                  l.vehiclesFormAddPhoto,
                  style: tw(TwSize.xs, TwWeight.regular, p.foreground),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (file == null) return empty();
    return Column(
      spacing: sp(2),
      children: [
        Container(
          height: 208,
          width: double.infinity,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: p.backgroundElevated,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Image.file(
            file,
            key: ValueKey('${vehicle.id}:${vehicle.photoUri}'),
            fit: BoxFit.contain,
            semanticLabel: vehicle.displayName,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          ),
        ),
        Pressed(
          semanticLabel: l.vehiclesFormChangePhoto,
          onTap: _pickPhoto,
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: sp(2)),
            child: ExcludeSemantics(
              child: Column(
                spacing: sp(1),
                children: [
                  Icon(Ionicons.camera, size: 18, color: p.foregroundMuted),
                  Text(
                    l.vehiclesFormChangePhoto,
                    style: tw(TwSize.xs, TwWeight.regular, p.foreground),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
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
      padding: EdgeInsets.symmetric(horizontal: sp(4), vertical: sp(3)),
      decoration: BoxDecoration(
        color: p.card,
        border: Border.all(color: p.border),
        borderRadius: BorderRadius.circular(radius2xl),
      ),
      child: Row(
        spacing: sp(3),
        children: [
          Text(
            label,
            style: tw(TwSize.sm, TwWeight.regular, p.foregroundMuted),
          ),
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
