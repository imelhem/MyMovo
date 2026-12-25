// Port of legacy-rn/test/integration/db/report-query-bounds.test.ts.
import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/db/open_database.dart';
import 'package:mymovo/data/logs/expenses.dart';
import 'package:mymovo/data/logs/fuel_logs.dart';
import 'package:mymovo/data/logs/incomes.dart';
import 'package:mymovo/data/logs/maintenance.dart';
import 'package:mymovo/data/logs/readings.dart';
import 'package:mymovo/data/logs/routes.dart';
import 'package:mymovo/data/sql.dart';

const DateBounds bounds = (from: '2026-10-01', to: '2026-10-31');

void main() {
  late AppDatabase db;

  setUp(() async {
    db = openMemoryDatabase();
    await db.customStatement(
      "INSERT INTO vehicles (make,model) VALUES ('A','1'),('B','2')",
    );
  });
  tearDown(() => db.close());

  test(
    'every dated report domain filters in SQL, keeping vehicle scope',
    () async {
      for (final vehicle in [1, 2]) {
        for (final date in [
          '2026-09-30',
          '2026-10-01',
          '2026-10-31',
          '2026-11-01',
        ]) {
          for (final sql in [
            'INSERT INTO fuel_logs (vehicle_id,date,liters,cost) VALUES (?,?,1,1)',
            "INSERT INTO expenses (vehicle_id,date,category,amount) VALUES (?,?,'Fee',1)",
            'INSERT INTO maintenance_records (vehicle_id,date,cost) VALUES (?,?,1)',
            'INSERT INTO incomes (vehicle_id,date,amount) VALUES (?,?,1)',
            'INSERT INTO readings (vehicle_id,date,odometer) VALUES (?,?,1)',
          ]) {
            await db.customStatement(sql, [vehicle, date]);
          }
        }
      }
      final loaders =
          <String, Future<List<Object>> Function(int?, DateBounds?)>{
            'expenses': (v, b) => ExpenseRepository(db).list(v, bounds: b),
            'services': (v, b) => MaintenanceRepository(db).list(v, bounds: b),
            'fuel': (v, b) => FuelLogRepository(db).list(v, bounds: b),
            'incomes': (v, b) => IncomeRepository(db).list(v, bounds: b),
            'readings': (v, b) => ReadingRepository(db).list(v, bounds: b),
          };
      for (final MapEntry(key: name, value: load) in loaders.entries) {
        expect(await load(1, bounds), hasLength(2), reason: name);
        expect(await load(null, bounds), hasLength(4), reason: name);
        expect(await load(1, null), hasLength(4), reason: name);
      }
    },
  );

  test(
    'routes keep start/end/creation date semantics, same-day stamps included',
    () async {
      await db.customStatement(
        "INSERT INTO routes (vehicle_id,start_date,end_date,created_at) VALUES (1,'2026-09-01','2026-10-01','2026-09-01 12:00:00'),(1,NULL,NULL,'2026-10-31 23:59:59'),(1,'2026-09-01',NULL,'2026-09-01 12:00:00')",
      );
      expect(await RouteRepository(db).list(1, bounds: bounds), hasLength(2));
      expect(await RouteRepository(db).list(1), hasLength(3));
    },
  );

  test('large item sets load in batches of at most 500 bound ids', () async {
    expect(itemQueryBatchSize, lessThanOrEqualTo(500));
    await db.transaction(() async {
      for (var i = 0; i < 1101; i++) {
        await db.customStatement(
          "INSERT INTO expenses (vehicle_id,category,amount) VALUES (1,'Fee',1)",
        );
        await db.customStatement(
          "INSERT INTO expense_items (expense_id,category,amount) VALUES (?,'Fee',1)",
          [i + 1],
        );
        await db.customStatement(
          "INSERT INTO maintenance_records (vehicle_id,service_type,cost) VALUES (1,'Oil',1)",
        );
        await db.customStatement(
          "INSERT INTO maintenance_items (maintenance_id,service_type,amount) VALUES (?,'Oil',1)",
          [i + 1],
        );
      }
    });
    final expenses = await ExpenseRepository(db).list(1);
    expect(expenses, hasLength(1101));
    expect(expenses.every((e) => e.items.length == 1), isTrue);
    final services = await MaintenanceRepository(db).list(1);
    expect(services, hasLength(1101));
    expect(services.every((s) => s.items.length == 1), isTrue);
  });
}
