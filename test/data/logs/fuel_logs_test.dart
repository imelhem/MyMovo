import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/db/open_database.dart';
import 'package:mymovo/data/logs/fuel_logs.dart';
import 'package:mymovo/data/sql.dart';
import 'package:mymovo/data/vehicles/vehicles.dart';

void main() {
  late AppDatabase db;
  late FuelLogRepository logs;
  late VehicleRepository vehicles;
  late int car;
  late int van;

  setUp(() async {
    db = openMemoryDatabase();
    logs = FuelLogRepository(db);
    vehicles = VehicleRepository(db);
    car = (await vehicles.create(
      const NewVehicle(make: 'A', model: 'Car', odometer: 1000),
    ))!.id;
    van = (await vehicles.create(const NewVehicle(make: 'B', model: 'Van')))!
        .id;
  });
  tearDown(() => db.close());

  FuelLogInput input({
    int? vehicleId,
    String date = '2026-12-01',
    String? time,
    num? odometer = 1200,
    bool fullTank = true,
  }) => FuelLogInput(
    vehicleId: vehicleId ?? car,
    date: date,
    time: time,
    odometer: odometer,
    liters: 64.2,
    cost: 98.226,
    pricePerLiter: 1.53,
    fullTank: fullTank,
    station: null,
    fillUnitAtWrite: 'liter',
    conversionVersion: 1,
  );

  test('create stores the row and raises the vehicle odometer', () async {
    final log = await logs.create(input(odometer: 121350).copyCharging());
    expect(log.liters, 64.2);
    expect(log.fullTank, isTrue);
    expect(log.chargingType, ChargingType.ultraRapid);
    expect(log.chargingLocation, ChargingLocation.public);
    expect((await vehicles.byId(car))!.odometer, 121350);
    final stored = await db
        .customSelect(
          'SELECT charging_type, fill_unit_at_write, conversion_version FROM fuel_logs',
        )
        .getSingle();
    expect(stored.data, {
      'charging_type': 'ultra_rapid',
      'fill_unit_at_write': 'liter',
      'conversion_version': 1,
    });
  });

  test('list: per vehicle, all vehicles, date bounds, newest first', () async {
    final a = await logs.create(input(date: '2026-11-01'));
    final b = await logs.create(input(date: '2026-12-05'));
    final c = await logs.create(input(vehicleId: van, date: '2026-12-03'));
    expect((await logs.list(car)).map((l) => l.id), [b.id, a.id]);
    expect((await logs.list(null)).map((l) => l.id), [b.id, c.id, a.id]);
    expect(
      (await logs.list(
        null,
        bounds: (from: '2026-12-01', to: '2026-12-04'),
      )).map((l) => l.id),
      [c.id],
    );
  });

  test('latest and latestOdometer honour excludeId', () async {
    final a = await logs.create(input(date: '2026-11-01', odometer: 1100));
    final b = await logs.create(input(date: '2026-12-01', odometer: 1500));
    expect(await logs.latestOdometer(car), 1500);
    expect(await logs.latestOdometer(car, excludeId: b.id), 1100);
    expect((await logs.latest(car))!.date, '2026-12-01');
    expect((await logs.latest(car, excludeId: b.id))!.odometer, 1100);
    expect(await logs.latest(van), isNull);
    expect(a.id, isNot(b.id));
  });

  test('neighbors: previous, next and clash around a slot', () async {
    final before = await logs.create(
      input(date: '2026-12-01', time: '08:00', odometer: 1100),
    );
    final same = await logs.create(
      input(date: '2026-12-01', time: '12:00', odometer: 1200),
    );
    final after = await logs.create(input(date: '2026-12-02', odometer: 1300));
    final n = await logs.neighbors(
      car,
      '2026-12-01',
      ' 12:00 ',
      excludeId: null,
    );
    expect(n.prev?.id, before.id);
    expect(n.next?.id, after.id);
    expect(n.clash?.id, same.id);
    final editing = await logs.neighbors(
      car,
      '2026-12-01',
      '12:00',
      excludeId: same.id,
    );
    expect(editing.clash, isNull);
    // A missing or malformed time sorts as midnight.
    expect(normalizeTimeKey('9:5'), '00:00');
    expect((await logs.neighbors(car, '2026-12-01', null)).next?.id, before.id);
  });

  test('update rewrites the row; a deleted log throws', () async {
    final log = await logs.create(input());
    final updated = await logs.update(
      log.id,
      input(odometer: 2500, fullTank: false),
    );
    expect(updated.fullTank, isFalse);
    expect((await vehicles.byId(car))!.odometer, 2500);
    await logs.delete(log.id);
    expect(
      () => logs.update(log.id, input()),
      throwsA(isA<LogNotFoundException>()),
    );
  });

  test('delete keeps the odometer (sync never lowers it)', () async {
    final log = await logs.create(input(odometer: 3000));
    await logs.delete(log.id);
    expect(await logs.byId(log.id), isNull);
    expect((await vehicles.byId(car))!.odometer, 3000);
  });

  test('a failed save rolls back completely', () async {
    await expectLater(logs.create(input(vehicleId: 999)), throwsA(anything));
    final n = await db
        .customSelect('SELECT COUNT(*) AS n FROM fuel_logs')
        .getSingle();
    expect(n.read<int>('n'), 0);
  });
}

extension on FuelLogInput {
  FuelLogInput copyCharging() => FuelLogInput(
    vehicleId: vehicleId,
    date: date,
    odometer: odometer,
    liters: liters,
    cost: cost,
    pricePerLiter: pricePerLiter,
    fullTank: fullTank,
    station: station,
    fillUnitAtWrite: fillUnitAtWrite,
    conversionVersion: conversionVersion,
    chargingType: ChargingType.ultraRapid,
    chargingLocation: ChargingLocation.public,
  );
}
