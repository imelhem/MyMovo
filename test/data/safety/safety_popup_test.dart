// Port of legacy-rn/test/integration/db/safety-popup.test.ts.
import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/core/dates.dart';
import 'package:mymovo/data/activity/activity.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/db/open_database.dart';
import 'package:mymovo/data/reminders/reminders.dart';
import 'package:mymovo/data/safety/safety_checks.dart';
import 'package:mymovo/data/vehicles/vehicles.dart';

void main() {
  late AppDatabase db;
  late int vehicle;
  late SafetyCheckRepository checks;

  setUp(() async {
    db = openMemoryDatabase();
    checks = SafetyCheckRepository(db);
    vehicle = (await VehicleRepository(
      db,
    ).create(const NewVehicle(make: 'A', model: 'B')))!.id;
  });
  tearDown(() => db.close());

  test('generated checks stay out of reminder lists and history; manual '
      'reminders stay in', () async {
    await checks.sync(vehicle);
    await ReminderRepository(db).create(
      ReminderInput(
        vehicleId: vehicle,
        title: 'My tire appointment',
        dueDate: todayIso(),
      ),
    );
    final reminders = ReminderRepository(db);
    expect((await reminders.active(vehicle)).map((r) => r.title), [
      'My tire appointment',
    ]);
    expect((await reminders.list(vehicle)).map((r) => r.title), [
      'My tire appointment',
    ]);
    final activity = await ActivityRepository(db).load(vehicle);
    expect(
      activity.where((i) => i.kind == ActivityKind.reminder),
      hasLength(1),
    );
  });

  test(
    'a 24-hour snooze persists; completing resets counters without a log',
    () async {
      final plans = await checks.sync(vehicle);
      await db.customStatement(
        "UPDATE safety_check_plans SET last_checked_at='2020-01-01', enabled=0 WHERE vehicle_id=?",
        [vehicle],
      );
      await db.customStatement(
        'UPDATE safety_check_plans SET enabled=1 WHERE id=?',
        [plans.first.id],
      );
      final now = DateTime.now().millisecondsSinceEpoch;
      final prompt = await checks.duePrompt(vehicle, nowMs: now);
      expect(prompt?.id, plans.first.id);
      await checks.snoozePrompt(plans.first.id, nowMs: now);
      expect(await checks.duePrompt(vehicle, nowMs: now + 1000), isNull);
      expect(
        (await checks.duePrompt(vehicle, nowMs: now + 86400001))?.id,
        plans.first.id,
      );
      await checks.complete(prompt!.reminderId!);
      final next = (await checks.sync(vehicle))
          .firstWhere((p) => p.id == plans.first.id);
      expect(next.due, isFalse);
      expect(next.logsSinceCheck, 0);
      expect(next.lastCheckedAt, todayIso());
      expect(await ActivityRepository(db).load(vehicle), isEmpty);
    },
  );
}
