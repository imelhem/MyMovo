// Port of legacy-rn/test/unit/reports/income.test.ts.
import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/logs/incomes.dart';
import 'package:mymovo/domain/reports/income.dart';
import 'package:mymovo/domain/reports/types.dart';

import 'fixtures.dart';

/// Legacy's income fixture: 2026-01-10, 'Courier', 300.
Income inc({
  required int id,
  int vehicleId = 1,
  String date = '2026-01-10',
  String source = 'Courier',
  num amount = 300,
  int? routeId,
  int? driverId,
}) => income(
  id: id,
  vehicleId: vehicleId,
  date: date,
  source: source,
  amount: amount,
  routeId: routeId,
  driverId: driverId,
);

List<BarPoint> bar(ReportResult r, String key, [int i = 0]) =>
    (r.chart(key) as BarChartSpec).series[i].points;
List<Slice> donut(ReportResult r, String key) =>
    (r.chart(key) as DonutChartSpec).slices;

void main() {
  group('empty dataset', () {
    final result = buildIncomeReport(dataset(allBounds: true));
    test('no data; documented widgets and charts', () {
      for (final x in result.widgets) {
        expect(x.value, isNull, reason: x.key);
      }
      expect(
        [for (final x in result.widgets) x.key],
        ['incomeTotal', 'incomePerDay', 'incomePerTrip', 'netAfterCosts'],
      );
      expect(
        [for (final c in result.charts) c.key],
        [
          'monthlyIncomeTrend',
          'incomeByCategory',
          'driverIncome',
          'tripEconomics',
        ],
      );
    });
    test('every chart empty', () {
      expect(bar(result, 'monthlyIncomeTrend'), isEmpty);
      expect(donut(result, 'incomeByCategory'), isEmpty);
      for (final key in ['driverIncome', 'tripEconomics']) {
        final chart = result.chart(key) as BarChartSpec;
        expect(chart.series.every((s) => s.points.isEmpty), isTrue);
      }
    });
  });

  group('mixed dataset', () {
    final result = buildIncomeReport(
      dataset(
        incomes: [
          inc(id: 1, amount: 400),
          inc(id: 2, date: '2026-02-10', amount: 200),
          inc(id: 3, date: '2026-02-20', source: 'Charter', amount: 500),
        ],
      ),
    );
    test('total and per day', () {
      expect(w(result, 'incomeTotal').value, 1100);
      expect(w(result, 'incomeTotal').kind, MetricKind.money);
      expect(w(result, 'incomePerDay').value, closeTo(1100 / 90, 1e-10));
    });
    test('monthly trend and source donut', () {
      expect(bar(result, 'monthlyIncomeTrend'), [
        (label: '2026-01', value: 400.0),
        (label: '2026-02', value: 700.0),
        (label: '2026-03', value: 0.0),
      ]);
      final s = donut(result, 'incomeByCategory');
      expect(s, [
        (label: 'Courier', value: 600.0),
        (label: 'Charter', value: 500.0),
      ]);
      expect(s.fold<double>(0, (a, b) => a + b.value), 1100);
    });
  });

  group('unbounded', () {
    test('no per-day average', () {
      final r = buildIncomeReport(
        dataset(allBounds: true, incomes: [inc(id: 1, amount: 1100)]),
      );
      expect(w(r, 'incomeTotal').value, 1100);
      expect(w(r, 'incomePerDay').value, isNull);
    });
    test('months come from the data', () {
      final r = buildIncomeReport(
        dataset(
          allBounds: true,
          incomes: [
            inc(id: 1),
            inc(id: 2, date: '2026-02-20', source: 'Charter'),
          ],
        ),
      );
      expect(bar(r, 'monthlyIncomeTrend'), [
        (label: '2026-01', value: 300.0),
        (label: '2026-02', value: 300.0),
      ]);
    });
  });

  group('boundary cases', () {
    test('a recorded zero is a real zero', () {
      final r = buildIncomeReport(dataset(incomes: [inc(id: 1, amount: 0)]));
      expect(w(r, 'incomeTotal').value, 0);
      expect(w(r, 'incomePerDay').value, 0);
      expect(donut(r, 'incomeByCategory'), isEmpty);
    });
    test('skips a blank source', () {
      final r = buildIncomeReport(
        dataset(
          incomes: [
            inc(id: 1, source: '  ', amount: 75),
            inc(id: 2, amount: 25),
          ],
        ),
      );
      expect(donut(r, 'incomeByCategory'), [(label: 'Courier', value: 25.0)]);
      expect(w(r, 'incomeTotal').value, 100);
    });
    test('ALL income over the count of trip-attached earnings', () {
      final r = buildIncomeReport(
        dataset(
          incomes: [
            inc(id: 1, amount: 400, routeId: 7, driverId: 1),
            inc(id: 2, date: '2026-02-10', amount: 200, routeId: 8),
            inc(id: 3, date: '2026-02-20', source: 'Charter', amount: 500),
          ],
        ),
      );
      expect(w(r, 'incomePerTrip').value, 550);
      expect(w(r, 'incomePerTrip').kind, MetricKind.money);
    });
    test('no per-trip figure without a route-attached earning', () {
      final r = buildIncomeReport(
        dataset(
          incomes: [
            inc(id: 1, amount: 400),
            inc(id: 2, amount: 700, source: 'Charter'),
          ],
        ),
      );
      expect(w(r, 'incomeTotal').value, 1100);
      expect(w(r, 'incomePerTrip').value, isNull);
    });
    test('nets costs and driver pay', () {
      final r = buildIncomeReport(
        dataset(
          incomes: [inc(id: 1, amount: 1100)],
          fuelLogs: [fuel(id: 1, cost: 50)],
          expenses: [expense(id: 1, amount: 100)],
          services: [service(id: 1, totalCost: 200)],
          routes: [route(id: 1, driverPay: 300)],
        ),
      );
      expect(w(r, 'netAfterCosts').value, 450);
    });
    test('never clamps a negative net', () {
      final r = buildIncomeReport(
        dataset(
          incomes: [inc(id: 1, amount: 100)],
          services: [service(id: 1, totalCost: 900)],
        ),
      );
      expect(w(r, 'netAfterCosts').value, -800);
    });
    test('no net without income', () {
      final r = buildIncomeReport(
        dataset(services: [service(id: 1, totalCost: 500)]),
      );
      expect(w(r, 'netAfterCosts').value, isNull);
    });
    test('driver bars by name, largest first', () {
      final r = buildIncomeReport(
        dataset(
          drivers: [driver(1, 'Ana'), driver(2, 'Bela')],
          incomes: [
            inc(id: 1, amount: 400, driverId: 1),
            inc(id: 2, date: '2026-02-10', amount: 200, driverId: 2),
            inc(id: 3, date: '2026-02-20', amount: 500, driverId: 1),
          ],
        ),
      );
      final chart = r.chart('driverIncome') as BarChartSpec;
      expect(chart.series[0].nameKey, 'reports.series.income');
      expect(chart.series[0].points, [
        (label: 'Ana', value: 900.0),
        (label: 'Bela', value: 200.0),
      ]);
    });
    test('an unmatched driver id is an unnamed bar; the total sums', () {
      final r = buildIncomeReport(
        dataset(
          drivers: [driver(1, 'Ana')],
          incomes: [
            inc(id: 1, amount: 400, driverId: 1),
            inc(id: 2, date: '2026-02-10', amount: 300, driverId: 99),
          ],
        ),
      );
      final points = bar(r, 'driverIncome');
      expect(points, [
        (label: 'Ana', value: 400.0),
        (label: '—', value: 300.0),
      ]);
      expect(
        points.fold<double>(0, (a, b) => a + b.value),
        w(r, 'incomeTotal').value,
      );
    });
    test('unattributed earnings stay out of the driver bars', () {
      final r = buildIncomeReport(
        dataset(
          drivers: [driver(1, 'Ana')],
          incomes: [
            inc(id: 1, amount: 400, driverId: 1),
            inc(id: 2, date: '2026-02-10', amount: 300, source: 'Charter'),
          ],
        ),
      );
      expect(bar(r, 'driverIncome'), [(label: 'Ana', value: 400.0)]);
    });
    test('trip economics: route income against driver pay by month', () {
      final r = buildIncomeReport(
        dataset(
          routes: [
            route(id: 1, startDate: '2026-01-05', income: 400, driverPay: 100),
            route(
              id: 2,
              startDate: null,
              endDate: '2026-02-18',
              income: 250,
              driverPay: 60,
            ),
          ],
        ),
      );
      final chart = r.chart('tripEconomics') as BarChartSpec;
      expect(
        [for (final s in chart.series) s.nameKey],
        ['reports.series.routeIncome', 'reports.series.driverPay'],
      );
      expect(chart.series[0].points, [
        (label: '2026-01', value: 400.0),
        (label: '2026-02', value: 250.0),
        (label: '2026-03', value: 0.0),
      ]);
      expect(chart.series[1].points, [
        (label: '2026-01', value: 100.0),
        (label: '2026-02', value: 60.0),
        (label: '2026-03', value: 0.0),
      ]);
    });
    test('a route with only createdAt is dated by it', () {
      final r = buildIncomeReport(
        dataset(
          routes: [
            route(
              id: 1,
              startDate: null,
              createdAt: '2026-02-02 09:00:00',
              income: 90,
            ),
          ],
        ),
      );
      expect(bar(r, 'tripEconomics')[1], (label: '2026-02', value: 90.0));
    });
    test('fleet-wide income is not split by unit', () {
      final r = buildIncomeReport(
        dataset(
          scope: const VehicleScope.all(),
          vehicles: [
            vehicle(1, name: 'Vito'),
            vehicle(2, name: 'Generator', unit: OdometerUnit.hours),
          ],
          incomes: [
            inc(id: 1, vehicleId: 1, amount: 400),
            inc(id: 2, vehicleId: 2, source: 'Hire', amount: 150),
          ],
        ),
      );
      expect(w(r, 'incomeTotal').value, 550);
      expect(w(r, 'incomePerDay').value, closeTo(550 / 90, 1e-10));
    });
  });
}
