import 'package:drift/drift.dart' show Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/db/open_database.dart';
import 'package:mymovo/data/patch.dart';
import 'package:mymovo/data/vehicles/vehicles.dart';

void main() {
  late AppDatabase db;
  late VehicleRepository repo;
  setUp(() {
    db = openMemoryDatabase();
    repo = VehicleRepository(db);
  });
  tearDown(() => db.close());

  Future<int> fuelLog(int vehicleId, num? odometer) => db.customInsert(
    'INSERT INTO fuel_logs (vehicle_id, date, odometer, liters, cost) VALUES (?, ?, ?, 40, 60)',
    variables: [
      Variable(vehicleId),
      Variable('2026-12-01'),
      Variable(odometer),
    ],
  );

  group('create (legacy createVehicle)', () {
    test('trims, defaults and stores flags', () async {
      final v = (await repo.create(
        const NewVehicle(
          make: '  Toyota ',
          model: ' Hilux',
          name: '  ',
          year: ' 2021.7 ',
          plate: ' ABC-1 ',
          fuelType: 'Hybrid Diesel',
          hasAdblue: true,
          odometer: 120500,
          odometerUnit: OdometerUnit.mi,
        ),
      ))!;
      expect(v.make, 'Toyota');
      expect(v.model, 'Hilux');
      expect(v.name, isNull);
      expect(v.year, 2021);
      expect(v.plate, 'ABC-1');
      expect(v.vehicleType, 'Car');
      expect(v.hasAdblue, isTrue);
      expect(v.odometer, 120500);
      expect(v.odometerUnit, OdometerUnit.mi);
      expect(v.isActive, isTrue);
      expect(v.displayName, 'Toyota Hilux');
    });

    test('blank make/model fall back; AdBlue only for diesel', () async {
      final v = (await repo.create(
        const NewVehicle(
          make: ' ',
          model: '',
          fuelType: 'Gasoline',
          hasAdblue: true,
        ),
      ))!;
      expect(v.make, 'myMovo');
      expect(v.model, 'My Vehicle');
      expect(v.hasAdblue, isFalse);
      expect(v.year, isNull);
    });
  });

  group('update (legacy updateVehicle)', () {
    late int id;
    setUp(() async {
      id = (await repo.create(
        const NewVehicle(
          make: 'Toyota',
          model: 'Hilux',
          name: 'Fleet 1',
          plate: 'P-1',
          fuelType: 'Diesel',
          hasAdblue: true,
          driverId: null,
          notes: 'n',
        ),
      ))!.id;
    });

    test('absent fields are kept', () async {
      final v = (await repo.update(
        id,
        const VehiclePatch(model: 'Land Cruiser'),
      ))!;
      expect(v.model, 'Land Cruiser');
      expect(v.name, 'Fleet 1');
      expect(v.plate, 'P-1');
      expect(v.hasAdblue, isTrue);
      expect(v.notes, 'n');
    });

    test('Patch(null) and empty strings clear', () async {
      final v = (await repo.update(
        id,
        const VehiclePatch(
          name: Patch(null),
          plate: Patch(''),
          notes: Patch(null),
        ),
      ))!;
      expect(v.name, isNull);
      expect(v.plate, isNull);
      expect(v.notes, isNull);
    });

    test(
      'changing away from diesel drops AdBlue; null vehicle type is Car',
      () async {
        final v = (await repo.update(
          id,
          const VehiclePatch(
            fuelType: Patch('Electric'),
            vehicleType: Patch(null),
          ),
        ))!;
        expect(v.hasAdblue, isFalse);
        expect(v.vehicleType, 'Car');
      },
    );

    test('explicit null flags are false; missing vehicle is null', () async {
      final v = (await repo.update(
        id,
        const VehiclePatch(isActive: Patch(null)),
      ))!;
      expect(v.isActive, isFalse);
      expect(await repo.update(999, const VehiclePatch()), isNull);
    });
  });

  group('odometer', () {
    late int id;
    setUp(() async {
      id = (await repo.create(
        const NewVehicle(make: 'A', model: 'B', odometer: 1000),
      ))!.id;
    });

    test('raiseOdometer never moves backwards', () async {
      await repo.raiseOdometer(id, 900);
      expect((await repo.byId(id))!.odometer, 1000);
      await repo.raiseOdometer(id, 1500);
      expect((await repo.byId(id))!.odometer, 1500);
      await repo.raiseOdometer(id, null);
      expect((await repo.byId(id))!.odometer, 1500);
    });

    test('syncOdometer takes the highest log reading', () async {
      await fuelLog(id, 1800);
      await db.customStatement(
        "INSERT INTO readings (vehicle_id, date, odometer) VALUES (?, '2026-12-02', 2100)",
        [id],
      );
      await repo.syncOdometer(id);
      expect((await repo.byId(id))!.odometer, 2100);
    });

    test('latestOdometer can skip the row being edited', () async {
      final logId = await fuelLog(id, 5000);
      expect(await repo.latestOdometer(id), 5000);
      expect(
        await repo.latestOdometer(
          id,
          exclude: (source: OdometerSource.fuelLogs, id: logId),
        ),
        1000,
      );
      await repo.setOdometer(id, null);
      expect(
        await repo.latestOdometer(
          id,
          exclude: (source: OdometerSource.fuelLogs, id: logId),
        ),
        isNull,
      );
    });

    test('hasLogRecords and recordCount', () async {
      expect(await repo.hasLogRecords(id), isFalse);
      await fuelLog(id, null);
      expect(await repo.hasLogRecords(id), isTrue);
      expect(await repo.recordCount(id), 1);
    });
  });

  group('drivers', () {
    late int id;
    Future<int> driver(String name) => db.customInsert(
      'INSERT INTO drivers (name) VALUES (?)',
      variables: [Variable(name)],
    );
    setUp(() async {
      id = (await repo.create(const NewVehicle(make: 'A', model: 'B')))!.id;
    });

    test(
      'setDrivers mirrors the first driver, names sort case-insensitively',
      () async {
        final zed = await driver('zed');
        final amy = await driver('Amy');
        await repo.setDrivers(id, [zed, amy, zed]);
        expect(await repo.driverIds(id), [zed, amy]..sort());
        expect((await repo.byId(id))!.driverId, zed);
        expect(await repo.driverNames(id), ['Amy', 'zed']);
        await repo.setDrivers(id, []);
        expect((await repo.byId(id))!.driverId, isNull);
      },
    );

    test(
      'vehicles from before the join table fall back to driver_id',
      () async {
        final bob = await driver('Bob');
        await repo.update(id, VehiclePatch(driverId: Patch(bob)));
        expect(await repo.driverIds(id), [bob]);
        expect(await repo.driverNames(id), ['Bob']);
      },
    );
  });

  test('delete cascades to logs', () async {
    final id = (await repo.create(const NewVehicle(make: 'A', model: 'B')))!.id;
    await fuelLog(id, 10);
    await repo.delete(id);
    expect(await repo.byId(id), isNull);
    final left = await db
        .customSelect('SELECT COUNT(*) AS n FROM fuel_logs')
        .getSingle();
    expect(left.read<int>('n'), 0);
  });

  test('vehicle written by the production legacy build maps', () async {
    // Same row shape as test/fixtures/legacy/device_1.0.16 (see
    // legacy_device_snapshot_test.dart for the file itself).
    final id = await db.customInsert(
      '''INSERT INTO vehicles (name, make, model, year, license_plate, vehicle_type,
           fuel_type, odometer, odometer_unit) VALUES
         ('Hilux Flota', 'Toyota', 'Hilux', 2021, 'ABC-1234', 'Truck', 'Diesel', 121351, 'km')''',
    );
    final v = (await repo.byId(id))!;
    expect(v.displayName, 'Hilux Flota');
    expect(v.vehicleType, 'Truck');
    expect(isDieselFuel(v.fuelType), isTrue);
  });

  test('helpers', () {
    expect(toIntYear(''), isNull);
    expect(toIntYear('abc'), isNull);
    expect(toIntYear(1999.9), 1999);
    expect(hybridBaseFuel('Hybrid Diesel'), 'Diesel');
    expect(hybridBaseFuel(null), 'Gasoline');
    expect(isEquipmentVehicleType('Boat'), isTrue);
    expect(OdometerUnit.parse('miles'), OdometerUnit.km);
  });
}
