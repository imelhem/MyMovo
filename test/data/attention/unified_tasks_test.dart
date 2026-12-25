// Port of legacy-rn/test/integration/db/unified-tasks.test.ts.
import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/activity/activity.dart';
import 'package:mymovo/data/attention/attention.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/db/open_database.dart';
import 'package:mymovo/data/reminders/reminders.dart';
import 'package:mymovo/data/reminders/task_duplicates.dart';
import 'package:mymovo/data/schedules/schedule_reminders.dart';
import 'package:mymovo/data/schedules/schedules.dart';
import 'package:mymovo/data/vehicles/vehicles.dart';

void main() {
  late AppDatabase db;
  late int vehicle;

  Future<int> seedVehicle() async =>
      (await VehicleRepository(db)
              .create(const NewVehicle(make: 'A', model: 'B')))!
          .id;

  setUp(() async {
    db = openMemoryDatabase();
    vehicle = await seedVehicle();
  });
  tearDown(() => db.close());

  test('a similarly named task is found across both forms, per car', () async {
    final schedule = await ScheduleRepository(db).create(
      MaintenanceScheduleInput(
        vehicleId: vehicle,
        name: 'Oil Change',
        timeIntervalDays: 365,
        lastServiceDate: '2026-10-01',
      ),
    );
    expect(schedule, isNotNull);
    final duplicate = await findTaskDuplicate(db, vehicle, ' oil-change ');
    expect(Uri.parse(duplicate!).path, '/maintenance-schedule-form');
    final other = await seedVehicle();
    expect(await findTaskDuplicate(db, other, 'Oil Change'), isNull);
  });

  test('completed tasks are not duplicates', () async {
    final reminders = ReminderRepository(db);
    final reminder = (await reminders.create(
      ReminderInput(vehicleId: vehicle, title: 'Insurance'),
    ))!;
    expect(
      Uri.parse((await findTaskDuplicate(db, vehicle, 'Insurance'))!).path,
      '/reminder-form',
    );
    await reminders.complete(reminder.id);
    expect((await reminders.byId(reminder.id))!.status, 'done');
    expect(await findTaskDuplicate(db, vehicle, 'Insurance'), isNull);
  });

  test(
    'a recurring plan shows once; its generated links stay out of history',
    () async {
      final schedule = (await ScheduleRepository(db).create(
        MaintenanceScheduleInput(
          vehicleId: vehicle,
          name: 'Oil',
          timeIntervalDays: 10,
          lastServiceDate: '2026-01-01',
        ),
      ))!;
      await syncScheduleReminders(db, vehicleId: vehicle);
      final items = await loadAttention(db, vehicle);
      expect(
        items.where((i) => i.schedule?.schedule.id == schedule.id),
        hasLength(1),
      );
      expect(items.where((i) => i.kind == AttentionKind.reminder), isEmpty);
      final item = items.firstWhere(
        (i) => i.schedule?.schedule.id == schedule.id,
      );
      await attentionLogRoute(db, item);
      expect(
        (await ActivityRepository(db).load(vehicle))
            .where((i) => i.kind == ActivityKind.reminder),
        isEmpty,
      );
      await ScheduleRepository(db).delete(schedule.id);
      await syncScheduleReminders(db, vehicleId: vehicle);
      expect(await loadAttention(db, vehicle), isEmpty);
    },
  );

  test('one one-time task triggered by date or odometer', () async {
    final reminders = ReminderRepository(db);
    final reminder = (await reminders.create(
      ReminderInput(
        vehicleId: vehicle,
        title: 'Inspection',
        dueDate: '2099-01-01',
        dueOdometer: 0,
      ),
    ))!;
    final items = await loadAttention(db, vehicle);
    final mine = items.where((i) => i.reminder?.id == reminder.id);
    expect(mine, hasLength(1));
    expect(mine.single.status, AttentionStatus.overdue);
    await reminders.complete(reminder.id);
    expect(
      (await loadAttention(
        db,
        vehicle,
      )).where((i) => i.reminder?.id == reminder.id),
      isEmpty,
    );
  });
}
