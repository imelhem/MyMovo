// Ports legacy-rn/test/integration/notifications/refueling.test.ts, plus the
// date reminders of legacy-rn/src/services/notifications.ts and the
// first-launch cleanup of refueling states.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/app/format.dart';
import 'package:mymovo/core/services/notifications.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/db/open_database.dart';
import 'package:mymovo/data/reminders/reminders.dart';
import 'package:mymovo/data/settings/app_settings.dart';

class FakePort implements NotificationPort {
  final scheduled = <int, ({DateTime at, String title, String body})>{};
  final shown = <int, ({String title, String body})>{};
  final cancelled = <int>[];
  var scheduleCalls = 0;
  var allowed = true;
  Object? failNextSchedule;

  @override
  bool get supported => true;
  @override
  Future<void> createChannel() async {}
  @override
  Future<bool> granted() async => allowed;
  @override
  Future<bool> request() async => allowed;
  @override
  Future<Set<int>> pendingIds() async => scheduled.keys.toSet();
  @override
  Future<void> cancel(int id) async {
    cancelled.add(id);
    scheduled.remove(id);
  }

  @override
  Future<void> show(int id, String title, String body) async =>
      shown[id] = (title: title, body: body);

  @override
  Future<void> schedule(int id, DateTime at, String title, String body) async {
    if (failNextSchedule case final e?) {
      failNextSchedule = null;
      throw e;
    }
    scheduleCalls++;
    scheduled[id] = (at: at, title: title, body: body);
  }
}

final now = DateTime(2026, 10, 29, 8);
final car = refuelingNotificationId(1);

