// Port of legacy-rn/test/unit/db/maintenance-schedules.test.ts.
import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/db/open_database.dart';
import 'package:mymovo/data/reminders/reminders.dart';
import 'package:mymovo/data/schedules/schedule_engine.dart';
import 'package:mymovo/data/schedules/schedule_reminders.dart';
import 'package:mymovo/data/schedules/schedules.dart';
import 'package:mymovo/data/vehicles/vehicles.dart';

const today = '2026-06-01';
DateTime fixedNow() => DateTime(2026, 6, 1, 9);

void main() {
  group('engine', () {
    test('scheduleTrigger', () {
      expect(scheduleTrigger(10000, null), ScheduleTrigger.distance);
      expect(scheduleTrigger(null, 180), ScheduleTrigger.date);
      expect(scheduleTrigger(10000, 180), ScheduleTrigger.hybrid);
      expect(scheduleTrigger(0, 0), ScheduleTrigger.none);
      expect(scheduleTrigger(-5, null), ScheduleTrigger.none);
    });

    test('date helpers', () {
      expect(addDays('2026-06-01', 30), '2026-07-01');
      expect(addDays('2026-12-15', 30), '2027-01-14');
      expect(addDays('2026-03-01', -1), '2026-02-28');
      expect(addDays('2028-03-01', -1), '2028-02-29');
      expect(daysBetween('2026-06-01', '2026-06-11'), 10);
      expect(daysBetween('2026-06-11', '2026-06-01'), -10);
      expect(daysBetween('2026-06-01', '2026-06-01'), 0);
      expect(daysBetween('nonsense', '2026-06-01'), isNull);
    });

    NextDue next(num? d, num? t, num? lastD, String? lastS, num odo) =>
        computeNextDue(
          distanceInterval: d,
          timeIntervalDays: t,
          lastDistance: lastD,
          lastServiceDate: lastS,
          fallbackOdometer: odo,
          fallbackToday: today,
        );

    test('computeNextDue', () {
      expect(next(10000, null, 120000, null, 125000), (
        nextDueDistance: 130000,
        nextDueDate: null,
      ));
      expect(next(10000, null, null, null, 200000).nextDueDistance, 210000);
      expect(next(null, 180, null, '2026-01-01', 0), (
        nextDueDistance: null,
        nextDueDate: '2026-06-30',
      ));
      expect(next(10000, 180, 100000, '2026-01-01', 100000), (
        nextDueDistance: 110000,
        nextDueDate: '2026-06-30',
      ));
    });

    ScheduleStatus status(num? d, num? t, num? nd, String? ndate, num odo) =>
        effectiveScheduleStatus(
          distanceInterval: d,
          timeIntervalDays: t,
          nextDueDistance: nd,
          nextDueDate: ndate,
          odometer: odo,
          today: today,
        );

    test('effectiveScheduleStatus', () {
      expect(status(10000, null, 130000, null, 100000), ScheduleStatus.normal);
      expect(status(10000, null, 100500, null, 100000), ScheduleStatus.dueSoon);
      expect(status(10000, null, 100501, null, 100000), ScheduleStatus.normal);
      expect(status(null, 180, null, '2026-07-01', 0), ScheduleStatus.dueSoon);
      expect(status(null, 180, null, '2026-07-02', 0), ScheduleStatus.normal);
      expect(status(10000, null, 99999, null, 100000), ScheduleStatus.overdue);
      expect(status(null, 180, null, '2026-05-31', 0), ScheduleStatus.overdue);
      expect(
        status(null, null, 1, '2020-01-01', 999999),
        ScheduleStatus.normal,
      );
    });

    test('hybrid: whichever comes first', () {
      expect(
        status(10000, 180, 130000, '2026-06-11', 100000),
        ScheduleStatus.dueSoon,
      );
      expect(
        status(10000, 180, 100100, '2027-01-01', 100000),
        ScheduleStatus.dueSoon,
      );
      expect(
        status(10000, 180, 130000, '2027-01-01', 100000),
        ScheduleStatus.normal,
      );
      expect(
        status(10000, 180, 99000, '2027-01-01', 100000),
        ScheduleStatus.overdue,
      );
      expect(
        status(10000, 180, 130000, '2026-01-01', 100000),
        ScheduleStatus.overdue,
      );
      expect(
        daysUntilDue(
          distanceInterval: 10000,
          nextDueDistance: 105000,
          nextDueDate: '2026-06-06',
          lastDistance: 10000,
          lastServiceDate: '2026-02-20',
          odometer: 100000,
          today: today,
        ),
        5,
      );
    });

    test('daysUntilDue and estimateKmPerDay', () {
      int? days(
        num? d,
        num? nd,
        String? ndate,
        num? lastD,
        String? lastS,
        num odo,
      ) => daysUntilDue(
        distanceInterval: d,
        nextDueDistance: nd,
        nextDueDate: ndate,
        lastDistance: lastD,
        lastServiceDate: lastS,
        odometer: odo,
        today: today,
      );
      expect(days(10000, 99000, null, null, null, 100000), 0);
      expect(days(null, null, null, null, null, 0), isNull);
      expect(days(10000, 120000, '2026-06-11', null, null, 100000), 10);
      expect(estimateKmPerDay(null, null, today), isNull);
      expect(
        estimateKmPerDay(20000, '2026-02-20', today),
        closeTo(20000 / 101, 1e-6),
      );
    });

    test('averageInterval and templates', () {
      expect(averageInterval([10000, 20000, null]), 15000);
      expect(averageInterval([null, null]), isNull);
      expect(averageInterval([]), isNull);
      expect(averageInterval([0, -5]), isNull);
      expect(scheduleTemplates, hasLength(14));
      final custom = scheduleTemplate('custom')!;
      expect((custom.distanceKm, custom.days), (null, null));
      final oil = scheduleTemplate('oil_change')!;
      expect(scheduleTrigger(oil.distanceKm, oil.days), ScheduleTrigger.hybrid);
      final cabin = scheduleTemplate('cabin_filter')!;
      expect(
        scheduleTrigger(cabin.distanceKm, cabin.days),
        ScheduleTrigger.distance,
      );
    });
  });

  late AppDatabase db;
  late int car;
  late ScheduleRepository repo;

  setUp(() async {
    db = openMemoryDatabase();
    car = (await VehicleRepository(db).create(
      const NewVehicle(make: 'A', model: 'B', name: 'Car', odometer: 100000),
    ))!.id;
    repo = ScheduleRepository(db, now: fixedNow);
  });
  tearDown(() => db.close());

  MaintenanceScheduleInput input({
    int? vehicleId,
    String name = 'Oil Change',
    num? distanceInterval = 10000,
    num? timeIntervalDays,
    num? lastDistance,
    String? lastServiceDate = '2026-01-01',
  }) => MaintenanceScheduleInput(
    vehicleId: vehicleId ?? car,
    name: name,
    category: 'Engine',
    distanceInterval: distanceInterval,
    timeIntervalDays: timeIntervalDays,
    lastDistance: lastDistance,
    lastServiceDate: lastServiceDate,
  );

  group('repository', () {
    test('stores the computed next due and status', () async {
      final s = (await repo.create(input(), today: today))!;
      expect(s.nextDueDistance, 110000);
      expect(s.nextDueDate, isNull);
      expect(s.status, ScheduleStatus.normal);
    });

    test(
      'rejects no trigger, accepts date-only, zero is unconfigured',
      () async {
        expect(
          await repo.create(input(distanceInterval: null), today: today),
          isNull,
        );
        expect(await repo.list(), isEmpty);
        final dateOnly = (await repo.create(
          input(distanceInterval: null, timeIntervalDays: 180),
          today: today,
        ))!;
        expect(
          (dateOnly.nextDueDistance, dateOnly.nextDueDate),
          (null, '2026-06-30'),
        );
        final zero = (await repo.create(
          input(distanceInterval: 0, timeIntervalDays: 180),
          today: today,
        ))!;
        expect(zero.distanceInterval, isNull);
        expect(zero.status, isNot(ScheduleStatus.overdue));
      },
    );

    test('scopes by vehicle and cascades on delete', () async {
      final van = (await VehicleRepository(
        db,
      ).create(const NewVehicle(make: 'V', model: 'W', name: 'Van')))!.id;
      await repo.create(input(), today: today);
      await repo.create(
        input(vehicleId: van, name: 'Filters'),
        today: today,
      );
      expect(await repo.list(car), hasLength(1));
      expect(await repo.list(van), hasLength(1));
      expect(await repo.list(), hasLength(2));
      await db.customStatement('DELETE FROM vehicles WHERE id = ?', [car]);
      expect(await repo.list(), hasLength(1));
    });

    test('update and delete', () async {
      final s = (await repo.create(input(), today: today))!;
      final u = (await repo.update(
        s.id,
        input(name: 'Full Synthetic', distanceInterval: 15000),
        today: today,
      ))!;
      expect((u.name, u.nextDueDistance), ('Full Synthetic', 115000));
      expect(await repo.update(999, input(), today: today), isNull);
      expect(await repo.delete(s.id), isTrue);
      expect(await repo.delete(s.id), isFalse);
    });

    test('completion rebases both clocks', () async {
      final s = (await repo.create(
        input(timeIntervalDays: 180),
        today: today,
      ))!;
      final done = (await repo.complete(
        s.id,
        atDistance: 105000,
        atDate: today,
      ))!;
      expect(done.lastDistance, 105000);
      expect(done.lastServiceDate, today);
      expect(done.nextDueDistance, 115000);
      expect(done.nextDueDate, '2026-11-28');
      expect(done.status, ScheduleStatus.normal);
      final mark = await db
          .customSelect(
            "SELECT value FROM app_settings WHERE key = 'schedule_completed_${s.id}'",
          )
          .getSingle();
      expect(mark.read<String>('value'), today);
      expect(await repo.complete(9999, atDistance: 1, atDate: today), isNull);
    });

    test('derived status wins over the stored column', () async {
      final s = (await repo.create(
        input(distanceInterval: null, timeIntervalDays: 180),
        today: today,
      ))!;
      await db.customStatement(
        "UPDATE maintenance_schedules SET status = 'normal' WHERE id = ?",
        [s.id],
      );
      final e = (await repo.evaluate(today: '2027-01-01')).single;
      expect(e.schedule.status, ScheduleStatus.normal);
      expect(e.effectiveStatus, ScheduleStatus.overdue);
    });

    test('summary', () async {
      await repo.create(
        input(name: 'Overdue', distanceInterval: 40000, lastDistance: 50000),
        today: today,
      );
      await repo.create(
        input(name: 'Soon', distanceInterval: 300, lastDistance: 100000),
        today: today,
      );
      await repo.create(
        input(
          name: 'Later',
          distanceInterval: 100000,
          lastDistance: 100000,
          lastServiceDate: today,
        ),
        today: today,
      );
      expect(await repo.summarize(today: today), (
        totalCount: 3,
        dueSoonCount: 1,
        overdueCount: 1,
        completedThisMonthCount: 1,
      ));
      expect(await repo.summarize(vehicleId: 999, today: today), (
        totalCount: 0,
        dueSoonCount: 0,
        overdueCount: 0,
        completedThisMonthCount: 0,
      ));
    });
  });

  group('schedule reminders', () {
    Reminder reminder(
      int id,
      String? description, {
      num? dueOdometer = 100500,
      String title = 'Service 1',
    }) => Reminder(
      id: id,
      vehicleId: 1,
      title: title,
      description: description,
      attachments: null,
      kind: 'maintenance',
      category: null,
      dueDate: null,
      time: null,
      dueOdometer: dueOdometer,
      frequencyType: 'none',
      frequencyValue: null,
      periodUnit: null,
      periodValue: null,
      repeatCount: null,
      completedCount: 0,
      status: 'pending',
      notified: false,
      lastCompletedAt: null,
      createdAt: '',
    );

    EvaluatedSchedule evaluated(int id, ScheduleStatus status) =>
        EvaluatedSchedule.raw(
          MaintenanceSchedule(
            id: id,
            vehicleId: 1,
            name: 'Service $id',
            category: 'Engine',
            distanceInterval: 10000,
            timeIntervalDays: null,
            lastDistance: 100000,
            lastServiceDate: '2026-01-01',
            nextDueDistance: 100500,
            nextDueDate: null,
            status: ScheduleStatus.normal,
            notes: null,
            createdAt: '',
            updatedAt: '',
          ),
          nextDueDistance: 100500,
          nextDueDate: null,
          effectiveStatus: status,
          daysUntil: null,
        );

    test('reminder schedule ids', () {
      expect(reminder(1, '[schedule:7]').scheduleId, 7);
      expect(reminder(1, 'oil change').scheduleId, isNull);
      expect(reminder(1, null).scheduleId, isNull);
      expect(reminder(1, '[schedule:x]').scheduleId, isNull);
    });

    test('desired plan', () {
      var plan = desiredScheduleReminders([
        evaluated(1, ScheduleStatus.normal),
      ], []);
      expect(plan.create, isEmpty);
      expect(plan.update, isEmpty);
      expect(plan.deleteReminderIds, isEmpty);
      plan = desiredScheduleReminders([
        evaluated(1, ScheduleStatus.dueSoon),
      ], []);
      expect(plan.create.single.dueOdometer, 100500);
      expect(plan.create.single.frequencyType, FrequencyType.km);
      plan = desiredScheduleReminders(
        [evaluated(1, ScheduleStatus.dueSoon)],
        [reminder(55, '[schedule:1]', dueOdometer: 90000)],
      );
      expect(plan.create, isEmpty);
      expect(plan.update.single.reminderId, 55);
      expect(plan.update.single.patch.dueOdometer!.value, 100500);
      plan = desiredScheduleReminders(
        [evaluated(1, ScheduleStatus.dueSoon)],
        [reminder(55, '[schedule:1]')],
      );
      expect(plan.create, isEmpty);
      expect(plan.update, isEmpty);
      plan = desiredScheduleReminders(
        [evaluated(1, ScheduleStatus.normal)],
        [reminder(55, '[schedule:1]')],
      );
      expect(plan.deleteReminderIds, [55]);
      plan = desiredScheduleReminders(
        [evaluated(1, ScheduleStatus.normal)],
        [
          reminder(
            99,
            'Service booked at the garage',
            dueOdometer: 1,
            title: 'Garage',
          ),
        ],
      );
      expect(plan.deleteReminderIds, isEmpty);
      expect(plan.update, isEmpty);
    });

    Future<List<Reminder>> reminders() => ReminderRepository(db).list(car);

    test('sync generates once, is idempotent, and cleans up', () async {
      final s = (await repo.create(
        input(distanceInterval: 300, lastDistance: 100000),
        today: today,
      ))!;
      expect(
        (await syncScheduleReminders(
          db,
          vehicleId: car,
          now: fixedNow,
        )).created,
        1,
      );
      final r = (await reminders()).single;
      expect((r.title, r.dueOdometer), ('Oil Change', 100300));
      expect(r.scheduleId, greaterThan(0));
      expect(
        (await syncScheduleReminders(
          db,
          vehicleId: car,
          now: fixedNow,
        )).created,
        0,
      );
      expect(await reminders(), hasLength(1));
      await repo.complete(s.id, atDistance: 200000, atDate: today);
      expect(
        (await syncScheduleReminders(
          db,
          vehicleId: car,
          now: fixedNow,
        )).deleted,
        1,
      );
      expect(await reminders(), isEmpty);
    });

    test(
      'sync skips normal schedules and leaves hand-made reminders',
      () async {
        await repo.create(input(), today: today);
        expect(
          (await syncScheduleReminders(
            db,
            vehicleId: car,
            now: fixedNow,
          )).created,
          0,
        );
        await db.customStatement(
          "INSERT INTO reminders (vehicle_id, title, description, kind, status) VALUES (?, 'Garage visit', 'booked by hand', 'maintenance', 'pending')",
          [car],
        );
        await repo.create(
          input(distanceInterval: 300, lastDistance: 100000),
          today: today,
        );
        await syncScheduleReminders(db, vehicleId: car, now: fixedNow);
        final all = await reminders();
        expect(all, hasLength(2));
        expect(all.any((r) => r.title == 'Garage visit'), isTrue);
      },
    );
  });
}
