// Port of legacy-rn/test/integration/db/reminder-workspace.test.ts.
import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/attention/attention.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/db/open_database.dart';
import 'package:mymovo/data/reminders/reminders.dart';
import 'package:mymovo/data/schedules/schedules.dart';
import 'package:mymovo/data/vehicles/vehicles.dart';

void main() {
  late AppDatabase db;
  late int first;
  late int second;
  setUp(() async {
    db = openMemoryDatabase();
    final vehicles = VehicleRepository(db);
    first = (await vehicles.create(const NewVehicle(make: 'A', model: 'B')))!
        .id;
    second = (await vehicles.create(const NewVehicle(make: 'C', model: 'D')))!
        .id;
  });
  tearDown(() => db.close());

  test(
    'filters one car or all cars without duplicating recurring tasks',
    () async {
      final reminders = ReminderRepository(db);
      await reminders.create(
        ReminderInput(
          vehicleId: first,
          title: 'Insurance',
          dueDate: '2020-01-01',
        ),
      );
      await reminders.create(
        ReminderInput(vehicleId: second, title: 'Tax', dueDate: '2099-01-01'),
      );
      await ScheduleRepository(db).create(
        MaintenanceScheduleInput(
          vehicleId: second,
          name: 'Oil',
          distanceInterval: 1000,
          lastDistance: 0,
        ),
      );
      expect(
        (await loadAttentionWorkspace(db, first)).items.map((i) => i.title),
        ['Insurance'],
      );
      final all = await loadAttentionWorkspace(db, null);
      expect(all.items, hasLength(3));
      expect(all.vehicleCount, 2);
      expect(all.items.map((i) => i.key).toSet(), hasLength(3));
    },
  );

  test('only counts actual service completion, advances both triggers, and preserves the log-free completion', () async {
    const today = '2026-10-28';
    final schedules = ScheduleRepository(db);
    final schedule = (await schedules.create(
      MaintenanceScheduleInput(
        vehicleId: first,
        name: 'Oil',
        distanceInterval: 1000,
        timeIntervalDays: 30,
        lastDistance: 0,
        lastServiceDate: today,
      ),
      today: today,
    ))!;
    expect(
      (await loadAttentionWorkspace(
        db,
        first,
        today: today,
      )).completedThisMonth,
      0,
    );
    final item = (await loadAttentionWorkspace(
      db,
      first,
      today: today,
    )).items.firstWhere((i) => i.schedule?.id == schedule.id);
    await markAttentionServiced(db, item, today: today);
    expect((await schedules.byId(schedule.id))!.nextDueDate, '2026-11-27');
    expect(
      (await loadAttentionWorkspace(
        db,
        first,
        today: today,
      )).completedThisMonth,
      1,
    );
    expect(
      (await loadAttentionWorkspace(
        db,
        second,
        today: today,
      )).completedThisMonth,
      0,
    );
    final count = await db
        .customSelect('SELECT COUNT(*) AS c FROM maintenance_records')
        .getSingle();
    expect(count.read<int>('c'), 0);
  });
}
