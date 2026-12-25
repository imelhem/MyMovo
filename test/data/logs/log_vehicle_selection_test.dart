// Port of legacy-rn/test/integration/db/log-vehicle-selection.test.ts.
import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/checklists/checklists.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/db/open_database.dart';
import 'package:mymovo/data/logs/expenses.dart';
import 'package:mymovo/data/logs/fuel_logs.dart';
import 'package:mymovo/data/logs/incomes.dart';
import 'package:mymovo/data/logs/maintenance.dart';
import 'package:mymovo/data/logs/readings.dart';
import 'package:mymovo/data/logs/routes.dart';
import 'package:mymovo/data/reminders/reminders.dart';
import 'package:mymovo/data/vehicles/vehicles.dart';

const date = '2026-10-26';

void main() {
  late AppDatabase db;
  late int first, selected;

  setUp(() async {
    db = openMemoryDatabase();
    Future<int> seed(String name) async =>
        (await VehicleRepository(db)
                .create(NewVehicle(make: 'A', model: 'B', name: name)))!
            .id;
    first = await seed('First');
    selected = await seed('Selected');
  });
  tearDown(() => db.close());

  FuelLogInput fuel(int v) => FuelLogInput(
    vehicleId: v,
    date: date,
    odometer: 200,
    liters: 10,
    cost: 20,
    pricePerLiter: 2,
    fullTank: true,
    station: null,
  );
  ExpenseInput expense(int v) => ExpenseInput(
    vehicleId: v,
    date: date,
    category: 'Parking',
    amount: 10,
    description: null,
  );
  MaintenanceInput service(int v) => MaintenanceInput(
    vehicleId: v,
    date: date,
    serviceType: 'Oil',
    cost: 30,
    description: null,
  );
  ReadingInput reading(int v) =>
      ReadingInput(vehicleId: v, date: date, odometer: 210);
  RouteInput route(int v) =>
      RouteInput(vehicleId: v, routeType: RouteType.trip);
  IncomeInput income(int v) =>
      IncomeInput(vehicleId: v, date: date, source: 'Trip', amount: 50);

  Map<String, Future<List<int>> Function(int)> getters() => {
    'fuel': (v) async => [
      for (final r in await FuelLogRepository(db).list(v)) r.vehicleId,
    ],
    'expenses': (v) async => [
      for (final r in await ExpenseRepository(db).list(v)) r.vehicleId,
    ],
    'services': (v) async => [
      for (final r in await MaintenanceRepository(db).list(v)) r.vehicleId,
    ],
    'readings': (v) async => [
      for (final r in await ReadingRepository(db).list(v)) r.vehicleId,
    ],
    'routes': (v) async => [
      for (final r in await RouteRepository(db).list(v)) r.vehicleId,
    ],
    'incomes': (v) async => [
      for (final r in await IncomeRepository(db).list(v)) r.vehicleId,
    ],
  };

  test('every log type is created under the selected vehicle', () async {
    await FuelLogRepository(db).create(fuel(selected));
    await ExpenseRepository(db).create(expense(selected));
    await MaintenanceRepository(db).create(service(selected));
    await ReadingRepository(db).create(reading(selected));
    await RouteRepository(db).create(route(selected));
    await IncomeRepository(db).create(income(selected));
    final reminder = await ReminderRepository(db).create(
      ReminderInput(vehicleId: selected, title: 'Service', dueDate: date),
    );
    await ChecklistRepository(db).createRun(
      ChecklistRunInput(
        vehicleId: selected,
        date: date,
        items: const [(label: 'Tires', checked: true)],
      ),
    );
    final all = {
      ...getters(),
      'checklists': (int v) async => [
        for (final r in await ChecklistRepository(db).runs(v)) r.vehicleId,
      ],
    };
    for (final MapEntry(key: name, value: get) in all.entries) {
      expect(await get(first), isEmpty, reason: name);
      expect(await get(selected), [selected], reason: name);
    }
    expect(reminder!.vehicleId, selected);
  });

  test('editing each record persists a changed vehicle', () async {
    final f = await FuelLogRepository(db).create(fuel(first));
    final e = await ExpenseRepository(db).create(expense(first));
    final s = await MaintenanceRepository(db).create(service(first));
    final r = await ReadingRepository(db).create(reading(first));
    final t = await RouteRepository(db).create(route(first));
    final i = await IncomeRepository(db).create(income(first));
    final m = await ReminderRepository(
      db,
    ).create(ReminderInput(vehicleId: first, title: 'Service', dueDate: date));
    expect(
      (await FuelLogRepository(db).update(f.id, fuel(selected))).vehicleId,
      selected,
    );
    expect(
      (await ExpenseRepository(db).update(e.id, expense(selected))).vehicleId,
      selected,
    );
    expect(
      (await MaintenanceRepository(
        db,
      ).update(s.id, service(selected))).vehicleId,
      selected,
    );
    expect(
      (await ReadingRepository(db).update(r!.id, reading(selected)))!.vehicleId,
      selected,
    );
    expect(
      (await RouteRepository(db).update(t!.id, route(selected)))!.vehicleId,
      selected,
    );
    expect(
      (await IncomeRepository(db).update(i!.id, income(selected)))!.vehicleId,
      selected,
    );
    await ReminderRepository(db)
        .update(m!.id, ReminderPatch(vehicleId: selected));
    expect((await ReminderRepository(db).byId(m.id))!.vehicleId, selected);
    for (final MapEntry(key: name, value: get) in getters().entries) {
      expect(await get(first), isEmpty, reason: name);
      expect(await get(selected), hasLength(1), reason: name);
    }
    expect(
      (await VehicleRepository(db).byId(selected))!.odometer,
      greaterThanOrEqualTo(210),
    );
  });
}
