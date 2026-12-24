// Port of legacy-rn/test/unit/reports/schedules.test.ts.
import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/schedules/schedule_engine.dart';
import 'package:mymovo/data/schedules/schedules.dart';
import 'package:mymovo/domain/reports/schedules.dart';
import 'package:mymovo/domain/reports/types.dart';

import 'fixtures.dart';

final milesVehicle = vehicle(2, name: 'Imported', unit: OdometerUnit.mi);

/// A row with a stale stored 'normal', its status derived as the loader does.
EvaluatedSchedule schedule({
  required int id,
  int vehicleId = 1,
  num? distanceInterval = 10000,
  num? timeIntervalDays,
  num? lastDistance,
  String? lastServiceDate,
  num odometer = 100000,
  String today = '2026-06-01',
}) => EvaluatedSchedule(
  MaintenanceSchedule(
    id: id,
    vehicleId: vehicleId,
    name: 'Oil Change',
    category: 'Engine',
    distanceInterval: distanceInterval,
    timeIntervalDays: timeIntervalDays,
    lastDistance: lastDistance,
    lastServiceDate: lastServiceDate,
    nextDueDistance: null,
    nextDueDate: null,
    status: ScheduleStatus.normal,
    notes: null,
    createdAt: '2026-01-01 08:00:00',
    updatedAt: '2026-01-01 08:00:00',
  ),
  odometer,
  today,
);

