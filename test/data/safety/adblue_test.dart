// Port of legacy-rn/test/integration/db/adblue.test.ts.
import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/db/open_database.dart';
import 'package:mymovo/data/logs/expenses.dart';
import 'package:mymovo/data/logs/maintenance.dart';
import 'package:mymovo/data/patch.dart';
import 'package:mymovo/data/reminders/reminder_logging.dart';
import 'package:mymovo/data/reminders/reminders.dart';
import 'package:mymovo/data/safety/safety_checks.dart';
import 'package:mymovo/data/vehicles/vehicles.dart';

const today = '2026-10-27';

void main() {
  late AppDatabase db;
  late VehicleRepository vehicles;
  late SafetyCheckRepository checks;

  setUp(() {
    db = openMemoryDatabase();
    vehicles = VehicleRepository(db);
    checks = SafetyCheckRepository(db);
  });
  tearDown(() => db.close());

  Future<List<String>> kinds(int id) async => [
    for (final p in await checks.sync(id, today: today)) p.kind,
  ];
  Future<SafetyCheckPlan?> adblue(int id) async => (await checks.sync(
    id,
    today: today,
  )).where((p) => p.kind == 'adblue').firstOrNull;
  Future<int> seedVehicle() async =>
      (await vehicles.create(const NewVehicle(make: 'A', model: 'B')))!.id;

  for (final fuelType in ['Diesel', 'Hybrid Diesel']) {
    test('persists AdBlue and enrols one check for $fuelType', () async {
      final vehicle = (await vehicles.create(
        NewVehicle(
          make: 'Test',
          model: 'Diesel',
          fuelType: fuelType,
          hasAdblue: true,
        ),
      ))!;
      expect(vehicle.hasAdblue, isTrue);
      final plans = await checks.sync(vehicle.id, today: today);
      expect(plans, hasLength(4));
      final plan = plans.firstWhere((p) => p.kind == 'adblue');
      expect(plan.logInterval, 3);
      expect(plan.dayInterval, 30);
      expect(plan.enabled, isTrue);
      final reminder = (await ReminderRepository(db).byId(plan.reminderId!))!;
      expect(reminder.title, 'AdBlue level check');
      expect(reminder.dueDate, '2026-11-26');
      expect(reminder.category, 'AdBlue');
      await checks.sync(vehicle.id, today: today);
      final n = await db
          .customSelect(
            "SELECT COUNT(*) AS n FROM safety_check_plans WHERE kind = 'adblue'",
          )
          .getSingle();
      expect(n.read<int>('n'), 1);
    });
  }

  test('no check for unconfirmed diesel or non-diesel vehicles', () async {
    for (final fuelType in ['Diesel', 'Gasoline', 'Electric']) {
      final vehicle = (await vehicles.create(
        NewVehicle(
          make: 'Test',
          model: 'Test',
          fuelType: fuelType,
          hasAdblue: fuelType != 'Diesel',
        ),
      ))!;
      expect(vehicle.hasAdblue, isFalse);
      expect(await kinds(vehicle.id), isNot(contains('adblue')));
    }
  });

  test(
    'disabling removes the built-in reminder; re-enabling restores it',
    () async {
      final id = await seedVehicle();
      await vehicles.update(
        id,
        const VehiclePatch(
          make: 'Test',
          model: 'Diesel',
          fuelType: Patch('Diesel'),
          hasAdblue: true,
        ),
      );
      final first = (await adblue(id))!;
      await vehicles.update(
        id,
        const VehiclePatch(make: 'Test', model: 'Diesel', hasAdblue: false),
      );
      expect(await kinds(id), isNot(contains('adblue')));
      expect(await ReminderRepository(db).byId(first.reminderId!), isNull);
      await vehicles.update(
        id,
        const VehiclePatch(make: 'Test', model: 'Diesel', hasAdblue: true),
      );
      expect(await kinds(id), contains('adblue'));
      await vehicles.update(
        id,
        const VehiclePatch(
          make: 'Test',
          model: 'Diesel',
          fuelType: Patch('Gasoline'),
        ),
      );
      expect((await vehicles.byId(id))!.hasAdblue, isFalse);
      expect(await kinds(id), isNot(contains('adblue')));
    },
  );

  test('due after logs; only a saved check resets it', () async {
    final id = await seedVehicle();
    await vehicles.update(
      id,
      const VehiclePatch(
        make: 'Test',
        model: 'Diesel',
        fuelType: Patch('Diesel'),
        hasAdblue: true,
      ),
    );
    final first = (await adblue(id))!;
    for (var i = 0; i < 3; i++) {
      await ExpenseRepository(db).create(
        ExpenseInput(
          vehicleId: id,
          date: today,
          category: 'Parking',
          amount: 2,
          description: null,
        ),
      );
    }
    expect((await adblue(id))!.due, isTrue);
    await createLogAndCompleteReminder(
      db,
      ReminderLogLink(
        reminderId: first.reminderId,
        vehicleId: id,
        date: today,
        odometer: null,
      ),
      () => MaintenanceRepository(db).create(
        MaintenanceInput(
          vehicleId: id,
          date: today,
          serviceType: 'AdBlue',
          cost: 0,
          description: null,
        ),
      ),
    );
    final reset = (await adblue(id))!;
    expect(reset.logsSinceCheck, 0);
    expect(reset.due, isFalse);
    await checks.configure(first.id, 5, 20);
    final configured = (await adblue(id))!;
    expect(configured.logInterval, 5);
    expect(configured.dayInterval, 20);
  });
}
