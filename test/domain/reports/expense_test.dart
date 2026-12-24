// Port of legacy-rn/test/unit/reports/expense.test.ts.
import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/logs/expenses.dart';
import 'package:mymovo/domain/reports/expense.dart';
import 'package:mymovo/domain/reports/types.dart';

import 'fixtures.dart';

/// Legacy's expense fixture: 'Insurance', 2026-01-06, 100. `categories`
/// stands for legacy's list (the Dart record derives it from line items).
Expense exp({
  required int id,
  int vehicleId = 1,
  String date = '2026-01-06',
  String category = 'Insurance',
  List<String>? categories,
  num amount = 100,
}) => expense(
  id: id,
  vehicleId: vehicleId,
  date: date,
  category: category,
  amount: amount,
  items: [
    for (final c in categories ?? [category]) (category: c, amount: 0),
  ],
);

List<BarPoint> bar(ReportResult r, String key) =>
    (r.chart(key) as BarChartSpec).series[0].points;
List<Slice> donut(ReportResult r, String key) =>
    (r.chart(key) as DonutChartSpec).slices;

final twoReadings = [
  reading(id: 1, date: '2026-01-01', odometer: 1000),
  reading(id: 2, date: '2026-02-01', odometer: 1450),
];

void main() {
  group('empty dataset', () {
    final result = buildExpenseReport(dataset(allBounds: true));
    test('no data for every widget; documented keys', () {
      for (final x in result.widgets) {
        expect(x.value, isNull, reason: x.key);
      }
      expect(
        [for (final x in result.widgets) x.key],
        ['expenseTotal', 'expensePerDay', 'expensePerKm'],
      );
      expect(
        [for (final c in result.charts) c.key],
        ['monthlyExpenseTrend', 'expenseByCategory', 'topExpenseCategories'],
      );
    });
    test('every chart empty', () {
      expect(bar(result, 'monthlyExpenseTrend'), isEmpty);
      expect(donut(result, 'expenseByCategory'), isEmpty);
      expect(bar(result, 'topExpenseCategories'), isEmpty);
    });
  });

  group('mixed dataset', () {
    final result = buildExpenseReport(
      dataset(
        expenses: [
          exp(id: 1, amount: 150),
          exp(id: 2, date: '2026-02-14', category: 'Repair', amount: 100),
        ],
        readings: twoReadings,
      ),
    );
    test('total, per day, per km', () {
      expect(w(result, 'expenseTotal').value, 250);
      expect(w(result, 'expenseTotal').kind, MetricKind.money);
      expect(w(result, 'expensePerDay').value, closeTo(250 / 90, 1e-10));
      final perKm = w(result, 'expensePerKm');
      expect(perKm.value, closeTo(250 / 450, 1e-10));
      expect(perKm.kind, MetricKind.pricePerDistance);
      expect(perKm.byUnit, isNull);
    });
    test('monthly trend, donut and ranked bars', () {
      expect(bar(result, 'monthlyExpenseTrend'), [
        (label: '2026-01', value: 150.0),
        (label: '2026-02', value: 100.0),
        (label: '2026-03', value: 0.0),
      ]);
      const ranked = [
        (label: 'Insurance', value: 150.0),
        (label: 'Repair', value: 100.0),
      ];
      expect(donut(result, 'expenseByCategory'), ranked);
      expect(bar(result, 'topExpenseCategories'), ranked);
    });
    test('fuel and service stay out of the expense total', () {
      final r = buildExpenseReport(
        dataset(
          expenses: [exp(id: 1)],
          fuelLogs: [fuel(id: 1, cost: 70)],
          services: [service(id: 1, totalCost: 50)],
        ),
      );
      expect(w(r, 'expenseTotal').value, 100);
    });
  });

  group('unbounded', () {
    test('no per-day average', () {
      final r = buildExpenseReport(
        dataset(allBounds: true, expenses: [exp(id: 1, amount: 250)]),
      );
      expect(w(r, 'expenseTotal').value, 250);
      expect(w(r, 'expensePerDay').value, isNull);
      expect(w(r, 'expensePerKm').value, isNull);
    });
    test('months come from the data', () {
      final r = buildExpenseReport(
        dataset(
          allBounds: true,
          expenses: [
            exp(id: 1),
            exp(id: 2, date: '2026-02-14'),
          ],
        ),
      );
      expect(bar(r, 'monthlyExpenseTrend'), [
        (label: '2026-01', value: 100.0),
        (label: '2026-02', value: 100.0),
      ]);
    });
  });

  group('all vehicles across units', () {
    final result = buildExpenseReport(
      dataset(
        scope: const VehicleScope.all(),
        vehicles: [
          vehicle(1, name: 'Vito'),
          vehicle(2, name: 'Generator', unit: OdometerUnit.hours),
        ],
        expenses: [
          exp(id: 1, vehicleId: 1, amount: 100),
          exp(id: 2, vehicleId: 2, amount: 40),
        ],
        readings: [
          reading(id: 1, vehicleId: 1, date: '2026-01-01', odometer: 1000),
          reading(id: 2, vehicleId: 1, date: '2026-02-01', odometer: 1450),
          reading(id: 3, vehicleId: 2, date: '2026-01-01', odometer: 10),
          reading(id: 4, vehicleId: 2, date: '2026-02-01', odometer: 50),
        ],
      ),
    );
    test('no blended per-km rate', () {
      final x = w(result, 'expensePerKm');
      expect(x.value, isNull);
      expect(x.byUnit, [
        UnitBreakdown(unit: OdometerUnit.km, value: 140 / 450, vehicleCount: 1),
        UnitBreakdown(
          unit: OdometerUnit.hours,
          value: 140 / 40,
          vehicleCount: 1,
        ),
      ]);
    });
    test('one fleet-wide money total', () {
      expect(w(result, 'expenseTotal').value, 140);
      expect(w(result, 'expensePerDay').value, closeTo(140 / 90, 1e-10));
    });
  });

  group('category attribution', () {
    test('the amount goes to the primary category only', () {
      final r = buildExpenseReport(
        dataset(
          expenses: [
            exp(
              id: 1,
              category: 'Tyres',
              categories: ['Tyres', 'Alignment'],
              amount: 400,
            ),
          ],
        ),
      );
      expect(donut(r, 'expenseByCategory'), [(label: 'Tyres', value: 400.0)]);
      expect(w(r, 'expenseTotal').value, 400);
    });
    test('falls back to the first listed category', () {
      final r = buildExpenseReport(
        dataset(
          expenses: [
            exp(
              id: 1,
              category: '   ',
              categories: ['Wash', 'Wax'],
              amount: 60,
            ),
          ],
        ),
      );
      expect(donut(r, 'expenseByCategory'), [(label: 'Wash', value: 60.0)]);
    });
    test('skips a row without any category', () {
      final r = buildExpenseReport(
        dataset(
          expenses: [
            exp(id: 1, category: '', categories: [], amount: 75),
            exp(id: 2, category: 'Tolls', amount: 25),
          ],
        ),
      );
      expect(donut(r, 'expenseByCategory'), [(label: 'Tolls', value: 25.0)]);
      expect(w(r, 'expenseTotal').value, 100);
    });
  });

  group('boundary cases', () {
    test('a recorded zero is a real zero', () {
      final r = buildExpenseReport(dataset(expenses: [exp(id: 1, amount: 0)]));
      expect(w(r, 'expenseTotal').value, 0);
      expect(w(r, 'expensePerDay').value, 0);
    });
    test('null per-km rate when nothing moved', () {
      final r = buildExpenseReport(
        dataset(
          expenses: [exp(id: 1)],
          readings: [reading(id: 1, date: '2026-01-01')],
        ),
      );
      expect(w(r, 'expensePerKm').value, isNull);
    });
    test('ignores an odometer that moved backwards', () {
      final r = buildExpenseReport(
        dataset(
          expenses: [exp(id: 1)],
          readings: [
            reading(id: 1, date: '2026-01-01', odometer: 1000),
            reading(id: 2, date: '2026-01-10', odometer: 1450),
            reading(id: 3, date: '2026-02-01', odometer: 1200),
            reading(id: 4, date: '2026-02-10', odometer: 1250),
          ],
        ),
      );
      expect(w(r, 'expensePerKm').value, closeTo(100 / 500, 1e-10));
    });
    test('ranked chart caps at six; the donut keeps all', () {
      final r = buildExpenseReport(
        dataset(
          expenses: [
            for (var i = 0; i < 8; i++)
              exp(
                id: i + 1,
                category: 'Category ${i + 1}',
                amount: (i + 1) * 10,
              ),
          ],
        ),
      );
      final top = bar(r, 'topExpenseCategories');
      expect(top, hasLength(6));
      expect(top.first, (label: 'Category 8', value: 80.0));
      expect(donut(r, 'expenseByCategory'), hasLength(8));
    });
  });
}
