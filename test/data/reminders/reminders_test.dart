import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/db/open_database.dart';
import 'package:mymovo/data/logs/expenses.dart';
import 'package:mymovo/data/logs/maintenance.dart';
import 'package:mymovo/data/patch.dart';
import 'package:mymovo/data/reminders/reminders.dart';
import 'package:mymovo/data/vehicles/vehicles.dart';

void main() {
  late AppDatabase db;
  late ReminderRepository reminders;
  late int car;
  final now = DateTime.utc(2026, 12, 23, 10, 30, 0, 123);

  setUp(() async {
    db = openMemoryDatabase();
    reminders = ReminderRepository(db, now: () => now);
    car = (await VehicleRepository(
      db,
    ).create(const NewVehicle(make: 'A', model: 'B')))!.id;
  });
  tearDown(() => db.close());

  Future<Reminder> make({
    String title = ' Oil ',
    String? dueDate,
    num? dueOdometer,
    String? frequencyType,
    num? frequencyValue,
    int? repeatCount,
    String? kind,
    String? description,
  }) async => (await reminders.create(
    ReminderInput(
      vehicleId: car,
      title: title,
      dueDate: dueDate,
      dueOdometer: dueOdometer,
      frequencyType: frequencyType,
      frequencyValue: frequencyValue,
      repeatCount: repeatCount,
      kind: kind,
      description: description,
      category: '  ',
    ),
  ))!;

  test('create trims and defaults', () async {
    final r = await make();
    expect(r.title, 'Oil');
    expect(r.category, isNull);
    expect(r.status, ReminderStatus.pending);
    expect(r.completedCount, 0);
    expect(r.notified, isFalse);
  });

  test('list order: pending, overdue, done; then due date, odometer', () async {
    final late = await make(title: 'late', dueDate: '2027-01-10');
    final soon = await make(title: 'soon', dueDate: '2026-12-30');
    final odo = await make(title: 'odo', dueOdometer: 5000);
    final over = await make(title: 'over', dueDate: '2026-01-01');
    await reminders.setNotified(over.id, true);
    final done = await make(title: 'done');
    await reminders.complete(done.id);
    expect((await reminders.list(car)).map((r) => r.title), [
      'soon',
      'late',
      'odo',
      'over',
      'done',
    ]);
    expect((await reminders.active(car)).map((r) => r.id), [
      soon.id,
      late.id,
      odo.id,
      over.id,
    ]);
    expect((await reminders.byId(over.id))!.status, ReminderStatus.overdue);
  });

  test(
    'safety-check reminders are hidden and delete disables the plan',
    () async {
      final r = await make(title: 'Tyres');
      await db.customStatement(
        '''INSERT INTO safety_check_plans
           (vehicle_id, kind, log_interval, day_interval, last_checked_at, log_cursor, reminder_id, enabled)
         VALUES (?, 'tires', 3, 30, '2026-12-01', '', ?, 1)''',
        [car, r.id],
      );
      expect(await reminders.list(null), isEmpty);
      await reminders.delete(r.id);
      final plan = await db
          .customSelect('SELECT enabled FROM safety_check_plans')
          .getSingle();
      expect(plan.read<int>('enabled'), 0);
    },
  );

  test(
    'update keeps absent fields; pending re-arms the notification',
    () async {
      final r = await make(dueDate: '2026-12-01', description: 'd');
      await reminders.setNotified(r.id, true);
      final kept = (await reminders.update(
        r.id,
        const ReminderPatch(title: ' New '),
      ))!;
      expect(kept.title, 'New');
      expect(kept.description, 'd');
      expect(kept.notified, isTrue);
      final cleared = (await reminders.update(
        r.id,
        const ReminderPatch(
          description: Patch('  '),
          status: ReminderStatus.pending,
        ),
      ))!;
      expect(cleared.description, isNull);
      expect(cleared.notified, isFalse);
      expect(await reminders.update(999, const ReminderPatch()), isNull);
    },
  );

  group('complete (legacy completeReminder)', () {
    test('days recurrence advances from the due date', () async {
      final r = await make(
        dueDate: '2026-12-20',
        frequencyType: 'days',
        frequencyValue: 30,
      );
      final c = (await reminders.complete(r.id))!;
      expect(c.dueDate, '2027-01-19');
      expect(c.status, ReminderStatus.pending);
      expect(c.completedCount, 1);
      expect(c.lastCompletedAt, '2026-12-23T10:30:00.123Z');
    });

    test('km recurrence advances the due odometer', () async {
      final r = await make(
        dueOdometer: 10000,
        frequencyType: 'km',
        frequencyValue: 5000,
      );
      expect((await reminders.complete(r.id))!.dueOdometer, 15000);
      final noDue = await make(frequencyType: 'hours', frequencyValue: 50);
      expect(
        (await reminders.complete(
          noDue.id,
          const ReminderCompletion(odometer: 120),
        ))!.dueOdometer,
        170,
      );
    });

    test('repeat count runs out; one-off reminders are done', () async {
      final r = await make(
        dueDate: '2026-12-20',
        frequencyType: 'days',
        frequencyValue: 7,
        repeatCount: 2,
      );
      expect((await reminders.complete(r.id))!.status, ReminderStatus.pending);
      final second = (await reminders.complete(r.id))!;
      expect(second.status, ReminderStatus.done);
      expect(second.completedCount, 2);
      // Completing a done reminder changes nothing.
      expect((await reminders.complete(r.id))!.completedCount, 2);
      expect(
        (await reminders.complete((await make()).id))!.status,
        ReminderStatus.done,
      );
    });

    test('logs maintenance or an expense for the work', () async {
      final service = await make(title: 'Service', dueOdometer: 900);
      await reminders.complete(
        service.id,
        const ReminderCompletion(
          serviceType: 'Oil change',
          partsCost: 30,
          laborCost: 20,
        ),
      );
      final m = (await MaintenanceRepository(db).list(car)).single;
      expect(m.serviceType, 'Oil change');
      expect(m.cost, 50);
      expect(m.odometer, 900);
      expect(m.date, '2026-12-23');
      expect(m.description, 'Service');

      final fee = await make(title: 'Registration', kind: ReminderKind.expense);
      await reminders.complete(
        fee.id,
        const ReminderCompletion(serviceType: 'Fees'),
      );
      final e = (await ExpenseRepository(db).list(car)).single;
      expect(e.category, 'Fees');
      expect(e.title, 'Registration');
    });
  });

  test('due checks use UTC today and the odometer', () async {
    final r = await make(dueDate: '2026-12-23', dueOdometer: 1000);
    expect(isReminderDue(r, 0, now: now), isTrue);
    final future = await make(dueDate: '2027-01-01', dueOdometer: 1000);
    expect(isReminderDue(future, 999, now: now), isFalse);
    expect(isReminderDue(future, 1000, now: now), isTrue);
    expect(isReminderWithinKm(future, 600, 500), isTrue);
    expect(isReminderWithinKm(future, 400, 500), isFalse);
    expect(isReminderWithinKm(future, null, 500), isTrue);
    expect(remindersDueForNotification([r, future], 10, now: now), [r]);
  });

  test('schedule ids are parsed from the description', () async {
    expect((await make(description: 'x [schedule:12] y')).scheduleId, 12);
    expect((await make(description: '[schedule:]')).scheduleId, 0);
    expect((await make(description: '[schedule:1.5]')).scheduleId, isNull);
    expect((await make(description: '[schedule:3')).scheduleId, isNull);
    expect((await make()).scheduleId, isNull);
  });

  test('seeded templates load default-first', () async {
    final seeded = openMemoryDatabase(
      seedJson: File('assets/seed/legacy_seed.json').readAsStringSync(),
    );
    addTearDown(seeded.close);
    final t = await ReminderRepository(seeded).templates();
    expect(t, hasLength(6));
    expect(t.first.isDefault, isTrue);
  });

  test('JS ISO strings always carry milliseconds', () {
    expect(
      jsIsoString(DateTime.utc(2026, 1, 2, 3, 4, 5)),
      '2026-01-02T03:04:05.000Z',
    );
  });
}
