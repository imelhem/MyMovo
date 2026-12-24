// Port of legacy-rn/test/unit/reports/vehicle-comparison.test.ts.
import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/domain/reports/types.dart';
import 'package:mymovo/domain/reports/vehicle_comparison.dart';

import 'fixtures.dart';

ReportDataset base({
  VehicleScope scope = const VehicleScope.all(),
  expenses = const <Never>[],
  fuelLogs = const <Never>[],
}) => dataset(
  allBounds: true,
  scope: scope,
  vehicles: [
    vehicle(1),
    vehicle(2, unit: OdometerUnit.mi),
  ],
  expenses: List.of(expenses),
  fuelLogs: List.of(fuelLogs),
);

void main() {
  test('only for all vehicles, omitting unrecorded figures', () {
    expect(buildVehicleComparison(base()), isEmpty);
    expect(
      buildVehicleComparison(base(scope: const VehicleScope.vehicle(1))),
      isEmpty,
    );
  });

  test('cost goes to its vehicle; duplicate names get distinct labels', () {
    final charts = buildVehicleComparison(
      base(
        expenses: [
          expense(id: 1, vehicleId: 1, amount: 30, date: '2026-10-01'),
          expense(id: 2, vehicleId: 2, amount: 70, date: '2026-10-02'),
        ],
      ),
    );
    final chart = charts.first as BarChartSpec;
    expect(chart.series[0].points, [
      (label: 'Car (#1)', value: 30.0),
      (label: 'Car (#2)', value: 70.0),
    ]);
  });

  test('distances compare in separate km and mi charts', () {
    final charts = buildVehicleComparison(
      base(
        fuelLogs: [
          fuel(id: 1, vehicleId: 1, date: '2026-10-01', odometer: 100),
          fuel(id: 2, vehicleId: 1, date: '2026-10-02', odometer: 150),
          fuel(id: 3, vehicleId: 2, date: '2026-10-01', odometer: 1000),
          fuel(id: 4, vehicleId: 2, date: '2026-10-02', odometer: 1020),
        ],
      ),
    );
    BarChartSpec chart(String key) =>
        charts.firstWhere((c) => c.key == key) as BarChartSpec;
    expect(chart('vehicleDistanceComparison_km').series[0].points[0].value, 50);
    expect(chart('vehicleDistanceComparison_mi').series[0].points[0].value, 20);
  });
}
