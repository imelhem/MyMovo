// Ports of legacy-rn/test/integration/db/{safety-checks,attention}.test.ts
// and test/unit/utils/{dashboard-efficiency,activity-spend}.test.ts.
import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/activity/activity.dart';
import 'package:mymovo/data/activity/dashboard.dart';
import 'package:mymovo/data/attention/attention.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/db/open_database.dart';
import 'package:mymovo/data/logs/expenses.dart';
import 'package:mymovo/data/logs/fuel_logs.dart';
import 'package:mymovo/data/logs/maintenance.dart';
import 'package:mymovo/data/reminders/reminder_logging.dart';
import 'package:mymovo/data/reminders/reminders.dart';
import 'package:mymovo/data/safety/safety_checks.dart';
import 'package:mymovo/data/schedules/schedule_reminders.dart';
import 'package:mymovo/data/schedules/schedules.dart';
import 'package:mymovo/data/vehicles/vehicles.dart';

void main() {
  late AppDatabase db;
  late int vehicleId;
  setUp(() async {
    db = openMemoryDatabase();
    vehicleId = (await VehicleRepository(db).create(
      const NewVehicle(
        make: 'A',
        model: 'B',
        name: 'Safety test',
        odometer: 10000,
      ),
    ))!.id;
  });
  tearDown(() => db.close());

  group('safety checks', () {
    const date = '2026-10-26';
    late SafetyCheckRepository safety;
    setUp(
      () => safety = SafetyCheckRepository(
        db,
        now: () => DateTime(2026, 10, 26, 9),
      ),
    );

    Future<void> addLogs(int count, [int? vehicle]) async {
      for (var i = 0; i < count; i++) {
        await ExpenseRepository(db).create(
          ExpenseInput(
            vehicleId: vehicle ?? vehicleId,
            date: date,
            category: 'Parking',
            amount: 5,
            description: null,
          ),
        );
      }
    }

    Future<List<Reminder>> active() => ReminderRepository(db).active(vehicleId);

    test('enrolls three checks once, with legacy defaults', () async {
      final [plans, _] = await Future.wait([
        safety.sync(vehicleId, today: date),
        safety.sync(vehicleId, today: date),
      ]);
      expect(
        [for (final p in plans) (p.kind, p.logInterval, p.dayInterval)],
        [('tires', 3, 30), ('washer', 3, 30), ('brakes', 10, 180)],
      );
      expect(plans.every((p) => !p.due && p.logsSinceCheck == 0), isTrue);
      expect(await active(), isEmpty);
      await safety.sync(vehicleId, today: date);
      expect(await active(), isEmpty);
    });

    test('counts only logs after enrolment, for this vehicle', () async {
      await addLogs(5);
      await safety.sync(vehicleId, today: date);
      final other = (await VehicleRepository(
        db,
      ).create(const NewVehicle(make: 'O', model: 'T', name: 'Other')))!.id;
      await addLogs(3, other);
      expect(
        (await safety.sync(vehicleId, today: date)).first.logsSinceCheck,
        0,
      );
      await addLogs(3);
      final plans = await safety.sync(vehicleId, today: date);
      expect(plans.map((p) => p.due), [true, true, false]);
      expect(
        (await ReminderRepository(db).byId(plans.first.reminderId!))!.dueDate,
        date,
      );
    });

    test('monthly time limit applies without logs', () async {
      await safety.sync(vehicleId, today: date);
      final plans = await safety.sync(vehicleId, today: '2026-11-25');
      expect(plans.map((p) => p.due), [true, true, false]);
    });

    test('a deleted reminder pauses the check; configure resumes it', () async {
      final tire = (await safety.sync(vehicleId, today: date)).first;
      await ReminderRepository(db).delete(tire.reminderId!);
      expect(
        (await safety.sync(vehicleId, today: date)).first.enabled,
        isFalse,
      );
      expect(await active(), isEmpty);
      await safety.configure(tire.id, 5, 20);
      final resumed = (await safety.sync(vehicleId, today: date)).first;
      expect(resumed.enabled, isTrue);
      expect(resumed.logInterval, 5);
      expect(await active(), isEmpty);
    });

    test('rejects invalid intervals', () async {
      final tire = (await safety.sync(vehicleId, today: date)).first;
      expect(() => safety.configure(tire.id, 0, 30), throwsArgumentError);
      expect(() => safety.configure(tire.id, 3, 366), throwsArgumentError);
      expect((await safety.sync(vehicleId, today: date)).first.logInterval, 3);
    });

    Future<MaintenanceRecord> tireCheck() => MaintenanceRepository(db).create(
      MaintenanceInput(
        vehicleId: vehicleId,
        date: date,
        serviceType: 'Tires',
        cost: 0,
        description: null,
      ),
    );

    test('resets both counters only after a check log saves and permits a zero-cost inspection', () async {
      final tire = (await safety.sync(vehicleId, today: date)).first;
      await addLogs(3);
      await safety.sync(vehicleId, today: date);
      await createLogAndCompleteReminder(
        db,
        ReminderLogLink(
          reminderId: tire.reminderId,
          vehicleId: vehicleId,
          odometer: 0,
          date: date,
        ),
        tireCheck,
      );
      final next = (await safety.sync(vehicleId, today: date)).first;
      expect(next.logsSinceCheck, 0);
      expect(next.due, isFalse);
      expect(next.reminderId, tire.reminderId);
      expect(
        (await ReminderRepository(db).byId(tire.reminderId!))!.completedCount,
        1,
      );
      expect(await MaintenanceRepository(db).list(vehicleId), hasLength(1));
      await addLogs(3);
      expect((await safety.sync(vehicleId, today: date)).first.due, isTrue);
    });

    test(
      'rolls back log, reminder and counter changes on a reset failure',
      () async {
        final tire = (await safety.sync(vehicleId, today: date)).first;
        await addLogs(3);
        await safety.sync(vehicleId, today: date);
        await db.customStatement(
          "CREATE TRIGGER reject_reset BEFORE UPDATE OF last_checked_at ON safety_check_plans BEGIN SELECT RAISE(ABORT, 'reset failed'); END;",
        );
        await expectLater(
          createLogAndCompleteReminder(
            db,
            ReminderLogLink(
              reminderId: tire.reminderId,
              vehicleId: vehicleId,
              odometer: 0,
              date: date,
            ),
            tireCheck,
          ),
          throwsA(predicate((e) => '$e'.contains('reset failed'))),
        );
        expect(await MaintenanceRepository(db).list(vehicleId), isEmpty);
        expect(
          (await ReminderRepository(db).byId(tire.reminderId!))!.completedCount,
          0,
        );
        expect(
          (await safety.sync(vehicleId, today: date)).first.logsSinceCheck,
          3,
        );
      },
    );

    test('deleting older logs cannot consume the next interval', () async {
      await addLogs(2);
      final old = await ExpenseRepository(db).list(vehicleId);
      await safety.sync(vehicleId, today: date);
      await db.customStatement('DELETE FROM expenses WHERE id = ?', [
        old.first.id,
      ]);
      await addLogs(3);
      expect(
        (await safety.sync(vehicleId, today: date)).first.logsSinceCheck,
        3,
      );
    });

    test('AdBlue only for diesel vehicles with AdBlue', () async {
      final truck = (await VehicleRepository(db).create(
        const NewVehicle(
          make: 'T',
          model: 'R',
          fuelType: 'Diesel',
          hasAdblue: true,
        ),
      ))!.id;
      final plans = await safety.sync(truck, today: date);
      expect(plans.map((p) => p.kind), ['adblue', 'tires', 'washer', 'brakes']);
      await VehicleRepository(db)
          .update(truck, const VehiclePatch(hasAdblue: false));
      expect((await safety.sync(truck, today: date)).map((p) => p.kind), [
        'tires',
        'washer',
        'brakes',
      ]);
    });

    test('snoozed prompts wait a day', () async {
      await safety.sync(vehicleId, today: date);
      final later = SafetyCheckRepository(
        db,
        now: () => DateTime(2026, 11, 25, 9),
      );
      final now = DateTime(2026, 11, 25, 9).millisecondsSinceEpoch;
      final due = (await later.duePrompt(vehicleId, nowMs: now))!;
      expect(due.kind, 'tires');
      await later.snoozePrompt(due.id, nowMs: now);
      expect((await later.duePrompt(vehicleId, nowMs: now))!.kind, 'washer');
      expect(
        (await later.duePrompt(vehicleId, nowMs: now + 86400001))!.kind,
        'tires',
      );
    });

    test('safety due date is local noon plus days', () {
      expect(safetyDueDate('2026-10-26', 30), '2026-11-25');
      expect(safetyDueDate('2026-03-28', 2), '2026-03-30');
    });
  });

  test(
    'attention combines sources, drops duplicates and sorts urgency',
    () async {
      const today = '2026-10-27';
      DateTime now() => DateTime(2026, 10, 27, 9);
      final schedules = ScheduleRepository(db, now: now);
      final due = (await schedules.create(
        MaintenanceScheduleInput(
          vehicleId: vehicleId,
          name: 'Due oil',
          category: 'Oil',
          timeIntervalDays: 30,
          lastServiceDate: '2026-09-01',
        ),
        today: today,
      ))!;
      await schedules.create(
        MaintenanceScheduleInput(
          vehicleId: vehicleId,
          name: 'Upcoming filter',
          category: 'Filter',
          timeIntervalDays: 180,
          lastServiceDate: today,
        ),
        today: today,
      );
      await ReminderRepository(db).create(
        ReminderInput(
          vehicleId: vehicleId,
          title: 'Parking',
          dueDate: '2026-10-28',
        ),
      );
      await syncScheduleReminders(db, vehicleId: vehicleId, now: now);
      final items = await loadAttention(db, vehicleId, today: today, now: now);
      expect(items.where((i) => i.schedule?.id == due.id), hasLength(1));
      expect(items.where((i) => i.kind == AttentionKind.service), hasLength(2));
      expect(items.where((i) => i.kind == AttentionKind.safety), isEmpty);
      expect(
        items.where((i) => i.kind == AttentionKind.reminder),
        hasLength(1),
      );
      expect(items.first.title, 'Due oil');
      expect(items.last.title, 'Upcoming filter');
      expect(attentionCounts(items), (soon: 1, overdue: 1, upcoming: 1));
    },
  );

  group('attention log route', () {
    const today = '2026-10-27';
    DateTime now() => DateTime(2026, 10, 27, 9);
    int routeReminderId(String location) =>
        int.parse(Uri.parse(location).queryParameters['reminderId']!);

    test('preparing a service log leaves the schedule unchanged until the log is saved', () async {
      final schedules = ScheduleRepository(db, now: now);
      final schedule = (await schedules.create(
        MaintenanceScheduleInput(
          vehicleId: vehicleId,
          name: 'Oil',
          category: 'Oil',
          timeIntervalDays: 180,
          lastServiceDate: today,
        ),
        today: today,
      ))!;
      final item = (await loadAttention(
        db,
        vehicleId,
        today: today,
        now: now,
      )).firstWhere((i) => i.schedule?.id == schedule.id);
      final route = await attentionLogRoute(db, item, now: now);
      expect(route, startsWith('/maintenance-form?'));
      final reminderId = routeReminderId(route);
      expect((await schedules.byId(schedule.id))!.lastServiceDate, today);
      expect(
        (await ReminderRepository(db).byId(reminderId))!.status,
        'pending',
      );
      final second = await attentionLogRoute(db, item, now: now);
      expect(routeReminderId(second), reminderId);
      await createLogAndCompleteReminder(
        db,
        ReminderLogLink(
          reminderId: reminderId,
          vehicleId: vehicleId,
          date: '2026-10-28',
          odometer: 10001,
        ),
        () => MaintenanceRepository(db).create(
          MaintenanceInput(
            vehicleId: vehicleId,
            date: '2026-10-28',
            serviceType: 'Oil',
            cost: 10,
            odometer: 10001,
            description: null,
          ),
        ),
        now: now,
      );
      expect(
        (await schedules.byId(schedule.id))!.lastServiceDate,
        '2026-10-28',
      );
      expect((await ReminderRepository(db).byId(reminderId))!.status, 'done');
    });

    test(
      'failed service writes leave both the reminder and schedule open',
      () async {
        final schedules = ScheduleRepository(db, now: now);
        final schedule = (await schedules.create(
          MaintenanceScheduleInput(
            vehicleId: vehicleId,
            name: 'Oil',
            category: 'Oil',
            timeIntervalDays: 30,
            lastServiceDate: '2026-09-01',
          ),
          today: today,
        ))!;
        final item = (await loadAttention(
          db,
          vehicleId,
          today: today,
          now: now,
        )).firstWhere((i) => i.schedule?.id == schedule.id);
        final reminderId = routeReminderId(
          await attentionLogRoute(db, item, now: now),
        );
        await expectLater(
          createLogAndCompleteReminder(
            db,
            ReminderLogLink(
              reminderId: reminderId,
              vehicleId: vehicleId,
              date: today,
              odometer: 10000,
            ),
            () async => throw StateError('save failed'),
          ),
          throwsA(isA<StateError>()),
        );
        expect(
          (await schedules.byId(schedule.id))!.lastServiceDate,
          '2026-09-01',
        );
        expect(
          (await ReminderRepository(db).byId(reminderId))!.status,
          'pending',
        );
      },
    );
  });

  group('dashboard efficiency', () {
    FuelLog log(
      int id,
      num? odometer, [
      num liters = 40,
      ({int? vehicleId, num? kwh, bool fullTank})? x,
    ]) => FuelLog(
      id: id,
      vehicleId: x?.vehicleId ?? 1,
      date: '2026-10-01',
      time: '${id.toString().padLeft(2, '0')}:00',
      odometer: odometer,
      liters: liters,
      fuelType: 'Diesel',
      chargingKwh: x?.kwh,
      fullTank: x?.fullTank ?? false,
      cost: 0,
      pricePerLiter: null,
      station: null,
      notes: null,
      attachments: null,
      createdAt: '',
      chargingSpeedKw: null,
      chargingDurationMin: null,
      chargingType: null,
      chargingStation: null,
      chargingNetwork: null,
      chargingCostPerKwh: null,
      chargingLocation: null,
      batteryCapacityKwh: null,
    );
    ({int? vehicleId, num? kwh, bool fullTank}) kwh(num v) =>
        (vehicleId: null, kwh: v, fullTank: false);
    ({int? vehicleId, num? kwh, bool fullTank}) full(bool f) =>
        (vehicleId: null, kwh: null, fullTank: f);

    test('requires a positive measured interval', () {
      expect(dashboardEfficiency([log(1, 100)]).latest, isNull);
      expect(dashboardEfficiency([log(1, null), log(2, null)]).latest, isNull);
      expect(
        dashboardEfficiency([log(1, 100), log(2, 100), log(3, 90)]).latest,
        isNull,
      );
    });

    test(
      'orders by time, accumulates intermediate fuel, weights the average',
      () {
        final r = dashboardEfficiency([
          log(4, 2000, 50),
          log(2, null, 10),
          log(1, 1000),
          log(3, 1500, 30),
        ]);
        expect(r.samples.map((s) => s.value), [8, 10]);
        expect(r.average, 9);
        expect(
          dashboardEfficiency([log(1, 0), log(2, 100, 10), log(3, 1000, 45)])
              .average,
          5.5,
        );
      },
    );

    test('kWh streams stay separate from liquid', () {
      final r = dashboardEfficiency([
        log(1, 1000, 0, kwh(30)),
        log(2, 1100, 20),
        log(3, 1200, 0, kwh(40)),
      ]);
      expect(r.latest!.electric, isTrue);
      expect(r.latest!.value, 5);
      expect(r.average, 5);
    });

    test(
      'never pairs vehicles; miles convert for liquid only; hours give none',
      () {
        expect(
          dashboardEfficiency([
            log(1, 100),
            log(2, 500, 40, (vehicleId: 2, kwh: null, fullTank: false)),
          ]).latest,
          isNull,
        );
        expect(
          dashboardEfficiency([
            log(1, 0),
            log(2, 100, 10),
          ], unit: 'mi').latest!.value,
          closeTo(10 / 1.609344, 1e-12),
        );
        expect(
          dashboardEfficiency([
            log(1, 0, 0, kwh(10)),
            log(2, 100, 0, kwh(20)),
          ], unit: 'mi').latest!.value,
          5,
        );
        expect(
          dashboardEfficiency([log(1, 0), log(2, 100)], unit: 'hours').latest,
          isNull,
        );
      },
    );

    test('missing energy breaks coverage', () {
      expect(
        dashboardEfficiency([log(1, 100), log(2, 200, 0), log(3, 300)]).latest,
        isNull,
      );
    });

    test('hybrid full-tank boundaries', () {
      final logs = [
        log(1, 1000, 50, full(true)),
        log(2, 1200, 10, full(false)),
        log(3, 1400, 10, full(false)),
        log(4, 1700, 15, full(true)),
      ];
      final r = dashboardEfficiency(logs, fullTankFuel: true);
      expect(r.samples, hasLength(1));
      expect(r.latest!.value, 5);
      expect(r.latest!.quantity, 35);
      expect(
        dashboardEfficiency(logs.sublist(0, 3), fullTankFuel: true).latest,
        isNull,
      );
      final r2 = dashboardEfficiency([
        log(1, 500, 20),
        log(2, 1000, 40, full(true)),
        log(3, null, 10),
        log(4, 1500, 30, full(true)),
      ], fullTankFuel: true);
      expect(r2.samples, hasLength(1));
      expect(r2.latest!.value, 8);
      final r3 = dashboardEfficiency([
        log(1, 1000, 0, kwh(20)),
        log(2, 1200, 0, kwh(40)),
      ], fullTankFuel: true);
      expect(100 / r3.latest!.value, 20);
    });
  });

  test('activity spend counts fuel, expenses and services only', () async {
    await FuelLogRepository(db).create(
      FuelLogInput(
        vehicleId: vehicleId,
        date: '2026-10-01',
        odometer: null,
        liters: 1,
        cost: 10,
        pricePerLiter: null,
        fullTank: true,
        station: null,
      ),
    );
    await ExpenseRepository(db).create(
      ExpenseInput(
        vehicleId: vehicleId,
        date: '2026-10-01',
        category: 'Parking',
        amount: 20,
        description: null,
      ),
    );
    await MaintenanceRepository(db).create(
      MaintenanceInput(
        vehicleId: vehicleId,
        date: '2026-10-01',
        serviceType: 'Oil',
        cost: 30,
        totalCost: 30,
        description: null,
      ),
    );
    await ReminderRepository(db)
        .create(ReminderInput(vehicleId: vehicleId, title: 'x'));
    final items = await ActivityRepository(db).load(vehicleId);
    expect(items, hasLength(4));
    expect(activitySpend(items), 60);
  });

  test('range bounds', () {
    final wed = DateTime(2026, 12, 23);
    expect(rangeBounds(RangeKey.all, '', '', wed), isNull);
    expect(rangeBounds(RangeKey.week, '', '', wed), (
      from: '2026-12-21',
      to: '2026-12-23',
    ));
    expect(rangeBounds(RangeKey.week, '', '', DateTime(2026, 12, 27)), (
      from: '2026-12-21',
      to: '2026-12-27',
    ));
    expect(rangeBounds(RangeKey.prevMonth, '', '', DateTime(2026, 3, 31)), (
      from: '2026-02-01',
      to: '2026-02-28',
    ));
    expect(rangeBounds(RangeKey.prevMonth, '', '', DateTime(2026, 1, 5)), (
      from: '2025-12-01',
      to: '2025-12-31',
    ));
    expect(rangeBounds(RangeKey.last3, '', '', wed), (
      from: '2026-09-24',
      to: '2026-12-23',
    ));
    expect(
      rangeBounds(RangeKey.custom, '2026-01-01', '2025-01-01', wed),
      isNull,
    );
    expect(rangeBounds(RangeKey.custom, '2026-01-01', '2026-02-01', wed), (
      from: '2026-01-01',
      to: '2026-02-01',
    ));
    expect(oneYearAgoIso(DateTime(2028, 2, 29)), '2027-03-01');
  });
}
