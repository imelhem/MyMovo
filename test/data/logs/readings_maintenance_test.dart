import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/db/open_database.dart';
import 'package:mymovo/data/logs/maintenance.dart';
import 'package:mymovo/data/logs/readings.dart';
import 'package:mymovo/data/sql.dart';
import 'package:mymovo/data/vehicles/vehicles.dart';

void main() {
  late AppDatabase db;
  late VehicleRepository vehicles;
  late int car;

  setUp(() async {
    db = openMemoryDatabase();
    vehicles = VehicleRepository(db);
    car = (await vehicles.create(
      const NewVehicle(make: 'A', model: 'B', odometer: 100),
    ))!.id;
  });
  tearDown(() => db.close());

  group('readings', () {
    late ReadingRepository readings;
    setUp(() => readings = ReadingRepository(db));

    test('create, update and delete sync the odometer', () async {
      final r = (await readings.create(
        ReadingInput(
          vehicleId: car,
          date: '2026-12-01',
          odometer: 500,
          notes: 'x',
        ),
      ))!;
      expect((await vehicles.byId(car))!.odometer, 500);
      final u = (await readings.update(
        r.id,
        ReadingInput(vehicleId: car, date: '2026-12-02', odometer: 650),
      ))!;
      expect(u.odometer, 650);
      expect(u.notes, isNull);
      expect((await vehicles.byId(car))!.odometer, 650);
      await readings.delete(r.id);
      expect(await readings.byId(r.id), isNull);
      expect(await readings.list(null), isEmpty);
    });
  });

  group('maintenance', () {
    late MaintenanceRepository maintenance;
    setUp(() => maintenance = MaintenanceRepository(db));

    MaintenanceInput input({
      String serviceType = 'Oil change',
      List<MaintenanceItem> items = const [],
      num? parts,
      num? labor,
      num? total,
      String? paymentMethod,
    }) => MaintenanceInput(
      vehicleId: car,
      date: '2026-12-10',
      serviceType: serviceType,
      items: items,
      description: null,
      cost: 80,
      partsCost: parts,
      laborCost: labor,
      totalCost: total,
      type: MaintenanceKind.preventive,
      odometer: 900,
      paymentMethod: paymentMethod,
    );

    test('totals: explicit non-negative total wins, else parts + labour', () {
      expect(maintenanceTotal(partsCost: 30, laborCost: 20), 50);
      expect(maintenanceTotal(partsCost: 30, laborCost: 20, totalCost: 45), 45);
      expect(maintenanceTotal(partsCost: 30, laborCost: 20, totalCost: -1), 50);
      expect(maintenanceTotal(), 0);
    });

    test('create stores items, totals and syncs the odometer', () async {
      final m = await maintenance.create(
        input(
          items: [(serviceType: 'Filter', amount: 15)],
          parts: 30,
          labor: 20,
        ),
      );
      expect(m.serviceType, 'Filter');
      expect(m.serviceTypes, ['Filter', 'Oil change']);
      expect(m.totalCost, 50);
      expect(m.type, MaintenanceKind.preventive);
      expect((await vehicles.byId(car))!.odometer, 900);
    });

    test(
      'update overwrites payment method even with null (unlike expenses)',
      () async {
        final m = await maintenance.create(input(paymentMethod: 'Card'));
        final u = await maintenance.update(m.id, input());
        expect(u.paymentMethod, isNull);
        await maintenance.delete(m.id);
        expect(
          () => maintenance.update(m.id, input()),
          throwsA(isA<LogNotFoundException>()),
        );
      },
    );

    test('legacy rows: blank service type falls back to type, unknown type is other', () async {
      final id = await db.customInsert(
        "INSERT INTO maintenance_records (vehicle_id, date, type, service_type, cost, total_cost) VALUES (?, '2026-01-01', 'weird', '', 10, 0)",
        variables: sqlArgs([car]),
      );
      final m = (await maintenance.byId(id))!;
      expect(m.serviceType, 'weird');
      expect(m.type, MaintenanceKind.other);
      expect(m.items, [(serviceType: 'weird', amount: 0)]);
    });
  });
}
