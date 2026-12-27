// Port of legacy-rn/src/app/cars.tsx: every vehicle, with edit and delete.
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
import '../../shared/widgets/brand_art.dart';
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
                    spacing: sp(3),
                    children: [
                      Pressed(
                        opacity: 0.7,
                        semanticLabel: l.commonClose,
                        onTap: () => context.popOrHome(),
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: p.card,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            Directionality.of(context) == TextDirection.rtl
                                ? Ionicons.chevronForward
                                : Ionicons.chevronBack,
                            size: 22,
                            color: p.foreground,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            l.vehiclesCars,
                            style: tw(
                              TwSize.x2l,
                              TwWeight.bold,
                              p.foreground,
                            ).copyWith(fontSize: 28),
                          ),
                        ),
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
                            sp(2),
                            sp(4),
                            sp(16),
                          ),
                          children: [
                            Text(
                              l.vehiclesCarsTapToEdit,
                              style: tw(
                                TwSize.base,
                                TwWeight.regular,
                                p.foreground,
                              ),
                            ),
                            SizedBox(height: sp(3)),
                            // App UI design: one card, hairline rows.
                            Container(
                              clipBehavior: Clip.antiAlias,
                              decoration: BoxDecoration(
                                color: p.card,
                                borderRadius: BorderRadius.circular(24),
                              ),
                              child: Column(
                                children: [
                                  for (final (i, vehicle)
                                      in _vehicles.indexed) ...[
                                    if (i > 0)
                                      Container(height: 1, color: p.background),
                                    _row(p, l, vehicle, i),
                                  ],
                                ],
                              ),
                            ),
                            SizedBox(height: sp(4)),
                            Pressed(
                              opacity: 0.9,
                              onTap: () => context.openLegacy('/vehicle-form'),
                              child: Container(
                                padding: EdgeInsets.symmetric(vertical: sp(4)),
                                decoration: BoxDecoration(
                                  color: p.brand,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  spacing: sp(2),
                                  children: [
                                    Icon(
                                      Ionicons.add,
                                      size: 22,
                                      color: p.onBrand,
                                    ),
                                    Text(
                                      l.vehiclesAddCar,
                                      style: tw(
                                        TwSize.lg,
                                        TwWeight.semibold,
                                        p.onBrand,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            SizedBox(height: sp(4)),
                            Container(
                              padding: EdgeInsets.all(sp(4)),
                              decoration: BoxDecoration(
                                color: p.backgroundElevated,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                spacing: sp(3),
                                children: [
                                  Icon(
                                    Ionicons.trashOutline,
                                    size: 18,
                                    color: p.foreground,
                                  ),
                                  Expanded(
                                    child: Text(
                                      l.vehiclesCarsDeleteNote,
                                      style: tw(
                                        TwSize.sm,
                                        TwWeight.regular,
                                        p.foreground,
                                      ),
                                    ),
                                  ),
                                ],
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

  Widget _row(AppPalette p, AppLocalizations l, Vehicle vehicle, int index) {
    final f = ref.watch(appFormatProvider);
    final identity = [
      vehicle.make,
      vehicle.model,
      if (vehicle.year != null) '${vehicle.year}',
    ].where((s) => s.isNotEmpty).join(' · ');
    final plate = vehicle.plate;
    final band = [p.brand, p.amberFill, p.hero][index % 3];
    final rtl = Directionality.of(context) == TextDirection.rtl;
    const tileW = 96.0, tileH = 66.0;
    return Padding(
      padding: EdgeInsets.all(sp(3)),
      child: Row(
        spacing: sp(3),
        children: [
          Expanded(
            child: Pressed(
              opacity: 0.8,
              onTap: () => context.openLegacy('/vehicle-form?id=${vehicle.id}'),
              child: Row(
                spacing: sp(4),
                children: [
                  Container(
                    width: tileW,
                    height: tileH,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: band,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: VehiclePhoto(
                      uri: vehicle.photoUri,
                      size: tileW,
                      radius: 14,
                      // The brand car on the row's colour.
                      fallback: Padding(
                        padding: const EdgeInsets.fromLTRB(8, 10, 8, 6),
                        child: Transform.flip(
                          flipX: !rtl,
                          child: CustomPaint(painter: StoreCarPainter()),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [
                        Text(
                          vehicle.displayName,
                          style: tw(
                            TwSize.base,
                            TwWeight.bold,
                            p.foreground,
                          ).copyWith(fontSize: 17),
                        ),
                        Text(
                          identity.isNotEmpty
                              ? identity
                              : l.vehiclesVehicleFallback,
                          style: tw(TwSize.sm, TwWeight.regular, p.foreground),
                        ),
                        Text(
                          [
                            f.km(vehicle.odometer, vehicle.odometerUnit.name),
                            if (plate != null && plate.isNotEmpty) plate,
                          ].join(' · '),
                          style: tw(TwSize.sm, TwWeight.regular, p.foreground),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Pressed(
            opacity: 0.7,
            semanticLabel: l.vehiclesRemoveCarMessage(vehicle.displayName),
            onTap: () => _deletion.requestDelete(vehicle),
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: p.backgroundElevated,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(Ionicons.trashOutline, size: 20, color: p.foreground),
            ),
          ),
        ],
      ),
    );
  }
}
