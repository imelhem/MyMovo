// Port of legacy-rn/src/reports/vehicle-comparison.ts: per-vehicle cost,
// income and distance under the All-vehicles scope, using the General
// report's own calculations.
import 'general.dart';
import 'types.dart';

List<ChartSpec> buildVehicleComparison(ReportDataset d) {
  if (!d.scope.isAll) return const [];
  final rows = [
    for (final v in d.vehicles)
      () {
        final report = buildGeneralReport(
          ReportDataset(
            bounds: d.bounds,
            scope: VehicleScope.vehicle(v.id),
            vehicles: d.vehicles,
            fuelLogs: [
              for (final r in d.fuelLogs)
                if (r.vehicleId == v.id) r,
            ],
            expenses: [
              for (final r in d.expenses)
                if (r.vehicleId == v.id) r,
            ],
            services: [
              for (final r in d.services)
                if (r.vehicleId == v.id) r,
            ],
            incomes: [
              for (final r in d.incomes)
                if (r.vehicleId == v.id) r,
            ],
            routes: [
              for (final r in d.routes)
                if (r.vehicleId == v.id) r,
            ],
            readings: [
              for (final r in d.readings)
                if (r.vehicleId == v.id) r,
            ],
            drivers: d.drivers,
            schedules: d.schedules,
          ),
        );
        double? metric(String key) =>
            report.widgets.where((w) => w.key == key).firstOrNull?.value;
        return (
          // Legacy interpolated the raw name, so a missing one reads "null".
          label: '${v.name} (#${v.id})',
          unit: v.odometerUnit,
          cost: metric('costTotal'),
          income: metric('incomeTotal'),
          distance: metric('distanceTotal'),
        );
      }(),
  ];
  final money = [
    for (final r in rows)
      if (r.cost != null || r.income != null) r,
  ];
  return [
    if (money.isNotEmpty)
      BarChartSpec('vehicleMoneyComparison', [
        ChartSeries(
          nameKey: 'reports.comparison.cost',
          points: [for (final r in money) (label: r.label, value: r.cost ?? 0)],
        ),
        ChartSeries(
          nameKey: 'reports.comparison.income',
          points: [
            for (final r in money) (label: r.label, value: r.income ?? 0),
          ],
        ),
      ]),
    for (final unit in OdometerUnit.values)
      if (rows.where((r) => r.unit == unit && r.distance != null).toList()
          case final group when group.isNotEmpty)
        BarChartSpec('vehicleDistanceComparison_${unit.name}', [
          ChartSeries(
            nameKey: 'reports.comparison.${unit.name}',
            points: [
              for (final r in group) (label: r.label, value: r.distance!),
            ],
          ),
        ]),
  ];
}
