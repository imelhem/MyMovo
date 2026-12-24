// Port of legacy-rn/test/integration/db/reminder-logging.test.ts.
import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/db/open_database.dart';
import 'package:mymovo/data/logs/expenses.dart';
import 'package:mymovo/data/logs/fuel_logs.dart';
import 'package:mymovo/data/logs/maintenance.dart';
import 'package:mymovo/data/reminders/reminder_logging.dart';
import 'package:mymovo/data/reminders/reminders.dart';
import 'package:mymovo/data/schedules/schedules.dart';
import 'package:mymovo/data/vehicles/vehicles.dart';

void main() {
  late AppDatabase db;
  late ReminderRepository reminders;
  late int vehicleId;
  const date = '2026-10-26';

  setUp(() async {
    db = openMemoryDatabase();
    reminders = ReminderRepository(db);
    vehicleId = (await VehicleRepository(db).create(
      const NewVehicle(make: 'A', model: 'B', name: 'Reminder test'),
    ))!.id;
  });
  tearDown(() => db.close());

  Future<Reminder> make(
    String title, {
    String? kind,
    String? status,
    String? description,
    num? dueOdometer,
    String? frequencyType,
    num? frequencyValue,
  }) async => (await reminders.create(
    ReminderInput(
      vehicleId: vehicleId,
      title: title,
      kind: kind,
      status: status,
      description: description,
      dueOdometer: dueOdometer,
      frequencyType: frequencyType,
      frequencyValue: frequencyValue,
    ),
  ))!;

  Future<Expense> expense([String category = 'Parking', num amount = 5]) =>
      ExpenseRepository(db).create(
        ExpenseInput(
          vehicleId: vehicleId,
          date: date,
          category: category,
          amount: amount,
          description: null,
        ),
      );

  Future<MaintenanceRecord> service([
    String type = 'Oil',
    num cost = 10,
    num? odometer,
  ]) => MaintenanceRepository(db).create(
    MaintenanceInput(
      vehicleId: vehicleId,
      date: date,
      serviceType: type,
      cost: cost,
      description: null,
      odometer: odometer,
    ),
  );

  test(
    'routes Log it to new logs using reminderId, never the reminder edit id',
    () {
      expect(
        reminderLogLocation(id: 3, vehicleId: 8, kind: 'expense'),
        '/expense-form?reminderId=3&vehicleId=8',
      );
      expect(
        reminderLogLocation(id: 4, vehicleId: 8, kind: 'maintenance'),
        startsWith('/maintenance-form?'),
      );
      expect(
        reminderLogLocation(id: 4, vehicleId: 8),
        startsWith('/maintenance-form?'),
      );
    },
  );

  for (final kind in ['expense', 'maintenance']) {
    test('saving a $kind log completes its one-time reminder', () async {
      final reminder = await make('Service', kind: kind);
      final link = ReminderLogLink(
        reminderId: reminder.id,
        vehicleId: vehicleId,
        odometer: 110,
        date: date,
      );
      await createLogAndCompleteReminder(
        db,
        link,
        kind == 'expense' ? expense : service,
      );
      expect(await reminders.active(vehicleId), isEmpty);
      final after = (await reminders.byId(reminder.id))!;
      expect(after.status, 'done');
      expect(after.completedCount, 1);
      expect(
        kind == 'expense'
            ? await ExpenseRepository(db).list(vehicleId)
            : await MaintenanceRepository(db).list(vehicleId),
        hasLength(1),
      );
    });
  }

  test(
    'opening a logging route leaves the reminder open until a log is saved',
    () async {
      final reminder = await make('Oil');
      reminderLogRoute(reminder);
      expect((await reminders.byId(reminder.id))!.status, 'pending');
      expect(await MaintenanceRepository(db).list(vehicleId), isEmpty);
    },
  );

  test('a failed record write leaves the reminder open', () async {
    final reminder = await make('Oil');
    await expectLater(
      createLogAndCompleteReminder(
        db,
        ReminderLogLink(
          reminderId: reminder.id,
          vehicleId: vehicleId,
          odometer: null,
        ),
        () async => throw StateError('Storage failed'),
      ),
      throwsA(isA<StateError>()),
    );
    expect((await reminders.byId(reminder.id))!.status, 'pending');
  });

  test('a failure marking done rolls back the new log as well', () async {
    final reminder = await make('Oil');
    await db.customStatement(
      "CREATE TRIGGER reject_reminder_completion BEFORE UPDATE OF status ON reminders BEGIN SELECT RAISE(ABORT, 'completion failed'); END;",
    );
    await expectLater(
      createLogAndCompleteReminder(
        db,
        ReminderLogLink(
          reminderId: reminder.id,
          vehicleId: vehicleId,
          odometer: null,
        ),
        expense,
      ),
      throwsA(predicate((e) => '$e'.contains('completion failed'))),
    );
    expect(await ExpenseRepository(db).list(vehicleId), isEmpty);
    expect((await reminders.byId(reminder.id))!.status, 'pending');
  });

  test(
    'rejects a stale reminder or a mismatched vehicle before creating a record',
    () async {
      final done = await make('Oil', status: 'done');
      var calls = 0;
      Future<Object?> create() async {
        calls++;
        return null;
      }

      await expectLater(
        createLogAndCompleteReminder(
          db,
          ReminderLogLink(
            reminderId: done.id,
            vehicleId: vehicleId,
            odometer: null,
          ),
          create,
        ),
        throwsA(isA<ReminderLogException>()),
      );
      final open = await make('Oil');
      await expectLater(
        createLogAndCompleteReminder(
          db,
          ReminderLogLink(
            reminderId: open.id,
            vehicleId: vehicleId + 100,
            odometer: null,
          ),
          create,
        ),
        throwsA(isA<ReminderLogException>()),
      );
      expect(calls, 0);
    },
  );

  test('advances recurring reminders only after the record saves', () async {
    final reminder = await make(
      'Oil',
      dueOdometer: 100,
      frequencyType: 'km',
      frequencyValue: 1000,
    );
    await createLogAndCompleteReminder(
      db,
      ReminderLogLink(
        reminderId: reminder.id,
        vehicleId: vehicleId,
        odometer: 110,
        date: date,
      ),
      service,
    );
    final after = (await reminders.byId(reminder.id))!;
    expect(after.status, 'pending');
    expect(after.completedCount, 1);
    expect(after.dueOdometer, 1100);
  });

  test('resets the service schedule so a logged generated reminder cannot immediately reappear', () async {
    final schedules = ScheduleRepository(db);
    final schedule = (await schedules.create(
      MaintenanceScheduleInput(
        vehicleId: vehicleId,
        name: 'Oil',
        distanceInterval: 1000,
        lastDistance: 0,
      ),
      today: date,
    ))!;
    final reminder = await make(
      'Oil',
      description: '[schedule:${schedule.id}]',
      dueOdometer: 1000,
      frequencyType: 'km',
      frequencyValue: 1000,
    );
    await createLogAndCompleteReminder(
      db,
      ReminderLogLink(
        reminderId: reminder.id,
        vehicleId: vehicleId,
        odometer: 1100,
        date: date,
      ),
      () => service('Oil', 10, 1100),
    );
    expect((await reminders.byId(reminder.id))!.status, 'done');
    final after = (await schedules.byId(schedule.id))!;
    expect(after.lastDistance, 1100);
    expect(after.lastServiceDate, date);
    expect(after.nextDueDistance, 2100);
  });

  for (final kind in ['expense', 'maintenance']) {
    test(
      'attaches a $kind log after the reminder was already marked done without completing it again',
      () async {
        final reminder = await make('Tax', kind: kind, status: 'done');
        final link = ReminderLogLink(
          reminderId: reminder.id,
          vehicleId: vehicleId,
          odometer: 110,
          date: date,
          allowCompleted: true,
          completionCount: 0,
        );
        Future<Object?> create() =>
            kind == 'expense' ? expense('Tax', 49) : service('Tax', 49);
        await createLogAndCompleteReminder(db, link, create);
        await createLogAndCompleteReminder(db, link, create);
        final after = (await reminders.byId(reminder.id))!;
        expect(after.completedCount, 0);
        expect(after.status, 'done');
        expect(
          kind == 'expense'
              ? await ExpenseRepository(db).list(vehicleId)
              : await MaintenanceRepository(db).list(vehicleId),
          hasLength(1),
        );
      },
    );
  }

  test('retrying the same recurring-reminder form never creates the next occurrence', () async {
    final reminder = await make(
      'Tax',
      kind: 'expense',
      frequencyType: 'km',
      frequencyValue: 1000,
      dueOdometer: 100,
    );
    final link = ReminderLogLink(
      reminderId: reminder.id,
      vehicleId: vehicleId,
      odometer: 110,
      date: date,
      allowCompleted: true,
      completionCount: 1,
    );
    await createLogAndCompleteReminder(db, link, () => expense('Tax', 49));
    await createLogAndCompleteReminder(db, link, () => expense('Tax', 49));
    expect(await ExpenseRepository(db).list(vehicleId), hasLength(1));
    expect((await reminders.byId(reminder.id))!.completedCount, 1);
  });

  test('a fuel log completes its reminder without a link row', () async {
    // Deliberate change from legacy, which put the fuel log id in
    // maintenance_id and broke the foreign key.
    final reminder = await make('Refuel');
    await createLogAndCompleteReminder(
      db,
      ReminderLogLink(
        reminderId: reminder.id,
        vehicleId: vehicleId,
        odometer: 120,
        date: date,
      ),
      () => FuelLogRepository(db).create(
        FuelLogInput(
          vehicleId: vehicleId,
          date: date,
          odometer: 120,
          liters: 30,
          cost: 60,
          pricePerLiter: 2,
          fullTank: false,
          station: null,
        ),
      ),
    );
    expect((await reminders.byId(reminder.id))!.status, ReminderStatus.done);
    expect(await FuelLogRepository(db).list(vehicleId), hasLength(1));
    final links = await db
        .customSelect('SELECT * FROM reminder_log_links')
        .get();
    expect(links, isEmpty);
  });
}
