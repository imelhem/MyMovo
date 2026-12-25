// Port of legacy-rn/src/app/cars.tsx: every vehicle, with edit and delete.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/ionicons.dart';
import '../../app/providers.dart';
import '../../app/router.dart';
import '../../app/theme.dart';
import '../../data/vehicles/vehicles.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/focus_task.dart';
import '../../shared/hooks/vehicle_deletion.dart';
import '../../shared/widgets/empty_screen.dart';
import '../../shared/widgets/tw.dart';
import '../../shared/widgets/vehicle_dropdown.dart';

class CarsScreen extends ConsumerStatefulWidget {
  const CarsScreen({super.key});

  @override
  ConsumerState<CarsScreen> createState() => _CarsState();
}

class _CarsState extends ConsumerState<CarsScreen> with FocusTask<CarsScreen> {
  var _vehicles = <Vehicle>[];
  late final _deletion = VehicleDeletion(
    db: ref.read(databaseProvider),
    documentRoot: () => ref.read(documentRootProvider).value,
    onDeleted: () async {
      final list = await VehicleRepository(ref.read(databaseProvider)).all();
      if (mounted) setState(() => _vehicles = list);
    },
  );

  @override
  String get focusPath => '/cars';

  @override
  Future<void> load(bool Function() isCurrent) async {
    final list = await VehicleRepository(ref.read(databaseProvider)).all();
    if (isCurrent()) setState(() => _vehicles = list);
  }

  @override
  void dispose() {
    _deletion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: p.background,
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(sp(4), sp(4), sp(4), sp(2)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          l.vehiclesCars,
                          style: tw(TwSize.x2l, TwWeight.bold, p.foreground),
                        ),
                      ),
                      _roundButton(
                        p,
                        Ionicons.close,
                        22,
                        p.foreground,
                        l.commonClose,
                        () => context.pop(),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _vehicles.isEmpty
                      ? EmptyScreen(
                          title: l.vehiclesNoCarsTitle,
                          description: l.vehiclesNoCarsDescription,
                        )
                      : ListView(
                          padding: EdgeInsets.fromLTRB(
                            sp(4),
                            sp(4),
                            sp(4),
                            sp(16),
                          ),
                          children: [
                            for (final (i, vehicle) in _vehicles.indexed) ...[
                              if (i > 0) SizedBox(height: sp(3)),
                              _row(p, l, vehicle),
                            ],
                            SizedBox(height: sp(4)),
                            Pressed(
                              opacity: 0.9,
                              onTap: () => context.openLegacy('/vehicle-form'),
                              child: Container(
                                padding: EdgeInsets.symmetric(vertical: sp(4)),
                                decoration: BoxDecoration(
                                  color: p.brand,
                                  borderRadius: BorderRadius.circular(
                                    radius2xl,
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  spacing: sp(2),
                                  children: [
                                    // Legacy hardcodes the icon colour.
                                    const Icon(
                                      Ionicons.add,
                                      size: 20,
                                      color: Color(0xFF12161A),
                                    ),
                                    Text(
                                      l.vehiclesAddCar,
                                      style: tw(
                                        TwSize.base,
                                        TwWeight.semibold,
                                        p.onBrand,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
              ],
            ),
          ),
          VehicleDeletionDialog(deletion: _deletion),
        ],
      ),
    );
  }

  Widget _roundButton(
    AppPalette p,
    IconData icon,
    double size,
    Color color,
    String label,
    VoidCallback onTap,
  ) => Pressed(
    opacity: 0.7,
    semanticLabel: label,
    onTap: onTap,
    child: Container(
      width: sp(10),
      height: sp(10),
      decoration: BoxDecoration(
        color: p.backgroundElevated,
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: size, color: color),
    ),
  );

  Widget _row(AppPalette p, AppLocalizations l, Vehicle vehicle) {
    final f = ref.watch(appFormatProvider);
    final identity = [
      vehicle.make,
      vehicle.model,
      if (vehicle.year != null) '${vehicle.year}',
    ].where((s) => s.isNotEmpty).join(' · ');
    final plate = vehicle.plate;
    return Container(
      padding: EdgeInsets.all(sp(3)),
      decoration: BoxDecoration(
        color: p.card,
        border: Border.all(color: p.border),
        borderRadius: BorderRadius.circular(radius2xl),
      ),
      child: Row(
        spacing: sp(3),
        children: [
          Expanded(
            child: Pressed(
              opacity: 0.8,
              onTap: () => context.openLegacy('/vehicle-form?id=${vehicle.id}'),
              child: Row(
                spacing: sp(3),
                children: [
                  VehiclePhoto(
                    uri: vehicle.photoUri,
                    size: sp(12),
                    radius: radiusXl,
                    fallback: Container(
                      width: sp(12),
                      height: sp(12),
                      decoration: BoxDecoration(
                        color: p.backgroundElevated,
                        borderRadius: BorderRadius.circular(radiusXl),
                      ),
                      child: Icon(
                        Ionicons.carSport,
                        size: 22,
                        color: p.foregroundMuted,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: sp(0.5),
                      children: [
                        Text(
                          vehicle.displayName,
                          style: tw(
                            TwSize.base,
                            TwWeight.semibold,
                            p.foreground,
                          ),
                        ),
                        Text(
                          identity.isNotEmpty
                              ? identity
                              : l.vehiclesVehicleFallback,
                          style: tw(
                            TwSize.sm,
                            TwWeight.regular,
                            p.foregroundMuted,
                          ),
                        ),
                        Text(
                          [
                            f.km(vehicle.odometer, vehicle.odometerUnit.name),
                            if (plate != null && plate.isNotEmpty) plate,
                          ].join(' · '),
                          style: tw(
                            TwSize.xs,
                            TwWeight.regular,
                            p.foregroundMuted,
                            mono: true,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          _roundButton(
            p,
            Ionicons.trashOutline,
            17,
            p.brand,
            l.vehiclesRemoveCarMessage(vehicle.displayName),
            () => _deletion.requestDelete(vehicle),
          ),
        ],
      ),
    );
  }
}
