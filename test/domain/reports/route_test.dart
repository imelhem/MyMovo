// Port of legacy-rn/test/unit/reports/route.test.ts.
import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/logs/routes.dart';
import 'package:mymovo/domain/reports/route.dart';
import 'package:mymovo/domain/reports/types.dart';

import 'fixtures.dart';

/// Legacy's route fixture: a trip started 2026-01-05 with no money.
Route rt(
  int id, {
  int vehicleId = 1,
  RouteType routeType = RouteType.trip,
  String? startDate = '2026-01-05',
  String? endDate,
  num? startOdometer,
  num? endOdometer,
  num distance = 0,
  num income = 0,
  num driverPay = 0,
  int? driverId,
  String createdAt = '2026-01-05 08:00:00',
}) => route(
  id: id,
  vehicleId: vehicleId,
  routeType: routeType,
  startDate: startDate,
  endDate: endDate,
  startOdometer: startOdometer,
  endOdometer: endOdometer,
  distance: distance,
  income: income,
  driverPay: driverPay,
  driverId: driverId,
  createdAt: createdAt,
);

// Legacy's other fixtures: fuel 70, expense 100, service 50.
final fuel70 = fuel(id: 1, cost: 70);
final expense100 = expense(id: 1, amount: 100);
final service50 = service(id: 1, totalCost: 50);

List<BarPoint> bar(ReportResult r, String key, [int i = 0]) =>
    (r.chart(key) as BarChartSpec).series[i].points;
List<Slice> donut(ReportResult r, String key) =>
    (r.chart(key) as DonutChartSpec).slices;
double total(Iterable<({String label, double value})> s) =>
    s.fold(0, (a, b) => a + b.value);

UnitBreakdown km(double v) =>
    UnitBreakdown(unit: OdometerUnit.km, value: v, vehicleCount: 1);
UnitBreakdown hours(double v) =>
    UnitBreakdown(unit: OdometerUnit.hours, value: v, vehicleCount: 1);

