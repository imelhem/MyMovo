// Port of legacy-rn/src/db/maintenanceSchedules.ts.
import 'package:drift/drift.dart' show QueryRow, Variable;

import '../../core/dates.dart';
import '../db/database.dart' show AppDatabase;
import '../sql.dart';
import '../vehicles/vehicles.dart';
import 'schedule_engine.dart';

class MaintenanceSchedule {
  const MaintenanceSchedule({
    required this.id,
    required this.vehicleId,
    required this.name,
    required this.category,
    required this.distanceInterval,
    required this.timeIntervalDays,
    required this.lastDistance,
    required this.lastServiceDate,
    required this.nextDueDistance,
    required this.nextDueDate,
    required this.status,
    required this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  factory MaintenanceSchedule.fromRow(QueryRow r) {
    final d = r.data;
    final category = d['category'] as String?;
    return MaintenanceSchedule(
      id: d['id'] as int,
      vehicleId: d['vehicle_id'] as int,
      name: d['name'] as String,
      category: category == null || category.isEmpty ? 'Other' : category,
      distanceInterval: d['distance_interval'] as num?,
      timeIntervalDays: d['time_interval_days'] as num?,
      lastDistance: d['last_distance'] as num?,
      lastServiceDate: d['last_service_date'] as String?,
      nextDueDistance: d['next_due_distance'] as num?,
      nextDueDate: d['next_due_date'] as String?,
      status: ScheduleStatus.parse(d['status'] as String?),
      notes: d['notes'] as String?,
      createdAt: d['created_at'] as String,
      updatedAt: d['updated_at'] as String,
    );
  }

  final int id;
  final int vehicleId;
  final String name;
  final String category;
  final num? distanceInterval;
  final num? timeIntervalDays;
  final num? lastDistance;
  final String? lastServiceDate;
  final num? nextDueDistance;
  final String? nextDueDate;

  /// Last computed status; reads re-derive it (see [EvaluatedSchedule]).
  final ScheduleStatus status;
  final String? notes;
  final String createdAt;
  final String updatedAt;
}

class MaintenanceScheduleInput {
  const MaintenanceScheduleInput({
    required this.vehicleId,
    required this.name,
    this.category,
    this.distanceInterval,
    this.timeIntervalDays,
    this.lastDistance,
    this.lastServiceDate,
    this.notes,
  });

  final int vehicleId;
  final String name;
  final String? category;
  final num? distanceInterval;
  final num? timeIntervalDays;
  final num? lastDistance;
  final String? lastServiceDate;
  final String? notes;
}

/// Legacy `CreateScheduleResult`: null schedule means 'no_trigger'.
typedef ScheduleResult = MaintenanceSchedule?;

/// Positive rounded integer, or null (zero/negative = not configured).
int? cleanInterval(num? value) {
  if (value == null || !value.isFinite) return null;
  final r = jsRound(value);
  return r > 0 ? r : null;
}

String? _trimOrNull(String? s) {
  final t = s?.trim();
  return t == null || t.isEmpty ? null : t;
}

class ScheduleRepository {
  ScheduleRepository(this._db, {DateTime Function()? now})
    : _now = now ?? DateTime.now;
  final AppDatabase _db;
  final DateTime Function() _now;

  String get _today => todayIso(_now());

  Future<List<MaintenanceSchedule>> list([int? vehicleId]) async {
    final rows = await _db
        .customSelect(
          vehicleId == null
              ? 'SELECT * FROM maintenance_schedules ORDER BY name COLLATE NOCASE'
              : 'SELECT * FROM maintenance_schedules WHERE vehicle_id = ? ORDER BY name COLLATE NOCASE',
          variables: vehicleId == null
              ? const []
              : [Variable.withInt(vehicleId)],
        )
        .get();
    return rows.map(MaintenanceSchedule.fromRow).toList();
  }

  Future<MaintenanceSchedule?> byId(int id) async {
    final row = await _db
        .customSelect(
          'SELECT * FROM maintenance_schedules WHERE id = ?',
          variables: [Variable.withInt(id)],
        )
        .getSingleOrNull();
    return row == null ? null : MaintenanceSchedule.fromRow(row);
  }

  /// Legacy `evaluateSchedules`: the read path everything should use.
  Future<List<EvaluatedSchedule>> evaluate({
    int? vehicleId,
    String? today,
    List<Vehicle>? vehicles,
  }) async {
    final schedules = await list(vehicleId);
    final odometers = {
      for (final v in vehicles ?? await VehicleRepository(_db).all())
        v.id: v.odometer,
    };
    final day = today ?? _today;
    return [
      for (final s in schedules)
        EvaluatedSchedule(s, odometers[s.vehicleId] ?? 0, day),
    ];
  }

  Future<List<Object?>?> _prepare(
    MaintenanceScheduleInput input,
    String today,
  ) async {
    final distanceInterval = cleanInterval(input.distanceInterval);
    final timeIntervalDays = cleanInterval(input.timeIntervalDays);
    if (distanceInterval == null && timeIntervalDays == null) return null;
    final odometer =
        (await VehicleRepository(_db).byId(input.vehicleId))?.odometer ?? 0;
    final lastDistance = cleanInterval(input.lastDistance);
    final lastServiceDate = _trimOrNull(input.lastServiceDate);
    final next = computeNextDue(
      distanceInterval: distanceInterval,
      timeIntervalDays: timeIntervalDays,
      lastDistance: lastDistance,
      lastServiceDate: lastServiceDate,
      fallbackOdometer: odometer,
      fallbackToday: today,
    );
    final status = effectiveScheduleStatus(
      distanceInterval: distanceInterval,
      timeIntervalDays: timeIntervalDays,
      nextDueDistance: next.nextDueDistance,
      nextDueDate: next.nextDueDate,
      odometer: odometer,
      today: today,
    );
    return [
      input.vehicleId,
      input.name.trim(),
      _trimOrNull(input.category) ?? 'Other',
      distanceInterval,
      timeIntervalDays,
      lastDistance,
      lastServiceDate,
      next.nextDueDistance,
      next.nextDueDate,
      status.stored,
      _trimOrNull(input.notes),
    ];
  }

  /// Null when neither trigger is configured (legacy 'no_trigger').
  Future<ScheduleResult> create(
    MaintenanceScheduleInput input, {
    String? today,
  }) async {
    final values = await _prepare(input, today ?? _today);
    if (values == null) return null;
    final id = await _db.customInsert(
      '''INSERT INTO maintenance_schedules
           (vehicle_id, name, category, distance_interval, time_interval_days,
            last_distance, last_service_date, next_due_distance, next_due_date, status, notes)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)''',
      variables: sqlArgs(values),
    );
    return byId(id);
  }

  /// Null for no trigger or a missing row (legacy reports both as
  /// 'no_trigger').
  Future<ScheduleResult> update(
    int id,
    MaintenanceScheduleInput input, {
    String? today,
  }) async {
    final values = await _prepare(input, today ?? _today);
    if (values == null) return null;
    final changed = await _db.customUpdate('''UPDATE maintenance_schedules SET
           vehicle_id = ?, name = ?, category = ?, distance_interval = ?,
           time_interval_days = ?, last_distance = ?, last_service_date = ?,
           next_due_distance = ?, next_due_date = ?, status = ?, notes = ?,
           updated_at = datetime('now')
         WHERE id = ?''', variables: sqlArgs([...values, id]));
    return changed == 0 ? null : byId(id);
  }

  Future<bool> delete(int id) async =>
      await _db.customUpdate(
        'DELETE FROM maintenance_schedules WHERE id = ?',
        variables: [Variable.withInt(id)],
      ) >
      0;

  /// Legacy `completeMaintenanceSchedule`: resets both clocks from one moment
  /// and records `schedule_completed_<id>` in app_settings.
  Future<MaintenanceSchedule?> complete(
    int id, {
    num? atDistance,
    String? atDate,
  }) async {
    final existing = await byId(id);
    if (existing == null) return null;
    final today = atDate ?? _today;
    final lastDistance = cleanInterval(atDistance) ?? existing.lastDistance;
    final next = computeNextDue(
      distanceInterval: existing.distanceInterval,
      timeIntervalDays: existing.timeIntervalDays,
      lastDistance: lastDistance,
      lastServiceDate: today,
      fallbackOdometer: existing.lastDistance ?? 0,
      fallbackToday: today,
    );
    await _db.customStatement(
      '''UPDATE maintenance_schedules SET
           last_distance = ?, last_service_date = ?, next_due_distance = ?,
           next_due_date = ?, status = 'normal', updated_at = datetime('now')
         WHERE id = ?''',
      [lastDistance, today, next.nextDueDistance, next.nextDueDate, id],
    );
    await _db.customStatement(
      '''INSERT INTO app_settings (key,value) VALUES (?,?)
         ON CONFLICT(key) DO UPDATE SET value=excluded.value''',
      ['schedule_completed_$id', today],
    );
    return byId(id);
  }

  Future<
    ({
      int totalCount,
      int dueSoonCount,
      int overdueCount,
      int completedThisMonthCount,
    })
  >
  summarize({int? vehicleId, String? today}) async {
    final day = today ?? _today;
    final evaluated = await evaluate(vehicleId: vehicleId, today: day);
    final month = day.substring(0, 7);
    return (
      totalCount: evaluated.length,
      dueSoonCount: evaluated
          .where((s) => s.effectiveStatus == ScheduleStatus.dueSoon)
          .length,
      overdueCount: evaluated
          .where((s) => s.effectiveStatus == ScheduleStatus.overdue)
          .length,
      completedThisMonthCount: evaluated
          .where((s) => s.lastServiceDate?.startsWith(month) ?? false)
          .length,
    );
  }
}
