// Port of legacy-rn/test/unit/reports/general.test.ts.
import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/domain/reports/general.dart';
import 'package:mymovo/domain/reports/types.dart';

import 'fixtures.dart';

// Legacy fixture defaults.
final f1 = fuel(id: 1, date: '2026-01-05', odometer: 1000, cost: 70);
final e1 = expense(id: 1, date: '2026-01-06', amount: 100);
final s1 = service(id: 1, date: '2026-01-07', totalCost: 50);
final i1 = income(id: 1, date: '2026-01-10', amount: 300);

void main() {
  group('empty dataset', () {
    final result = buildGeneralReport(dataset(allBounds: true));
    test('no data rather than zero for every widget', () {
      for (final x in result.widgets) {
        expect(x.value, isNull, reason: x.key);
      }
    });
    test('six widgets and four charts in order', () {
      expect(
        [for (final x in result.widgets) x.key],
        [
          'balance',
          'incomeTotal',
          'expenseTotal',
          'costTotal',
          'distanceTotal',
          'avgCostPerDistance',
        ],
      );
      expect(
        [for (final c in result.charts) c.key],
        [
          'incomeVsExpense',
          'costDistribution',
          'monthlyCostTrend',
          'odometerTrend',
        ],
      );
    });
    test('every chart is empty', () {
      final bar = result.chart('incomeVsExpense') as BarChartSpec;
      expect(bar.series.every((s) => s.points.isEmpty), isTrue);
      expect((result.chart('costDistribution') as DonutChartSpec).slices, []);
      expect((result.chart('odometerTrend') as LineChartSpec).points, []);
    });
  });

  group('mixed dataset', () {
    final result = buildGeneralReport(
      dataset(
        fuelLogs: [f1],
        expenses: [e1],
        services: [s1],
        incomes: [i1],
        readings: [
          reading(id: 1, date: '2026-01-01', odometer: 1000),
          reading(id: 2, date: '2026-02-01', odometer: 1450),
        ],
      ),
    );
    test('sums the disjoint cost buckets', () {
      expect(w(result, 'expenseTotal').value, 100);
      expect(w(result, 'costTotal').value, 220);
      expect(w(result, 'incomeTotal').value, 300);
      expect(w(result, 'balance').value, 80);
    });
    test('distance from consecutive odometer readings', () {
      expect(w(result, 'distanceTotal').value, 450);
    });
    test('cost per distance', () {
      final x = w(result, 'avgCostPerDistance');
      expect(x.value, closeTo(220 / 450, 1e-10));
      expect(x.kind, MetricKind.pricePerDistance);
    });
    test('no byUnit for a single vehicle', () {
      expect(w(result, 'distanceTotal').byUnit, isNull);
    });
    test('income and cost per month', () {
      final chart = result.chart('incomeVsExpense') as BarChartSpec;
      expect(
        [for (final s in chart.series) s.nameKey],
        ['reports.series.income', 'reports.series.cost'],
      );
      expect(
        [for (final p in chart.series[0].points) p.label],
        ['2026-01', '2026-02', '2026-03'],
      );
      expect([for (final p in chart.series[0].points) p.value], [300, 0, 0]);
      expect([for (final p in chart.series[1].points) p.value], [220, 0, 0]);
    });
    test('donut across fuel, expense and service', () {
      expect((result.chart('costDistribution') as DonutChartSpec).slices, [
        (label: 'reports.slices.fuel', value: 70.0),
        (label: 'reports.slices.expense', value: 100.0),
        (label: 'reports.slices.service', value: 50.0),
      ]);
    });
  });

  group('all vehicles across units', () {
    final result = buildGeneralReport(
      dataset(
        scope: const VehicleScope.all(),
        vehicles: [
          vehicle(1, name: 'Vito'),
          vehicle(2, name: 'Generator', unit: OdometerUnit.hours),
        ],
        fuelLogs: [f1],
        expenses: [e1],
        readings: [
          reading(id: 1, vehicleId: 1, date: '2026-01-01', odometer: 1000),
          reading(id: 2, vehicleId: 1, date: '2026-02-01', odometer: 1450),
          reading(id: 3, vehicleId: 2, date: '2026-01-01', odometer: 10),
          reading(id: 4, vehicleId: 2, date: '2026-02-01', odometer: 50),
        ],
      ),
    );
    test('no blended distance across km and hours', () {
      final x = w(result, 'distanceTotal');
      expect(x.value, isNull);
      expect(x.byUnit, const [
        UnitBreakdown(unit: OdometerUnit.km, value: 450, vehicleCount: 1),
        UnitBreakdown(unit: OdometerUnit.hours, value: 40, vehicleCount: 1),
      ]);
    });
    test('per-unit cost per distance', () {
      final x = w(result, 'avgCostPerDistance');
      expect(x.value, isNull);
      expect(x.byUnit, [
        UnitBreakdown(unit: OdometerUnit.km, value: 170 / 450, vehicleCount: 1),
        UnitBreakdown(
          unit: OdometerUnit.hours,
          value: 170 / 40,
          vehicleCount: 1,
        ),
      ]);
    });
    test('no odometer line for several vehicles', () {
      expect((result.chart('odometerTrend') as LineChartSpec).points, []);
    });
  });

  group('boundary cases', () {
    test('ignores an odometer that moved backwards', () {
      final r = buildGeneralReport(
        dataset(
          readings: [
            reading(id: 1, date: '2026-01-01', odometer: 1000),
            reading(id: 2, date: '2026-01-10', odometer: 1450),
            reading(id: 3, date: '2026-02-01', odometer: 1200),
            reading(id: 4, date: '2026-02-10', odometer: 1250),
          ],
        ),
      );
      expect(w(r, 'distanceTotal').value, 500);
    });
    test('net balance when only costs exist', () {
      final r = buildGeneralReport(dataset(expenses: [e1]));
      expect(w(r, 'balance').value, -100);
      expect(w(r, 'costTotal').value, 100);
    });
    test('a recorded zero is a real zero', () {
      final r = buildGeneralReport(
        dataset(expenses: [expense(id: 1, amount: 0)]),
      );
      expect(w(r, 'expenseTotal').value, 0);
      expect(w(r, 'costTotal').value, 0);
      expect(w(r, 'balance').value, 0);
    });
    test('null cost per distance when nothing moved', () {
      final r = buildGeneralReport(
        dataset(
          expenses: [e1],
          readings: [reading(id: 1, date: '2026-01-01')],
        ),
      );
      expect(w(r, 'distanceTotal').value, isNull);
      expect(w(r, 'avgCostPerDistance').value, isNull);
    });
  });
}