void main() {
  group('no schedules', () {
    final result = buildScheduleReport(dataset());
    test('zero due, not null; null average', () {
      expect(w(result, 'upcomingServices').value, 0);
      expect(w(result, 'overdueServices').value, 0);
      expect(w(result, 'averageMaintenanceInterval').value, isNull);
    });
    test('documented widgets, order and kinds; no charts', () {
      expect(
        [for (final x in result.widgets) x.key],
        ['upcomingServices', 'overdueServices', 'averageMaintenanceInterval'],
      );
      expect(w(result, 'upcomingServices').kind, MetricKind.count);
      expect(w(result, 'overdueServices').kind, MetricKind.count);
      expect(w(result, 'averageMaintenanceInterval').kind, MetricKind.distance);
      expect(result.charts, isEmpty);
    });
  });

  group('counts by status', () {
    final rows = [
      schedule(
        id: 1,
        distanceInterval: 10000,
        lastDistance: 90000,
        lastServiceDate: '2026-03-01',
      ),
      schedule(
        id: 2,
        distanceInterval: null,
        timeIntervalDays: 180,
        lastServiceDate: '2025-11-01',
      ),
      schedule(id: 3, distanceInterval: 15000, lastDistance: 80000),
      schedule(id: 4, distanceInterval: 100000, lastDistance: 20000),
    ];
    final result = buildScheduleReport(dataset(schedules: rows));

    test('splits across due soon, overdue and normal', () {
      expect(w(result, 'upcomingServices').value, 3);
      expect(w(result, 'overdueServices').value, 2);
      expect(
        [
          for (final r in [
            schedule(id: 1, distanceInterval: 10000, lastDistance: 90000),
            rows[1],
            rows[2],
            rows[3],
          ])
            r.effectiveStatus,
        ],
        [
          ScheduleStatus.dueSoon,
          ScheduleStatus.overdue,
          ScheduleStatus.overdue,
          ScheduleStatus.normal,
        ],
      );
    });

    test('a stale stored status counts as overdue', () {
      final row = schedule(id: 3, distanceInterval: 15000, lastDistance: 80000);
      expect(row.schedule.status, ScheduleStatus.normal);
      expect(row.effectiveStatus, ScheduleStatus.overdue);
      final stale = buildScheduleReport(dataset(schedules: [row]));
      expect(w(stale, 'overdueServices').value, 1);
      expect(w(stale, 'upcomingServices').value, 1);
    });

    test('averages the distance intervals; no byUnit for one vehicle', () {
      expect(w(result, 'averageMaintenanceInterval').value, 41667);
      expect(w(result, 'averageMaintenanceInterval').byUnit, isNull);
    });
  });

  group('all vehicles across units', () {
    final result = buildScheduleReport(
      dataset(
        scope: const VehicleScope.all(),
        vehicles: [
          vehicle(1, name: 'Vito'),
          milesVehicle,
        ],
        schedules: [
          schedule(id: 1, vehicleId: 1, distanceInterval: 10000),
          schedule(id: 2, vehicleId: 1, distanceInterval: 20000),
          schedule(id: 3, vehicleId: 2, distanceInterval: 3000),
        ],
      ),
    );

    test('no blended average across km and miles', () {
      final x = w(result, 'averageMaintenanceInterval');
      expect(x.value, isNull);
      expect(x.byUnit, const [
        UnitBreakdown(unit: OdometerUnit.km, value: 15000, vehicleCount: 1),
        UnitBreakdown(unit: OdometerUnit.mi, value: 3000, vehicleCount: 1),
      ]);
    });

    test('counts statuses across the fleet', () {
      expect(w(result, 'upcomingServices').value, 0);
      expect(w(result, 'overdueServices').value, 0);
    });

    test('a unit group without distance plans is null', () {
      final r = buildScheduleReport(
        dataset(
          scope: const VehicleScope.all(),
          vehicles: [
            vehicle(1, name: 'Vito'),
            milesVehicle,
          ],
          schedules: [
            schedule(id: 1, vehicleId: 1, distanceInterval: 10000),
            schedule(
              id: 2,
              vehicleId: 2,
              distanceInterval: null,
              timeIntervalDays: 365,
              lastServiceDate: '2026-05-01',
            ),
          ],
        ),
      );
      expect(w(r, 'averageMaintenanceInterval').byUnit, const [
        UnitBreakdown(unit: OdometerUnit.km, value: 10000, vehicleCount: 1),
        UnitBreakdown(unit: OdometerUnit.mi, value: null, vehicleCount: 1),
      ]);
    });
  });

  group('boundary cases', () {
    test('ignores the selected date range', () {
      final overdue = schedule(
        id: 1,
        distanceInterval: 10000,
        lastDistance: 80000,
      );
      const old = (from: '2020-01-01', to: '2020-01-02');
      expect(
        w(buildScheduleReport(dataset(bounds: old)), 'overdueServices').value,
        0,
      );
      expect(
        w(
          buildScheduleReport(dataset(bounds: old, schedules: [overdue])),
          'overdueServices',
        ).value,
        1,
      );
    });

    test('an unconfigured plan does not nag', () {
      final r = buildScheduleReport(
        dataset(
          schedules: [
            schedule(id: 1, distanceInterval: null, timeIntervalDays: null),
          ],
        ),
      );
      expect(w(r, 'upcomingServices').value, 0);
      expect(w(r, 'overdueServices').value, 0);
      expect(w(r, 'averageMaintenanceInterval').value, isNull);
    });

    test('an interval of zero is no interval', () {
      final r = buildScheduleReport(
        dataset(
          schedules: [
            schedule(id: 1, distanceInterval: 10000),
            schedule(id: 2, distanceInterval: 0),
          ],
        ),
      );
      expect(w(r, 'averageMaintenanceInterval').value, 10000);
    });

    test('a schedule whose vehicle is missing is left out', () {
      final r = buildScheduleReport(
        dataset(
          scope: const VehicleScope.all(),
          vehicles: [
            vehicle(1, name: 'Vito'),
            milesVehicle,
          ],
          schedules: [
            schedule(id: 1, vehicleId: 1, distanceInterval: 10000),
            schedule(id: 2, vehicleId: 99, distanceInterval: 5000),
          ],
        ),
      );
      final x = w(r, 'averageMaintenanceInterval');
      expect(x.value, isNull);
      expect(x.byUnit, const [
        UnitBreakdown(unit: OdometerUnit.km, value: 10000, vehicleCount: 1),
        UnitBreakdown(unit: OdometerUnit.mi, value: null, vehicleCount: 1),
      ]);
    });
  });
}
