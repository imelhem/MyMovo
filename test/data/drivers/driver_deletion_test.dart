// Port of legacy-rn/test/integration/db/driver-deletion.test.ts.
import 'package:drift/drift.dart' show Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/db/open_database.dart';
import 'package:mymovo/data/drivers/drivers.dart';
import 'package:mymovo/data/vehicles/vehicles.dart';

void main() {
  late AppDatabase db;
  late int vehicle;
  late Driver driver;

  setUp(() async {
    db = openMemoryDatabase();
    vehicle = (await VehicleRepository(
      db,
    ).create(const NewVehicle(make: 'A', model: 'B')))!.id;
    driver = (await DriverRepository(db)
        .create(const DriverInput(name: 'Alex')))!;
  });
  tearDown(() => db.close());

  Future<Map<String, Object?>?> first(
    String sql, [
    List<Object?> args = const [],
  ]) async =>
      (await db
              .customSelect(sql, variables: [for (final a in args) Variable(a)])
              .getSingleOrNull())
          ?.data;

  test('every linked log keeps the driver name, income included, while the '
      'driver is unlinked', () async {
    await db.customStatement('UPDATE vehicles SET driver_id = ? WHERE id = ?', [
      driver.id,
      vehicle,
    ]);
    await db.customStatement(
      'INSERT INTO vehicle_drivers (vehicle_id,driver_id) VALUES (?,?)',
      [vehicle, driver.id],
    );
    await db.customStatement(
      "INSERT INTO expenses (vehicle_id,category,amount,driver_id,notes) VALUES (?,'Parking',25,?,'Original note')",
      [vehicle, driver.id],
    );
    for (final table in ['routes', 'maintenance_records', 'incomes']) {
      await db.customStatement(
        'INSERT INTO $table (vehicle_id,driver_id) VALUES (?,?)',
        [vehicle, driver.id],
      );
    }
    await db.customStatement(
      'INSERT INTO readings (vehicle_id,driver_id,odometer) VALUES (?,?,100)',
      [vehicle, driver.id],
    );
    final usage = await DriverRepository(db).usage(driver.id);
    expect(usage.routes, 1);
    expect(usage.expenses, 1);
    expect(usage.services, 1);
    expect(usage.readings, 1);
    expect(usage.incomes, 1);
    expect(usage.vehicles, 1);

    await DriverRepository(db).delete(driver.id);
    for (final table in [
      'routes',
      'expenses',
      'maintenance_records',
      'readings',
      'incomes',
    ]) {
      final row = (await first('SELECT driver_id,notes FROM $table'))!;
      expect(row['driver_id'], isNull, reason: table);
      expect(row['notes'], contains('Driver: Alex'), reason: table);
    }
    expect(
      await first('SELECT * FROM drivers WHERE id = ?', [driver.id]),
      isNull,
    );
    expect(await first('SELECT * FROM vehicle_drivers'), isNull);
    expect(
      await first('SELECT driver_id FROM vehicles WHERE id = ?', [vehicle]),
      {'driver_id': null},
    );
    expect(await first('SELECT amount,notes FROM expenses'), {
      'amount': 25,
      'notes': 'Original note\nDriver: Alex',
    });
  });

  test('a failed delete rolls the unlinking back', () async {
    await db.customStatement(
      'INSERT INTO incomes (vehicle_id,driver_id,amount) VALUES (?,?,50)',
      [vehicle, driver.id],
    );
    await db.customStatement(
      "CREATE TRIGGER reject_driver_delete BEFORE DELETE ON drivers BEGIN SELECT RAISE(ABORT, 'test failure'); END;",
    );
    await expectLater(
      DriverRepository(db).delete(driver.id),
      throwsA(anything),
    );
    expect(await first('SELECT driver_id,notes,amount FROM incomes'), {
      'driver_id': driver.id,
      'notes': null,
      'amount': 50,
    });
  });
}
