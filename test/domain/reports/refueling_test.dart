// Port of legacy-rn/test/unit/reports/refueling.test.ts.
import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/logs/fuel_logs.dart';
import 'package:mymovo/data/logs/maintenance.dart';
import 'package:mymovo/domain/reports/refueling.dart';
import 'package:mymovo/domain/reports/types.dart';

import 'fixtures.dart';

/// Legacy's fill fixture: Gasoline at Shell, 40 L for 70 at 1.75.
FuelLog fill(
  int id, {
  int vehicleId = 1,
  String date = '2026-01-05',
  num? odometer,
  String? fuelType = 'Gasoline',
  num liters = 40,
  num cost = 70,
  num? pricePerLiter = 1.75,
  String? station = 'Shell',
  num? chargingKwh,
  num? chargingCostPerKwh,
  ChargingLocation? chargingLocation,
  num? batteryCapacityKwh,
}) => fuel(
  id: id,
  vehicleId: vehicleId,
  date: date,
  odometer: odometer,
  fuelType: fuelType,
  liters: liters,
  cost: cost,
  pricePerLiter: pricePerLiter,
  station: station,
  chargingKwh: chargingKwh,
  chargingCostPerKwh: chargingCostPerKwh,
  chargingLocation: chargingLocation,
  batteryCapacityKwh: batteryCapacityKwh,
);

/// Legacy's charge fixture: an electric session with no money or volume.
FuelLog charge(
  int id, {
  required num chargingKwh,
  int vehicleId = 1,
  String date = '2026-01-05',
  num? odometer,
  num cost = 0,
  num? chargingCostPerKwh,
  ChargingLocation? chargingLocation,
  num? batteryCapacityKwh,
}) => fill(
  id,
  vehicleId: vehicleId,
  date: date,
  odometer: odometer,
  fuelType: 'Electric',
  liters: 0,
  cost: cost,
  pricePerLiter: null,
  station: null,
  chargingKwh: chargingKwh,
  chargingCostPerKwh: chargingCostPerKwh,
  chargingLocation: chargingLocation,
  batteryCapacityKwh: batteryCapacityKwh,
);

final threeFills = [
  fill(1, odometer: 10000),
  fill(
    2,
    date: '2026-01-20',
    odometer: 10400,
    liters: 45,
    cost: 76.5,
    pricePerLiter: 1.7,
  ),
  fill(
    3,
    date: '2026-02-10',
    odometer: 10900,
    liters: 42,
    cost: 84,
    pricePerLiter: 2,
    station: 'BP',
    fuelType: 'Diesel',
  ),
];

final fourCharges = [
  charge(
    11,
    odometer: 20000,
    chargingKwh: 40,
    cost: 24,
    chargingCostPerKwh: 0.45,
    chargingLocation: ChargingLocation.home,
  ),
  charge(
    12,
    date: '2026-01-20',
    odometer: 20320,
    chargingKwh: 50,
    cost: 40,
    chargingLocation: ChargingLocation.public,
  ),
  charge(
    13,
    date: '2026-02-10',
    odometer: 20580,
    chargingKwh: 30,
    cost: 18,
    chargingLocation: ChargingLocation.public,
  ),
  charge(
    14,
    date: '2026-03-01',
    odometer: 20700,
    chargingKwh: 20,
    chargingLocation: ChargingLocation.home,
  ),
];

final twoHomeCharges = [
  charge(
    51,
    odometer: 5000,
    chargingKwh: 30,
    cost: 15,
    chargingCostPerKwh: 0.5,
    chargingLocation: ChargingLocation.home,
  ),
  charge(
    52,
    date: '2026-02-05',
    odometer: 5240,
    chargingKwh: 40,
    cost: 20,
    chargingCostPerKwh: 0.5,
    chargingLocation: ChargingLocation.home,
  ),
];

final threePackReadings = [
  charge(61, odometer: 20000, chargingKwh: 40, batteryCapacityKwh: 82),
  charge(
    62,
    date: '2026-02-10',
    odometer: 20580,
    chargingKwh: 30,
    batteryCapacityKwh: 80,
  ),
  charge(
    63,
    date: '2026-03-15',
    odometer: 21100,
    chargingKwh: 35,
    batteryCapacityKwh: 78,
  ),
  charge(64, date: '2026-03-20', chargingKwh: 10, batteryCapacityKwh: 60),
];

