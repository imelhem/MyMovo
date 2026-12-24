// Port of legacy-rn/src/components/vehicle-identity-board.tsx: the plate,
// fuel type and odometer cards on the vehicle screen.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/ionicons.dart';
import '../../app/mdi_icons.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../data/vehicles/vehicles.dart';
import '../../l10n/gen/app_localizations.dart';
import '../labels.dart';
import 'tw.dart';

class VehicleIdentityBoard extends ConsumerWidget {
  const VehicleIdentityBoard({super.key, required this.vehicle});

  final Vehicle vehicle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final f = ref.watch(appFormatProvider);
    final hybrid = vehicle.fuelType?.startsWith('Hybrid') ?? false;
    final electric = vehicle.fuelType == 'Electric';
    final plate = (vehicle.plate ?? '').isEmpty ? '—' : vehicle.plate!;
    Widget card(List<Widget> children) => Container(
      padding: EdgeInsets.all(sp(4)),
      decoration: BoxDecoration(
        color: p.card,
        border: Border.all(color: p.border),
        borderRadius: BorderRadius.circular(radius3xl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: sp(3),
        children: children,
      ),
    );
    Widget caption(String text) => Text(
      text.toUpperCase(),
      style: tw(TwSize.xs, TwWeight.semibold, p.foregroundMuted, wider: true),
    );
    Widget badge(IconData icon, double size) => Container(
      width: sp(11),
      height: sp(11),
      decoration: BoxDecoration(
        color: p.brand.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(radius2xl),
      ),
      child: Icon(icon, size: size, color: p.brand),
    );
    Widget chip(IconData icon, Color color, String text) => Container(
      padding: EdgeInsets.all(sp(2)),
      decoration: BoxDecoration(
        color: p.backgroundElevated,
        borderRadius: BorderRadius.circular(radiusXl),
      ),
      child: Wrap(
        spacing: sp(2),
        runSpacing: sp(2),
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Icon(icon, size: 23, color: color),
          Text(text, style: tw(TwSize.xs, TwWeight.medium, p.foreground)),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: sp(3),
      children: [
        card([
          caption(l.vehiclesDetailPlate),
          Semantics(
            label: '${l.vehiclesDetailPlate}: $plate',
            child: ExcludeSemantics(
              // A licence plate is a physical graphic: it does not mirror.
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 76),
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFCFCF5),
                    border: Border.all(
                      color: const Color(0xFF26343A),
                      width: 2,
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          width: 36,
                          color: p.brand,
                          alignment: Alignment.center,
                          child: Icon(
                            Ionicons.carSportOutline,
                            size: 21,
                            color: p.onBrand,
                          ),
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            child: Center(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  plate,
                                  maxLines: 1,
                                  textAlign: TextAlign.center,
                                  style: tw(
                                    TwSize.base,
                                    TwWeight.bold,
                                    const Color(0xFF18252B),
                                    mono: true,
                                  ).copyWith(fontSize: 28, letterSpacing: 3),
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
          ),
        ]),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: sp(3),
            children: [
              Expanded(
                child: card([
                  badge(
                    electric ? MdiIcons.evStation : MdiIcons.gasStation,
                    27,
                  ),
                  caption(l.vehiclesDetailFuelType),
                  Text(
                    vehicle.fuelType != null
                        ? fuelTypeLabel(l, vehicle.fuelType)
                        : '—',
                    style: tw(TwSize.lg, TwWeight.semibold, p.foreground),
                  ),
                  if (hybrid)
                    chip(
                      MdiIcons.carElectric,
                      p.live,
                      fuelTypeLabel(l, 'Hybrid'),
                    ),
                  if (hybrid && vehicle.isPluginHybrid)
                    chip(
                      MdiIcons.powerPlug,
                      p.brand,
                      'PHEV · ${l.vehiclesFormPluginHybrid}',
                    ),
                ]),
              ),
              Expanded(
                child: card([
                  badge(
                    vehicle.odometerUnit == OdometerUnit.hours
                        ? Ionicons.timeOutline
                        : Ionicons.speedometerOutline,
                    25,
                  ),
                  caption(l.vehiclesDetailOdometer),
                  Text(
                    f.km(vehicle.odometer, vehicle.odometerUnit.name),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: tw(TwSize.x2l, TwWeight.bold, p.brand, mono: true),
                  ),
                ]),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
