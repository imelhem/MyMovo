// Port of legacy-rn/src/components/fuel-log-card.tsx.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/ionicons.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../data/logs/fuel_logs.dart';
import '../../data/vehicles/vehicles.dart';
import '../../l10n/gen/app_localizations.dart';
import '../hooks/dynamic_type.dart';
import '../labels.dart';
import 'tw.dart';

(IconData, Color) _fuelTypeIcon(String? fuelType, AppPalette p) =>
    switch (fuelType) {
      'Electric' => (Ionicons.flash, p.teal),
      'Diesel' => (Ionicons.water, p.foregroundMuted),
      'Hybrid' => (Ionicons.leaf, p.teal),
      'LPG' => (Ionicons.flame, p.brand),
      _ => (Ionicons.water, p.slate),
    };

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
    final detailSize = scaledFontSize(context, 11, max: 13);
    final costSize = scaledFontSize(context, 18, max: 22);
    final (icon, iconColor) = _fuelTypeIcon(log.fuelType, p);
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
    // Named after the fuel type logged; the station stays as context.
    final headline =
        _orNull(fuelTypeLabel(l, log.fuelType)) ??
        _orNull(log.chargingStation) ??
        _orNull(log.station) ??
        l.maintenanceCardFuelStop;
    final showStation = log.station != null && log.station != log.fuelType
        ? ' · ${log.station}'
        : isCharge && log.chargingStation != null
        ? ' · ${log.chargingStation}'
        : '';
    final speed = log.chargingSpeedKw;
    final rate = log.chargingCostPerKwh;
    final detail = StringBuffer(
      isCharge
          ? [
              log.chargingKwh != null
                  ? '${jsNumberString(log.chargingKwh!)} kWh'
                  : l.maintenanceCardElectricCharge,
              ?typeLabel,
              if (log.chargingLocation != null)
                log.chargingLocation == ChargingLocation.home
                    ? l.maintenanceLogViewLocationHome
                    : l.maintenanceLogViewLocationPublic,
            ].join(' · ')
          : '${f.convertLiters(log.liters).toStringAsFixed(2)} $suffix$showStation',
    );
    if (!isCharge && price != null) detail.write(' · $price/$suffix');
    if (isCharge && speed != null && speed != 0) {
      detail.write(' · ${jsNumberString(speed)}kW');
    }
    if (isCharge && rate != null && rate != 0) {
      detail.write(' · ${f.money(rate)}/kWh');
    }
    final meta = [
      if (log.odometer != null) f.km(log.odometer!, unit?.name),
      log.date,
      if (log.time case final t? when t.isNotEmpty) t,
      if (log.fullTank) l.maintenanceCardFullTank,
    ].join(' · ');
    final detailStyle = tw(
      TwSize.px11,
      TwWeight.regular,
      p.foregroundMuted,
      mono: true,
    ).copyWith(fontSize: detailSize);
    return Pressed(
      opacity: 0.8,
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(sp(4)),
        decoration: BoxDecoration(
          color: p.card,
          border: Border.all(color: p.border),
          borderRadius: BorderRadius.circular(radius2xl),
        ),
        child: Row(
          spacing: sp(3),
          children: [
            Container(
              // 44pt meets the minimum touch target.
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0x1F / 255),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 20, color: iconColor),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: sp(0.5),
                children: [
                  Text(
                    headline,
                    style: tw(
                      TwSize.px15,
                      TwWeight.semibold,
                      p.foreground,
                    ).copyWith(fontSize: headlineSize),
                  ),
                  Text(detail.toString(), style: detailStyle),
                  Text(meta, style: detailStyle),
                ],
              ),
            ),
            Text(
              f.money(log.cost),
              style: tw(
                TwSize.px15,
                TwWeight.semibold,
                p.foreground,
                mono: true,
              ).copyWith(fontSize: costSize),
            ),
          ],
        ),
      ),
    );
  }
}