final improvedPack = [
  charge(71, odometer: 30000, chargingKwh: 40, batteryCapacityKwh: 80),
  charge(
    72,
    date: '2026-03-01',
    odometer: 30900,
    chargingKwh: 45,
    batteryCapacityKwh: 84,
  ),
];

List<FuelLog> plantLogs([int vehicleId = 2]) => [
  fill(
    81,
    vehicleId: vehicleId,
    odometer: 100,
    liters: 20,
    cost: 60,
    pricePerLiter: 3,
  ),
  fill(
    83,
    vehicleId: vehicleId,
    date: '2026-02-15',
    odometer: 250,
    liters: 25,
    cost: 50,
    pricePerLiter: 2,
  ),
];

List<MaintenanceRecord> plantServices([int vehicleId = 2]) => [
  service(
    id: 82,
    vehicleId: vehicleId,
    date: '2026-01-20',
    odometer: 160,
    totalCost: 40,
  ),
  service(
    id: 84,
    vehicleId: vehicleId,
    date: '2026-03-05',
    odometer: 250,
    totalCost: 100,
  ),
];

ReportDataset generator({
  List<FuelLog>? fuelLogs,
  List<MaintenanceRecord>? services,
  bool withIncome = true,
}) => dataset(
  scope: const VehicleScope.vehicle(2),
  vehicles: [vehicle(2, name: 'Generator', unit: OdometerUnit.hours)],
  fuelLogs: fuelLogs ?? plantLogs(),
  services: services ?? plantServices(),
  incomes: [if (withIncome) income(id: 1, vehicleId: 2, amount: 450)],
);

List<LinePoint> line(ReportResult r, String key) =>
    (r.chart(key) as LineChartSpec).points;
List<Slice> donut(ReportResult r, String key) =>
    (r.chart(key) as DonutChartSpec).slices;
List<BarPoint> bar(ReportResult r, String key) =>
    (r.chart(key) as BarChartSpec).series[0].points;

UnitBreakdown km(double? v) =>
    UnitBreakdown(unit: OdometerUnit.km, value: v, vehicleCount: 1);
UnitBreakdown hours(double? v) =>
    UnitBreakdown(unit: OdometerUnit.hours, value: v, vehicleCount: 1);

const electricKeys = [
  'avgChargingEfficiency',
  'chargingCostPerKwh',
  'totalEnergyKwh',
  'homeChargingRate',
  'publicChargingRate',
  'homeChargingSpend',
  'publicChargingSpend',
];

