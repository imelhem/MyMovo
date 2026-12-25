// Port of legacy-rn/test/integration/db/vehicle-scope.test.ts: every list
// getter takes a vehicle id or null ("All vehicles"), and a filtered result
// never leaks a third car's rows.
import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/db/open_database.dart';
import 'package:mymovo/data/logs/expenses.dart';
import 'package:mymovo/data/logs/fuel_logs.dart';
import 'package:mymovo/data/logs/incomes.dart';
import 'package:mymovo/data/logs/maintenance.dart';
import 'package:mymovo/data/logs/readings.dart';
import 'package:mymovo/data/logs/routes.dart';
import 'package:mymovo/data/vehicles/vehicles.dart';

void main() {
  late AppDatabase db;
  late int van, car, truck;

  setUp(() async {
    db = openMemoryDatabase();
    Future<int> seed(String name) async =>
        (await VehicleRepository(db)
                .create(NewVehicle(make: 'A', model: 'B', name: name)))!
            .id;
    van = await seed('Van');
    car = await seed('Car');
    truck = await seed('Truck');
    for (final (vehicleId, tag) in [(van, 'v'), (car, 'c'), (truck, 't')]) {
      await db.customStatement(
        '''INSERT INTO fuel_logs (vehicle_id, date, odometer, liters, cost, price_per_liter, full_tank, station)
           VALUES (?, '2026-09-01', 1000, 10, 50, 5, 1, ?)''',
        [vehicleId, tag],
      );
      await db.customStatement(
        "INSERT INTO expenses (vehicle_id, date, category, amount, discount) VALUES (?, '2026-09-01', ?, 20, 0)",
        [vehicleId, 'cat-$tag'],
      );
      await db.customStatement(
        "INSERT INTO maintenance_records (vehicle_id, date, title, type, total_cost) VALUES (?, '2026-09-01', ?, 'preventive', 30)",
        [vehicleId, 'svc-$tag'],
      );
      await db.customStatement(
        "INSERT INTO incomes (vehicle_id, date, source, amount) VALUES (?, '2026-09-01', ?, 40)",
        [vehicleId, 'src-$tag'],
      );
      await db.customStatement(
        "INSERT INTO routes (vehicle_id, route_type, start_date, end_date, distance, income, driver_pay) VALUES (?, 'trip', '2026-09-01', '2026-09-01', 100, 60, 0)",
        [vehicleId],
      );
      await db.customStatement(
        "INSERT INTO readings (vehicle_id, date, odometer) VALUES (?, '2026-09-01', 1000)",
        [vehicleId],
      );
    }
  });
  tearDown(() => db.close());

  group('fuel logs', () {
    test('null scope returns every vehicle', () async {
      expect(await FuelLogRepository(db).list(null), hasLength(3));
    });
    test('an id returns only that vehicle', () async {
      final logs = await FuelLogRepository(db).list(van);
      expect(logs.map((l) => l.station), ['v']);
      expect(logs.every((l) => l.vehicleId == van), isTrue);
    });
  });

  test('the other getters honour both scopes', () async {
    expect(await ExpenseRepository(db).list(null), hasLength(3));
    final expenses = await ExpenseRepository(db).list(car);
    expect(expenses.map((e) => e.vehicleId), [car]);
    expect(await MaintenanceRepository(db).list(null), hasLength(3));
    final services = await MaintenanceRepository(db).list(truck);
    expect(services.map((s) => s.vehicleId), [truck]);
    expect(await IncomeRepository(db).list(null), hasLength(3));
    expect(await IncomeRepository(db).list(van), hasLength(1));
    expect(await RouteRepository(db).list(null), hasLength(3));
    expect(await RouteRepository(db).list(car), hasLength(1));
    expect(await ReadingRepository(db).list(null), hasLength(3));
    expect(await ReadingRepository(db).list(car), hasLength(1));
  });
}