void main() {
  group('empty dataset', () {
    final result = buildRouteReport(dataset(allBounds: true));
    test('no data; documented widgets and charts', () {
      for (final x in result.widgets) {
        expect(x.value, isNull, reason: x.key);
      }
      expect(
        [for (final x in result.widgets) x.key],
        [
          'routeDistanceTotal',
          'routeCount',
          'avgDistancePerRoute',
          'routeIncomeTotal',
          'routeDriverPayTotal',
          'routeNetTotal',
          'routeIncomePerDistance',
          'routeCostPerDistance',
        ],
      );
      expect(
        [for (final c in result.charts) c.key],
        [
          'monthlyRouteDistance',
          'monthlyRouteIncomeVsPay',
          'driverContribution',
          'routeTypeDistribution',
        ],
      );
    });
    test('every chart empty', () {
      for (final key in ['monthlyRouteDistance', 'monthlyRouteIncomeVsPay']) {
        final c = result.chart(key) as BarChartSpec;
        expect(c.series.every((s) => s.points.isEmpty), isTrue, reason: key);
      }
      expect(bar(result, 'driverContribution'), isEmpty);
      expect(donut(result, 'routeTypeDistribution'), isEmpty);
    });
  });

  group('mixed dataset', () {
    final result = buildRouteReport(
      dataset(
        routes: [
          rt(1, distance: 300, income: 400, driverPay: 100, driverId: 1),
          rt(
            2,
            startDate: '2026-02-10',
            routeType: RouteType.freight,
            startOdometer: 1200,
            endOdometer: 1700,
            income: 500,
            driverPay: 200,
            driverId: 2,
            createdAt: '2026-02-10 08:00:00',
          ),
        ],
        fuelLogs: [fuel70],
        expenses: [expense100],
        services: [service50],
      ),
    );
    test('typed distance and odometer fallback sum together', () {
      expect(w(result, 'routeDistanceTotal').value, 800);
      expect(w(result, 'routeCount').value, 2);
      expect(w(result, 'avgDistancePerRoute').value, 400);
    });
    test('money with routeNet semantics', () {
      expect(w(result, 'routeIncomeTotal').value, 900);
      expect(w(result, 'routeDriverPayTotal').value, 300);
      expect(w(result, 'routeNetTotal').value, 600);
    });
    test('income and operating cost per distance', () {
      final income = w(result, 'routeIncomePerDistance');
      expect(income.value, closeTo(900 / 800, 1e-10));
      expect(income.kind, MetricKind.pricePerDistance);
      final cost = w(result, 'routeCostPerDistance');
      expect(cost.value, closeTo(220 / 800, 1e-10));
      expect(cost.kind, MetricKind.pricePerDistance);
    });
    test('no byUnit for one vehicle', () {
      expect(w(result, 'routeDistanceTotal').byUnit, isNull);
      expect(w(result, 'routeIncomePerDistance').byUnit, isNull);
    });
    test('monthly charts by effective date', () {
      final c = result.chart('monthlyRouteDistance') as BarChartSpec;
      expect(c.series[0].nameKey, 'reports.series.routeDistance');
      expect(c.series[0].points, [
        (label: '2026-01', value: 300.0),
        (label: '2026-02', value: 500.0),
        (label: '2026-03', value: 0.0),
      ]);
      final pay = result.chart('monthlyRouteIncomeVsPay') as BarChartSpec;
      expect(
        [for (final s in pay.series) s.nameKey],
        ['reports.series.routeIncome', 'reports.series.driverPay'],
      );
      expect([for (final p in pay.series[0].points) p.value], [400, 500, 0]);
      expect([for (final p in pay.series[1].points) p.value], [100, 200, 0]);
    });
    test('drivers ranked by income, labelled by id', () {
      expect(bar(result, 'driverContribution'), [
        (label: '2', value: 500.0),
        (label: '1', value: 400.0),
      ]);
    });
    test('route-type donut sums to the income total', () {
      final s = donut(result, 'routeTypeDistribution');
      expect(s, [
        (label: 'reports.slices.freight', value: 500.0),
        (label: 'reports.slices.trip', value: 400.0),
      ]);
      expect(total(s), w(result, 'routeIncomeTotal').value);
    });
  });

  group('distance precedence', () {
    test('typed distance wins over the odometer pair', () {
      final r = buildRouteReport(
        dataset(
          routes: [
            rt(1, distance: 300, startOdometer: 1200, endOdometer: 1700),
          ],
        ),
      );
      expect(w(r, 'routeDistanceTotal').value, 300);
    });
    test('odometer pair when the distance is blank', () {
      final r = buildRouteReport(
        dataset(routes: [rt(1, startOdometer: 1200, endOdometer: 1700)]),
      );
      expect(w(r, 'routeDistanceTotal').value, 500);
    });
    test('ignores a pair that moved backwards or stood still', () {
      final r = buildRouteReport(
        dataset(
          routes: [
            rt(1, distance: 300),
            rt(2, startOdometer: 1700, endOdometer: 1200),
            rt(3, startOdometer: 900, endOdometer: 900),
          ],
        ),
      );
      expect(w(r, 'routeDistanceTotal').value, 300);
      expect(w(r, 'routeCount').value, 3);
      expect(w(r, 'avgDistancePerRoute').value, 100);
    });
    test('no distance when no route carries one', () {
      final r = buildRouteReport(
        dataset(
          routes: [rt(1, income: 400), rt(2, income: 100)],
          fuelLogs: [fuel70],
        ),
      );
      expect(w(r, 'routeCount').value, 2);
      expect(w(r, 'routeIncomeTotal').value, 500);
      for (final key in [
        'routeDistanceTotal',
        'avgDistancePerRoute',
        'routeIncomePerDistance',
        'routeCostPerDistance',
      ]) {
        expect(w(r, key).value, isNull, reason: key);
      }
      expect(
        [for (final p in bar(r, 'monthlyRouteDistance')) p.value],
        [0, 0, 0],
      );
    });
    test('dated by startDate, then endDate, then createdAt', () {
      final r = buildRouteReport(
        dataset(
          routes: [
            rt(1, startDate: '2026-03-02', endDate: '2026-03-05', distance: 10),
            rt(
              2,
              startDate: null,
              endDate: '2026-02-11',
              distance: 20,
              createdAt: '2026-01-02 08:00:00',
            ),
            rt(
              3,
              startDate: null,
              distance: 30,
              createdAt: '2026-01-09 08:00:00',
            ),
          ],
        ),
      );
      expect(bar(r, 'monthlyRouteDistance'), [
        (label: '2026-01', value: 30.0),
        (label: '2026-02', value: 20.0),
        (label: '2026-03', value: 10.0),
      ]);
    });
  });

  test('unbounded: totals kept, months from the data', () {
    final r = buildRouteReport(
      dataset(
        allBounds: true,
        routes: [
          rt(1, distance: 300, income: 400, driverPay: 100),
          rt(
            2,
            startDate: '2026-02-10',
            distance: 100,
            income: 200,
            createdAt: '2026-02-10 08:00:00',
          ),
        ],
      ),
    );
    expect(w(r, 'routeDistanceTotal').value, 400);
    expect(w(r, 'routeIncomeTotal').value, 600);
    expect(bar(r, 'monthlyRouteDistance'), [
      (label: '2026-01', value: 300.0),
      (label: '2026-02', value: 100.0),
    ]);
  });

  group('all vehicles across units', () {
    final result = buildRouteReport(
      dataset(
        scope: const VehicleScope.all(),
        vehicles: [
          vehicle(1, name: 'Vito'),
          vehicle(2, name: 'Generator', unit: OdometerUnit.hours),
        ],
        routes: [
          rt(1, distance: 300, income: 400, driverPay: 100),
          rt(
            2,
            vehicleId: 2,
            routeType: RouteType.freight,
            distance: 50,
            income: 100,
          ),
        ],
        fuelLogs: [fuel70],
        expenses: [expense100],
      ),
    );
    test('per-unit distance, rates and averages; nothing blended', () {
      final expected = {
        'routeDistanceTotal': [km(300), hours(50)],
        'routeIncomePerDistance': [km(500 / 300), hours(500 / 50)],
        'routeCostPerDistance': [km(170 / 300), hours(170 / 50)],
        'avgDistancePerRoute': [km(300), hours(50)],
      };
      for (final MapEntry(:key, :value) in expected.entries) {
        expect(w(result, key).value, isNull, reason: key);
        expect(w(result, key).byUnit, value, reason: key);
      }
    });
    test('money sums across units without a breakdown', () {
      expect(w(result, 'routeIncomeTotal').value, 500);
      expect(w(result, 'routeDriverPayTotal').value, 100);
      expect(w(result, 'routeNetTotal').value, 400);
      expect(w(result, 'routeCount').value, 2);
      expect(w(result, 'routeIncomeTotal').byUnit, isNull);
    });
  });

  group('driver attribution', () {
    test('a route without a driver goes under the fallback label', () {
      final r = buildRouteReport(
        dataset(routes: [rt(1, income: 400, driverId: 1), rt(2, income: 100)]),
      );
      final points = bar(r, 'driverContribution');
      expect(points, [
        (label: '1', value: 400.0),
        (label: unattributedDriver, value: 100.0),
      ]);
      expect(total(points), w(r, 'routeIncomeTotal').value);
    });
    test('the ranking caps at six bars', () {
      final r = buildRouteReport(
        dataset(
          routes: [
            for (var i = 0; i < 8; i++)
              rt(i + 1, income: (i + 1) * 10, driverId: i + 1),
          ],
        ),
      );
      final points = bar(r, 'driverContribution');
      expect(points, hasLength(6));
      expect(points.first, (label: '8', value: 80.0));
    });
  });

  group('boundary cases', () {
    test('a recorded zero is a real zero', () {
      final r = buildRouteReport(dataset(routes: [rt(1)]));
      expect(w(r, 'routeIncomeTotal').value, 0);
      expect(w(r, 'routeDriverPayTotal').value, 0);
      expect(w(r, 'routeNetTotal').value, 0);
      expect(w(r, 'routeDistanceTotal').value, isNull);
      expect(donut(r, 'routeTypeDistribution'), isEmpty);
    });
    test('no net without routes, costs notwithstanding', () {
      final r = buildRouteReport(
        dataset(expenses: [expense(id: 1, amount: 220)]),
      );
      expect(w(r, 'routeNetTotal').value, isNull);
      expect(w(r, 'routeIncomeTotal').value, isNull);
      expect(w(r, 'routeCostPerDistance').value, isNull);
    });
    test('driver pay stays out of the operating cost rate', () {
      final r = buildRouteReport(
        dataset(
          routes: [rt(1, distance: 100, income: 200, driverPay: 100)],
          fuelLogs: [fuel70],
        ),
      );
      expect(w(r, 'routeNetTotal').value, 100);
      expect(w(r, 'routeCostPerDistance').value, closeTo(70 / 100, 1e-10));
    });
  });
}
