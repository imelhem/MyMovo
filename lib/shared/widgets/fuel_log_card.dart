// Port of legacy-rn/src/components/fuel-log-card.tsx, restyled to the App UI
// design: a row of the fuel list's card. When it was and what it cost on the
// first line; the facts beneath (amount, price, odometer, station, fuel).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../data/logs/fuel_logs.dart';
import '../../data/vehicles/vehicles.dart';
import '../../l10n/gen/app_localizations.dart';
import '../hooks/dynamic_type.dart';
import '../labels.dart';
import 'tw.dart';

String? _orNull(String? s) => s == null || s.isEmpty ? null : s;

class FuelLogCard extends ConsumerWidget {
  const FuelLogCard({
    super.key,
    required this.log,
    required this.onTap,
    this.unit,
  });

  final FuelLog log;
  final OdometerUnit? unit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final f = ref.watch(appFormatProvider);
    // Legacy `useScaledFontSize`: base → its one-step-up cap.
    final headlineSize = scaledFontSize(context, 16, max: 20);
    final detailSize = scaledFontSize(context, 14, max: 17);
    final costSize = scaledFontSize(context, 18, max: 22);
    final suffix = f.fillUnitSuffix;
    final price = log.pricePerLiter != null
        ? f.price(f.pricePerFillUnit(log.pricePerLiter!))
        : null;
    final isCharge = log.fuelType == 'Electric';
    final typeLabel = switch (log.chargingType) {
      ChargingType.slow => l.maintenanceFuelFormChargingSlow,
      ChargingType.fast => l.maintenanceFuelFormChargingFast,
      ChargingType.rapid => l.maintenanceFuelFormChargingRapid,
      ChargingType.ultraRapid => l.maintenanceFuelFormChargingUltra,
      null => null,
    };
    final speed = log.chargingSpeedKw;
    final rate = log.chargingCostPerKwh;
    final stationName = _orNull(isCharge ? log.chargingStation : log.station);
    final fuelName = _orNull(fuelTypeLabel(l, log.fuelType));
    final when = [
      log.date,
      if (log.time case final t? when t.isNotEmpty) t,
    ].join(', ');
    final facts = [
      if (isCharge)
        log.chargingKwh != null
            ? '${jsNumberString(log.chargingKwh!)} kWh'
            : l.maintenanceCardElectricCharge
      else
        '${f.convertLiters(log.liters).toStringAsFixed(2)} $suffix',
      if (!isCharge && price != null) '$price/$suffix',
      ?typeLabel,
      if (isCharge && log.chargingLocation != null)
        log.chargingLocation == ChargingLocation.home
            ? l.maintenanceLogViewLocationHome
            : l.maintenanceLogViewLocationPublic,
      if (isCharge && speed != null && speed != 0) '${jsNumberString(speed)}kW',
      if (isCharge && rate != null && rate != 0) '${f.money(rate)}/kWh',
      if (log.odometer != null) f.km(log.odometer!, unit?.name),
      ?stationName,
      if (fuelName != null && fuelName != stationName) fuelName,
      if (log.fullTank) l.maintenanceCardFullTank,
    ];
    final cost = f.money(log.cost);
    final detailStyle = tw(
      TwSize.sm,
      TwWeight.regular,
      p.foregroundMuted,
    ).copyWith(fontSize: detailSize);
    return Pressed(
      opacity: 0.8,
      semanticLabel: [when, cost, ...facts].join(', '),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: ExcludeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 6,
            children: [
              Row(
                spacing: sp(3),
                children: [
                  Expanded(
                    child: Text(
                      when,
                      style: tw(
                        TwSize.base,
                        TwWeight.medium,
                        p.foreground,
                      ).copyWith(fontSize: headlineSize),
                    ),
                  ),
                  Text(
                    cost,
                    style: tw(
                      TwSize.base,
                      TwWeight.medium,
                      p.foreground,
                      mono: true,
                    ).copyWith(fontSize: costSize),
                  ),
                ],
              ),
              Wrap(
                spacing: 16,
                runSpacing: 2,
                children: [
                  for (final fact in facts) Text(fact, style: detailStyle),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
