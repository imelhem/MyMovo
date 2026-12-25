// Port of legacy-rn/test/integration/db/log-saving-atomic.test.ts. Each
// case injects a failure after the parent write and checks that the whole
// operation rolls back.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/db/open_database.dart';
import 'package:mymovo/data/log_save.dart';
import 'package:mymovo/data/logs/expenses.dart';
import 'package:mymovo/data/logs/fuel_logs.dart';
import 'package:mymovo/data/logs/maintenance.dart';
import 'package:mymovo/data/reminders/reminder_logging.dart';
import 'package:mymovo/data/reminders/reminders.dart';
import 'package:mymovo/data/sql.dart';
import 'package:mymovo/data/vehicles/vehicles.dart';

void main() {
  late AppDatabase db;
  late int vehicleId;

  setUp(() async {
    db = openMemoryDatabase();
    vehicleId = (await VehicleRepository(
      db,
    ).create(const NewVehicle(make: 'A', model: 'B')))!.id;
  });
  tearDown(() => db.close());

  ExpenseInput expense({num amount = 5}) => ExpenseInput(
    vehicleId: vehicleId,
    date: '2026-11-02',
    category: 'Parking',
    amount: amount,
    description: null,
  );
  FuelLogInput fuel() => FuelLogInput(
    vehicleId: vehicleId,
    date: '2026-11-02',
    odometer: 100,
    liters: 10,
    cost: 20,
    pricePerLiter: 2,
    fullTank: true,
    station: null,
  );
  Future<int> count(String table) async =>
      (await db.customSelect('SELECT COUNT(*) AS n FROM $table').getSingle())
          .read<int>('n');
  Future<void> failInserts(String table) => db.customStatement(
    "CREATE TRIGGER fail_item BEFORE INSERT ON $table BEGIN SELECT RAISE(ABORT, 'simulated item failure'); END",
  );

  test('an expense rolls its parent back when its items fail', () async {
    await failInserts('expense_items');
    await expectLater(
      createLogAndCompleteReminder(
        db,
        ReminderLogLink(reminderId: null, vehicleId: vehicleId, odometer: null),
        () => ExpenseRepository(db).create(expense()),
      ),
      throwsA(anything),
    );
    expect(await count('expenses'), 0);
    expect(await count('expense_items'), 0);
  });

  test('a service rolls its parent back when its items fail', () async {
    await failInserts('maintenance_items');
    await expectLater(
      MaintenanceRepository(db).create(
        MaintenanceInput(
          vehicleId: vehicleId,
          date: '2026-11-02',
          serviceType: 'Oil',
          cost: 5,
          description: null,
        ),
      ),
      throwsA(anything),
    );
    expect(await count('maintenance_records'), 0);
    expect(await count('maintenance_items'), 0);
  });

  test('a fuel row rolls back when the odometer update fails', () async {
    await db.customStatement(
      "CREATE TRIGGER fail_meter BEFORE UPDATE ON vehicles BEGIN SELECT RAISE(ABORT, 'simulated meter failure'); END",
    );
    await expectLater(FuelLogRepository(db).create(fuel()), throwsA(anything));
    expect(await count('fuel_logs'), 0);
  });

  test('a failed expense edit keeps the old parent and items', () async {
    final original = await ExpenseRepository(db).create(expense());
    await failInserts('expense_items');
    await expectLater(
      ExpenseRepository(db).update(original.id, expense(amount: 99)),
      throwsA(anything),
    );
    expect(await count('expense_items'), 1);
    final row = await db
        .customSelect(
          'SELECT amount FROM expenses WHERE id = ?',
          variables: sqlArgs([original.id]),
        )
        .getSingle();
    expect(row.data['amount'], 5);
  });

  test(
    'a reminder-linked expense rolls back, leaving the reminder pending',
    () async {
      final reminder = (await ReminderRepository(db).create(
        ReminderInput(vehicleId: vehicleId, title: 'Parking', kind: 'expense'),
      ))!;
      await failInserts('expense_items');
      await expectLater(
        createLogAndCompleteReminder(
          db,
          ReminderLogLink(
            reminderId: reminder.id,
            vehicleId: vehicleId,
            odometer: null,
          ),
          () => ExpenseRepository(db).create(expense()),
        ),
        throwsA(anything),
      );
      expect(await count('expenses'), 0);
      expect(
        (await ReminderRepository(db).byId(reminder.id))!.status,
        'pending',
      );
    },
  );

  test('a deleted fuel edit target is rejected', () async {
    final before = (await VehicleRepository(db).byId(vehicleId))!.odometer;
    await expectLater(
      FuelLogRepository(db).update(9999, fuel()),
      throwsA(predicate((e) => e.toString() == 'Log no longer exists')),
    );
    expect((await VehicleRepository(db).byId(vehicleId))!.odometer, before);
  });

  test(
    'a queued save rechecks permission and never runs unauthorised work',
    () async {
      final release = Completer<void>();
      final started = Completer<void>();
      final blocker = withLogTransaction(db, () async {
        started.complete();
        await release.future;
      });
      await started.future;
      var allowed = true;
      var called = false;
      final pending = saveAuthorizedLog(db, () => allowed, () async {
        called = true;
      });
      final rejected = expectLater(
        pending,
        throwsA(isA<LogPermissionDenied>()),
      );
      allowed = false;
      release.complete();
      await blocker;
      await rejected;
      expect(called, isFalse);
    },
  );

  test('revoking permission during the save rolls it back', () async {
    var allowed = true;
    await expectLater(
      saveAuthorizedLog(db, () => allowed, () async {
        await ExpenseRepository(db).create(expense());
        allowed = false;
      }),
      throwsA(isA<LogPermissionDenied>()),
    );
    expect(await count('expenses'), 0);
  });

  test(
    'a retry after a failed item write does not duplicate the parent',
    () async {
      await failInserts('expense_items');
      await expectLater(
        ExpenseRepository(db).create(expense()),
        throwsA(anything),
      );
      await db.customStatement('DROP TRIGGER fail_item');
      await ExpenseRepository(db).create(expense());
      expect(await count('expenses'), 1);
      expect(await count('expense_items'), 1);
    },
  );
}