void main() {
  group('empty dataset', () {
    final result = buildRefuelingReport(dataset(allBounds: true));
    test('no data for every widget, documented order', () {
      for (final x in result.widgets) {
        expect(x.value, isNull, reason: x.key);
      }
      expect(
        [for (final x in result.widgets) x.key],
        [
          'avgElectricConsumption',
          'lastElectricConsumption',
          'bestElectricConsumption',
          'worstElectricConsumption',
          'fuelCostTotal',
          'fuelVolumeTotal',
          'refuelCount',
          'avgFuelPrice',
          'lowestFuelPrice',
          'highestFuelPrice',
          'avgEfficiency',
          'bestEfficiency',
          'worstEfficiency',
          'avgDistanceBetweenRefuels',
          'avgDaysBetweenRefuels',
          'estimatedRemainingRange',
          'monthlyFuelProjection',
          'avgChargingEfficiency',
          'chargingCostPerKwh',
          'totalEnergyKwh',
          'homeChargingRate',
          'publicChargingRate',
          'homeChargingSpend',
          'publicChargingSpend',
          'batteryBaselineKwh',
          'batteryLatestKwh',
          'batteryLossPercent',
          'hoursTracked',
          'costPerHour',
          'incomePerHour',
        ],
      );
    });
    test('nine charts, all empty', () {
      expect(
        [for (final c in result.charts) c.key],
        [
          'monthlyFuelCost',
          'monthlyFuelVolume',
          'fuelPriceTrend',
          'gasStationUsage',
          'fuelTypeDistribution',
          'fuelEfficiencyTrend',
          'chargingEfficiencyTrend',
          'batteryHealthTrend',
          'hourlyCostTrend',
        ],
      );
      for (final c in result.charts) {
        switch (c) {
          case BarChartSpec(:final series):
            expect(series.every((s) => s.points.isEmpty), isTrue);
          case LineChartSpec(:final points):
            expect(points, isEmpty);
          case DonutChartSpec(:final slices):
            expect(slices, isEmpty);
        }
      }
    });
  });

  group('mixed dataset', () {
    final result = buildRefuelingReport(dataset(fuelLogs: threeFills));
    test('spend, volume and count', () {
      expect(w(result, 'fuelCostTotal').value, 230.5);
      expect(w(result, 'fuelVolumeTotal').value, 127);
      expect(w(result, 'refuelCount').value, 3);
      expect(w(result, 'fuelVolumeTotal').kind, MetricKind.volume);
    });
    test('price mean, min and max', () {
      expect(
        w(result, 'avgFuelPrice').value,
        closeTo((1.75 + 1.7 + 2) / 3, 1e-10),
      );
      expect(w(result, 'lowestFuelPrice').value, 1.7);
      expect(w(result, 'highestFuelPrice').value, 2);
    });
    test('efficiency between consecutive fills', () {
      expect(w(result, 'bestEfficiency').value, closeTo(500 / 42, 1e-10));
      expect(w(result, 'worstEfficiency').value, closeTo(400 / 45, 1e-10));
      expect(
        w(result, 'avgEfficiency').value,
        closeTo((400 / 45 + 500 / 42) / 2, 1e-10),
      );
    });
    test('distance, days, range and projection', () {
      expect(w(result, 'avgDistanceBetweenRefuels').value, 450);
      expect(w(result, 'avgDaysBetweenRefuels').value, 18);
      expect(w(result, 'estimatedRemainingRange').value, closeTo(500, 1e-10));
      expect(w(result, 'monthlyFuelProjection').value, closeTo(115.25, 1e-10));
    });
    test('station and fuel-type donuts', () {
      expect(donut(result, 'gasStationUsage'), [
        (label: 'Shell', value: 146.5),
        (label: 'BP', value: 84.0),
      ]);
      expect(donut(result, 'fuelTypeDistribution'), [
        (label: 'Gasoline', value: 85.0),
        (label: 'Diesel', value: 42.0),
      ]);
    });
    test('price and efficiency lines', () {
      expect(line(result, 'fuelPriceTrend'), [
        (x: 0.0, y: 1.75),
        (x: 1.0, y: 1.7),
        (x: 2.0, y: 2.0),
      ]);
      final e = line(result, 'fuelEfficiencyTrend');
      expect(e, hasLength(2));
      expect(e[0].y, closeTo(400 / 45, 1e-10));
    });
    test('monthly cost and volume', () {
      expect(bar(result, 'monthlyFuelCost'), [
        (label: '2026-01', value: 146.5),
        (label: '2026-02', value: 84.0),
        (label: '2026-03', value: 0.0),
      ]);
      expect(
        [for (final p in bar(result, 'monthlyFuelVolume')) p.value],
        [85, 42, 0],
      );
    });
  });

  group('all vehicles across units', () {
    final result = buildRefuelingReport(
      dataset(
        scope: const VehicleScope.all(),
        vehicles: [
          vehicle(1, name: 'Vito'),
          vehicle(2, name: 'Generator', unit: OdometerUnit.hours),
        ],
        fuelLogs: [
          fill(1, odometer: 10000),
          fill(2, date: '2026-01-20', odometer: 10400, liters: 45, cost: 76.5),
          fill(
            3,
            vehicleId: 2,
            odometer: 10,
            liters: 20,
            cost: 40,
            pricePerLiter: 2,
          ),
          fill(
            4,
            vehicleId: 2,
            date: '2026-01-25',
            odometer: 30,
            liters: 20,
            cost: 40,
            pricePerLiter: 2,
          ),
        ],
      ),
    );
    test('no blended efficiency', () {
      final x = w(result, 'avgEfficiency');
      expect(x.value, isNull);
      expect(x.byUnit, [km(400 / 45), hours(1)]);
      expect(w(result, 'bestEfficiency').byUnit, [km(400 / 45), hours(1)]);
      expect(w(result, 'worstEfficiency').value, isNull);
    });
    test('per-unit distance and range', () {
      expect(w(result, 'avgDistanceBetweenRefuels').byUnit, [
        km(400),
        hours(20),
      ]);
      final r = w(result, 'estimatedRemainingRange');
      expect(r.value, isNull);
      expect(r.byUnit, [km((400 / 45) * 45), hours(20)]);
    });
    test('money and count across the fleet', () {
      expect(w(result, 'fuelCostTotal').value, 70 + 76.5 + 40 + 40);
      expect(w(result, 'refuelCount').value, 4);
    });
  });

  group('boundary cases', () {
    test('no Infinity from a zero-volume fill', () {
      final r = buildRefuelingReport(
        dataset(
          fuelLogs: [
            fill(1, odometer: 10000),
            fill(
              2,
              date: '2026-01-20',
              odometer: 10400,
              liters: 0,
              cost: 0,
              pricePerLiter: null,
            ),
          ],
        ),
      );
      for (final key in [
        'avgEfficiency',
        'bestEfficiency',
        'worstEfficiency',
        'estimatedRemainingRange',
      ]) {
        expect(w(r, key).value, isNull, reason: key);
      }
      expect(line(r, 'fuelEfficiencyTrend'), isEmpty);
      for (final x in r.widgets) {
        expect((x.value ?? 0).isFinite, isTrue, reason: x.key);
      }
    });
    test('a missing price comes from cost over volume', () {
      final r = buildRefuelingReport(
        dataset(
          fuelLogs: [
            fill(1, odometer: 10000, pricePerLiter: null),
            fill(
              2,
              date: '2026-01-20',
              odometer: 10400,
              cost: 0,
              pricePerLiter: null,
            ),
          ],
        ),
      );
      expect(w(r, 'avgFuelPrice').value, closeTo(70 / 40, 1e-10));
      expect(line(r, 'fuelPriceTrend'), hasLength(1));
    });
    test('no projection without a complete month', () {
      final r = buildRefuelingReport(
        dataset(
          bounds: (from: '2026-01-01', to: '2026-01-31'),
          fuelLogs: [
            fill(1, odometer: 10000),
            fill(2, date: '2026-01-20', odometer: 10400),
          ],
        ),
      );
      expect(w(r, 'monthlyFuelProjection').value, isNull);
    });
    test('a single fill has no efficiency or distance', () {
      final r = buildRefuelingReport(
        dataset(fuelLogs: [fill(1, odometer: 10000)]),
      );
      expect(w(r, 'avgEfficiency').value, isNull);
      expect(w(r, 'avgDistanceBetweenRefuels').value, isNull);
      expect(w(r, 'avgDaysBetweenRefuels').value, isNull);
      expect(w(r, 'fuelCostTotal').value, 70);
      expect(w(r, 'estimatedRemainingRange').value, isNull);
    });
    test('an odometer correction is ignored when pairing fills', () {
      final r = buildRefuelingReport(
        dataset(
          fuelLogs: [
            fill(1, odometer: 1450),
            fill(2, date: '2026-02-01', odometer: 1200),
            fill(3, date: '2026-02-10', odometer: 1250),
          ],
        ),
      );
      expect(w(r, 'avgDistanceBetweenRefuels').value, 50);
    });
  });

  group('electric charging', () {
    final result = buildRefuelingReport(dataset(fuelLogs: fourCharges));
    const avgEff = (320 / 50 + 260 / 30 + 120 / 20) / 3;
    test('distance per kWh', () {
      expect(w(result, 'avgChargingEfficiency').value, closeTo(avgEff, 1e-10));
    });
    test('stored rate first, derived otherwise', () {
      expect(
        w(result, 'chargingCostPerKwh').value,
        closeTo((0.45 + 40 / 50 + 18 / 30) / 3, 1e-10),
      );
    });
    test('total energy', () {
      expect(w(result, 'totalEnergyKwh').value, 140);
      expect(w(result, 'totalEnergyKwh').kind, MetricKind.volume);
    });
    test('home and public rate and spend', () {
      expect(w(result, 'homeChargingRate').value, 0.45);
      expect(w(result, 'homeChargingSpend').value, 24);
      expect(
        w(result, 'publicChargingRate').value,
        closeTo((40 / 50 + 18 / 30) / 2, 1e-10),
      );
      expect(w(result, 'publicChargingSpend').value, 58);
    });
    test('one efficiency point per charge with a distance', () {
      expect(line(result, 'chargingEfficiencyTrend'), [
        (x: 320.0, y: 320 / 50),
        (x: 260.0, y: 260 / 30),
        (x: 120.0, y: 120 / 20),
      ]);
    });
    test('km and hours never mix', () {
      final fleet = buildRefuelingReport(
        dataset(
          scope: const VehicleScope.all(),
          vehicles: [
            vehicle(1, name: 'Vito'),
            vehicle(2, name: 'Tractor', unit: OdometerUnit.hours),
          ],
          fuelLogs: [
            ...fourCharges,
            charge(
              15,
              vehicleId: 2,
              date: '2026-02-20',
              odometer: 400,
              chargingKwh: 20,
              cost: 10,
              chargingLocation: ChargingLocation.public,
            ),
          ],
        ),
      );
      final x = w(fleet, 'avgChargingEfficiency');
      expect(x.value, isNull);
      expect(x.byUnit, [km(avgEff), hours(null)]);
    });
    test('no electric data for a combustion-only vehicle', () {
      final petrol = buildRefuelingReport(dataset(fuelLogs: threeFills));
      for (final key in electricKeys) {
        expect(w(petrol, key).value, isNull, reason: key);
      }
      expect(line(petrol, 'chargingEfficiencyTrend'), isEmpty);
    });
    test('a session with no energy is skipped', () {
      final r = buildRefuelingReport(
        dataset(
          fuelLogs: [
            charge(91, odometer: 20000, chargingKwh: 40, cost: 20),
            charge(92, date: '2026-01-20', odometer: 20300, chargingKwh: 0),
          ],
        ),
      );
      expect(w(r, 'avgChargingEfficiency').value, isNull);
      expect(w(r, 'totalEnergyKwh').value, 40);
      expect(line(r, 'chargingEfficiencyTrend'), isEmpty);
    });
  });

  group('home vs public charging', () {
    final result = buildRefuelingReport(dataset(fuelLogs: twoHomeCharges));
    test('home side present, public side null', () {
      expect(w(result, 'homeChargingRate').value, 0.5);
      expect(w(result, 'homeChargingSpend').value, 35);
      expect(w(result, 'publicChargingRate').value, isNull);
      expect(w(result, 'publicChargingSpend').value, isNull);
    });
    test('a charge without a location counts on neither side', () {
      final r = buildRefuelingReport(
        dataset(
          fuelLogs: [charge(101, odometer: 1000, chargingKwh: 20, cost: 20)],
        ),
      );
      expect(w(r, 'homeChargingRate').value, isNull);
      expect(w(r, 'publicChargingRate').value, isNull);
    });
  });

  group('battery health', () {
    final result = buildRefuelingReport(dataset(fuelLogs: threePackReadings));
    test('baseline, latest and loss along the odometer', () {
      expect(w(result, 'batteryBaselineKwh').value, 82);
      expect(w(result, 'batteryLatestKwh').value, 78);
      expect(w(result, 'batteryLossPercent').value, closeTo(4 / 82, 1e-10));
      expect(line(result, 'batteryHealthTrend'), [
        (x: 20000.0, y: 82.0),
        (x: 20580.0, y: 80.0),
        (x: 21100.0, y: 78.0),
      ]);
    });
    test('an improved pack is exactly zero loss', () {
      final r = buildRefuelingReport(dataset(fuelLogs: improvedPack));
      expect(w(r, 'batteryLossPercent').value, 0);
      expect(w(r, 'batteryLatestKwh').value, 84);
    });
    test('one reading is no change', () {
      final r = buildRefuelingReport(
        dataset(fuelLogs: [threePackReadings.first]),
      );
      expect(w(r, 'batteryBaselineKwh').value, 82);
      expect(w(r, 'batteryLatestKwh').value, 82);
      expect(w(r, 'batteryLossPercent').value, isNull);
    });
    test('a zero baseline is not a reading', () {
      final r = buildRefuelingReport(
        dataset(
          fuelLogs: [
            charge(111, odometer: 1000, chargingKwh: 10, batteryCapacityKwh: 0),
            charge(
              112,
              date: '2026-02-05',
              odometer: 1100,
              chargingKwh: 10,
              batteryCapacityKwh: 70,
            ),
          ],
        ),
      );
      expect(w(r, 'batteryBaselineKwh').value, 70);
      expect(w(r, 'batteryLossPercent').value, isNull);
    });
  });

  group('hour-meter equipment', () {
    final result = buildRefuelingReport(generator());
    test('hours, cost and income per hour', () {
      expect(w(result, 'hoursTracked').value, 150);
      expect(w(result, 'costPerHour').value, closeTo(250 / 150, 1e-10));
      expect(w(result, 'incomePerHour').value, closeTo(450 / 150, 1e-10));
    });
    test('cost of each stretch that advanced the meter', () {
      expect(line(result, 'hourlyCostTrend'), [
        (x: 160.0, y: 40 / 60),
        (x: 250.0, y: 50 / 90),
      ]);
    });
    void expectNoHours(ReportResult r) {
      for (final key in ['hoursTracked', 'costPerHour', 'incomePerHour']) {
        expect(w(r, key).value, isNull, reason: key);
      }
    }

    test('no hour figures for a km vehicle', () {
      final van = buildRefuelingReport(
        dataset(
          fuelLogs: plantLogs(1),
          services: plantServices(1),
          incomes: [income(id: 1, vehicleId: 1, amount: 450)],
        ),
      );
      expectNoHours(van);
      expect(line(van, 'hourlyCostTrend'), isEmpty);
    });
    test('no hourly cost for a fleet without plant', () {
      final fleet = buildRefuelingReport(
        dataset(scope: const VehicleScope.all(), fuelLogs: twoHomeCharges),
      );
      expectNoHours(fleet);
      expect(line(fleet, 'hourlyCostTrend'), isEmpty);
    });
    test('a single hour reading is no span', () {
      expectNoHours(
        buildRefuelingReport(
          generator(
            fuelLogs: [plantLogs().first],
            services: [],
            withIncome: false,
          ),
        ),
      );
    });
  });

  group('electrical consumption readings', () {
    test('charging-only intervals, weighted, unmetered charges included', () {
      final r = buildRefuelingReport(
        dataset(
          fuelLogs: [
            fill(
              1,
              date: '2026-01-01',
              odometer: 1000,
              liters: 0,
              chargingKwh: 20,
            ),
            fill(2, date: '2026-01-02', odometer: 1100, liters: 10),
            fill(3, date: '2026-01-03', liters: 0, chargingKwh: 10),
            fill(
              4,
              date: '2026-01-04',
              odometer: 1200,
              liters: 0,
              chargingKwh: 30,
            ),
            fill(5, odometer: 1600, liters: 0, chargingKwh: 40),
          ],
        ),
      );
      expect(
        w(r, 'avgElectricConsumption').value,
        closeTo(80 / 600 * 100, 1e-2),
      );
      expect(w(r, 'lastElectricConsumption').value, 10);
      expect(w(r, 'bestElectricConsumption').value, 10);
      expect(w(r, 'worstElectricConsumption').value, 20);
    });
    test('unknown for a single charge', () {
      final r = buildRefuelingReport(
        dataset(fuelLogs: [fill(1, odometer: 100, liters: 0, chargingKwh: 20)]),
      );
      expect(w(r, 'avgElectricConsumption').value, isNull);
    });
  });
}
