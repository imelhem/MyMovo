// Port of legacy-rn/test/integration/db/fleet.test.ts, plus the driver
// rollup and monthly totals.
import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/db/open_database.dart';
import 'package:mymovo/data/fleet/fleet.dart';

void main() {
  late AppDatabase db;

  setUp(() async {
    db = openMemoryDatabase();
    await db.customStatement(
      "INSERT INTO vehicles (make, model) VALUES ('Toyota', 'Corolla')",
    );
    for (final date in ['2026-09-01', '2026-10-10']) {
      await db.customStatement(
        'INSERT INTO fuel_logs (vehicle_id, date, liters, cost) '
        "VALUES (1, '$date', 20, 30)",
      );
      await db.customStatement(
        'INSERT INTO expenses (vehicle_id, date, category, amount) '
        "VALUES (1, '$date', 'Other', 40)",
      );
      await db.customStatement(
        'INSERT INTO maintenance_records (vehicle_id, date, total_cost) '
        "VALUES (1, '$date', 50)",
      );
      await db.customStatement(
        "INSERT INTO incomes (vehicle_id, date, amount) VALUES (1, '$date', 200)",
      );
    }
  });
  tearDown(() => db.close());

  test('binds every period filter and excludes older records from each '
      'Garage metric', () async {
    final result = await FleetRepository(db).summary('2026-10-01');
    final row = result.rows.single;
    expect(row.periodFuel, 30);
    expect(row.periodExpense, 40);
    expect(row.periodService, 50);
    expect(row.periodSpend, 120);
    expect(row.periodIncome, 200);
    expect(row.totalSpend, 240);
    expect(row.totalIncome, 400);
    expect(result.totals.net, 80);
  });

  test('supports all-time summaries without dropping records', () async {
    final row = (await FleetRepository(db).summary(null)).rows.single;
    expect(row.periodFuel, 60);
    expect(row.periodExpense, 80);
    expect(row.periodService, 100);
    expect(row.periodSpend, 240);
    expect(row.periodIncome, 400);
  });

  test(
    'the driver rollup counts every linked driver, highest income first',
    () async {
      await db.customStatement(
        "INSERT INTO vehicles (make, model) VALUES ('Ford', 'Transit')",
      );
      await db.customStatement(
        "INSERT INTO drivers (name) VALUES ('Zed'), ('Amy')",
      );
      await db.customStatement(
        'INSERT INTO vehicle_drivers (vehicle_id, driver_id) '
        'VALUES (1, 1), (1, 2), (2, 2)',
      );
      final result = await FleetRepository(db).summary(null);
      expect([for (final r in result.rows) r.make], ['Ford', 'Toyota']);
      expect(result.rows.last.driverNames, ['Amy', 'Zed']);
      expect(
        [for (final e in result.driverRollup) (e.name, e.vehicles)],
        [('Amy', 2), ('Zed', 1)],
      );
    },
  );

  test('monthly totals cover each month, oldest first', () async {
    final points = await FleetRepository(db)
        .monthlyTotals(3, DateTime(2026, 10, 15));
    expect([for (final p in points) p.month.month], [8, 9, 10]);
    expect([for (final p in points) p.spend], [0, 120, 120]);
    expect([for (final p in points) p.income], [0, 200, 200]);
  });
}