void main() {
  late AppDatabase db;
  late FakePort port;
  late RefuelingNotifications refueling;

  setUp(() async {
    db = openMemoryDatabase();
    port = FakePort();
    refueling = RefuelingNotifications(db, port, now: () => now);
    await db.customStatement(
      "INSERT INTO vehicles (make, model, fuel_type, created_at) VALUES ('Toyota', 'Corolla', 'Gasoline', '2026-10-28 12:00:00')",
    );
  });
  tearDown(() => db.close());

  Future<void> sync() => refueling.sync(language: 'en');
  Future<void> save(Map<SettingKey, Object> patch) =>
      SettingsRepository(db).save(patch);

  group('refueling', () {
    test(
      'seven local days later at the preferred time, even with no logs',
      () async {
        await save({SettingKey.reminderTime: '10:30'});
        await sync();
        expect(port.scheduled[car]!.at, DateTime(2026, 11, 4, 10, 30));
        expect(port.scheduled[car]!.title, 'Time to log a refueling');
        expect(port.scheduled[car]!.body, contains('Toyota Corolla'));
      },
    );

    test(
      'uses the latest refueling, not a later DEF or charging entry',
      () async {
        await db.customStatement(
          "INSERT INTO fuel_logs (vehicle_id, date, fuel_type, liters, cost) VALUES (1, '2026-10-27', 'Gasoline', 20, 30), (1, '2026-10-28', 'DEF', 2, 5), (1, '2026-10-29', 'Electric', 10, 5)",
        );
        await sync();
        expect(port.scheduled[car]!.at, DateTime(2026, 11, 3, 9));
      },
    );

    test(
      'no duplicate for a scheduled or delivered one; a new log resets it',
      () async {
        await sync();
        await sync();
        expect(port.scheduleCalls, 1);
        await db.customStatement(
          "INSERT INTO fuel_logs (vehicle_id, date, liters, cost) VALUES (1, '2026-10-29', 20, 30)",
        );
        await sync();
        expect(port.scheduleCalls, 2);
        expect(port.scheduled[car]!.at, DateTime(2026, 11, 5, 9));
      },
    );

    test('switching off cancels; switching on schedules again', () async {
      await sync();
      await save({SettingKey.reminderRefueling: false});
      await sync();
      expect(port.cancelled, contains(car));
      expect(port.scheduled, isEmpty);
      await save({SettingKey.reminderRefueling: true});
      await sync();
      expect(port.scheduleCalls, 2);
    });

    test('nothing for inactive or electric vehicles', () async {
      await db.customStatement(
        'UPDATE vehicles SET is_active = 0 WHERE id = 1',
      );
      await db.customStatement(
        "INSERT INTO vehicles (make, model, fuel_type) VALUES ('Tesla', '3', 'Electric')",
      );
      await sync();
      expect(port.scheduleCalls, 0);
    });

    test(
      'not marked scheduled when permission is denied or scheduling fails',
      () async {
        port.allowed = false;
        await sync();
        expect(port.scheduleCalls, 0);
        port.allowed = true;
        port.failNextSchedule = Exception('OS scheduling failed');
        await expectLater(sync(), throwsA(isA<Exception>()));
        await sync();
        expect(port.scheduleCalls, 1);
      },
    );

    test('overlapping calls do not duplicate', () async {
      await Future.wait([sync(), sync()]);
      expect(port.scheduleCalls, 1);
    });

    test('an overdue alert moves to the next preferred time', () {
      expect(
        refuelingReminderDate('2026-09-01', '09:00', DateTime(2026, 10, 29, 8)),
        DateTime(2026, 10, 29, 9),
      );
      expect(
        refuelingReminderDate(
          '2026-09-01',
          '09:00',
          DateTime(2026, 10, 29, 10),
        ),
        DateTime(2026, 10, 30, 9),
      );
      expect(refuelingReminderDate('bad', '09:00', now), isNull);
      // An invalid time falls back to 09:00.
      expect(
        refuelingReminderDate('2026-10-28', '25:00', now),
        DateTime(2026, 11, 4, 9),
      );
    });

    test('maintenance reconciliation keeps the refueling schedules', () async {
      await sync();
      port.scheduled[42] = (at: now, title: 't', body: 'b');
      port.cancelled.clear();
      await ReminderNotifications(db, port).cancelAllReminderNotifications();
      expect(port.cancelled, [42]);
      expect(port.scheduled.keys, [car]);
    });

    test('first launch forgets only undelivered legacy schedules', () async {
      Future<void> state(int id, String anchor) => db.customStatement(
        'INSERT INTO app_settings (key, value) VALUES (?, ?)',
        [
          '$refuelingStatePrefix$id',
          jsonEncode([anchor, '09:00', 'en', 'Car $id']),
        ],
      );
      await state(1, '2026-10-28 12:00:00'); // due 4 Nov: still pending
      await state(2, '2026-09-01'); // due 8 Sep: delivered
      await refueling.forgetUndeliveredLegacySchedules();
      final keys = [
        for (final r
            in await db
                .customSelect(
                  "SELECT key FROM app_settings WHERE key LIKE 'refueling_notification:%'",
                )
                .get())
          r.read<String>('key'),
      ];
      expect(keys, ['${refuelingStatePrefix}2']);
      await sync();
      expect(port.scheduled.keys, contains(car));
    });
  });

  group('date reminders', () {
    Reminder reminder({
      int id = 7,
      String? dueDate = '2026-11-02',
      String? time,
      String? category,
      num? dueOdometer,
      String? description,
    }) => Reminder(
      id: id,
      vehicleId: 1,
      title: 'Oil change',
      description: description,
      attachments: null,
      kind: 'maintenance',
      category: category,
      dueDate: dueDate,
      time: time,
      dueOdometer: dueOdometer,
      frequencyType: null,
      frequencyValue: null,
      periodUnit: null,
      periodValue: null,
      repeatCount: null,
      completedCount: 0,
      status: 'pending',
      notified: false,
      lastCompletedAt: null,
      createdAt: '2026-10-01',
    );

    test('own time, else the Settings time; nothing in the past', () async {
      final service = ReminderNotifications(db, port, now: () => now);
      expect(
        await service.scheduleDateReminder(reminder(time: '07:15'), '09:00'),
        isTrue,
      );
      expect(port.scheduled[7]!.at, DateTime(2026, 11, 2, 7, 15));
      expect(port.scheduled[7]!.title, 'Maintenance reminder');
      expect(port.scheduled[7]!.body, 'Oil change');
      await service.scheduleDateReminder(
        reminder(id: 8, time: 'soon'),
        '18:00',
      );
      expect(port.scheduled[8]!.at, DateTime(2026, 11, 2, 18));
      expect(
        await service.scheduleDateReminder(
          reminder(id: 9, dueDate: '2026-10-29'),
          '07:00',
        ),
        isFalse,
      );
      expect(
        await service.scheduleDateReminder(
          reminder(id: 10, dueDate: null),
          '09:00',
        ),
        isFalse,
      );
    });

    test('the due body lists what is set, in legacy order', () {
      String km(num v) => '${v.toInt()} km';
      expect(
        dueBody(
          reminder(
            category: 'Engine',
            time: '09:00',
            dueOdometer: 5000,
            description: 'Use 5W-30',
          ),
          km,
        ),
        'Engine · 2026-11-02 at 09:00 · odometer 5000 km · Use 5W-30',
      );
      expect(dueBody(reminder(dueDate: null), km), 'Reminder is due');
    });

    test('a newly due reminder is shown once and marked notified', () async {
      final reminders = ReminderRepository(db, now: () => now);
      await reminders.create(
        const ReminderInput(
          vehicleId: 1,
          title: 'Inspection',
          dueDate: '2026-10-01',
        ),
      );
      final service = ReminderNotifications(db, port, now: () => now);
      final format = AppFormat(await SettingsRepository(db).load(), 'en');
      await service.notifyNewlyDueReminders(format);
      await service.notifyNewlyDueReminders(format);
      expect(port.shown.values.map((s) => s.title), ['Inspection']);
      expect(port.shown.values.single.body, '2026-10-01');
    });
  });
}
