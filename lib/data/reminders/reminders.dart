// Port of legacy-rn/src/db/reminders.ts.
//
// Text-valued fields (kind, frequencyType, periodUnit, status) stay Strings:
// legacy cast them without validating, so an unexpected stored value passes
// through unchanged rather than being coerced.
import 'package:drift/drift.dart' show QueryRow, Variable;

import '../db/database.dart' show AppDatabase;
import '../logs/expenses.dart';
import '../logs/maintenance.dart';
import '../patch.dart';
import '../sql.dart';

abstract final class ReminderKind {
  static const maintenance = 'maintenance';
  static const expense = 'expense';
}

abstract final class ReminderStatus {
  static const pending = 'pending';
  static const done = 'done';
  static const overdue = 'overdue';
}

/// Legacy frequency types: 'none' | 'days' | 'km' | 'hours'.
abstract final class FrequencyType {
  static const none = 'none';
  static const days = 'days';
  static const km = 'km';
  static const hours = 'hours';
}

/// Clock seam for tests; legacy used `new Date()`.
typedef Now = DateTime Function();

class Reminder {
  const Reminder({
    required this.id,
    required this.vehicleId,
    required this.title,
    required this.description,
    required this.attachments,
    required this.kind,
    required this.category,
    required this.dueDate,
    required this.time,
    required this.dueOdometer,
    required this.frequencyType,
    required this.frequencyValue,
    required this.periodUnit,
    required this.periodValue,
    required this.repeatCount,
    required this.completedCount,
    required this.status,
    required this.notified,
    required this.lastCompletedAt,
    required this.createdAt,
  });

  /// Legacy `mapReminder` (`x || null` turns '' into null).
  factory Reminder.fromRow(QueryRow r) {
    final d = r.data;
    String? orNull(Object? v) => v is String && v.isNotEmpty ? v : null;
    return Reminder(
      id: d['id'] as int,
      vehicleId: d['vehicle_id'] as int,
      title: d['title'] as String,
      description: d['description'] as String?,
      attachments: d['attachments'] as String?,
      kind: orNull(d['kind']),
      category: d['category'] as String?,
      dueDate: d['due_date'] as String?,
      time: d['time'] as String?,
      dueOdometer: d['due_odometer'] as num?,
      frequencyType: orNull(d['frequency_type']),
      frequencyValue: d['frequency_value'] as num?,
      periodUnit: orNull(d['period_unit']),
      periodValue: d['period_value'] as num?,
      repeatCount: d['repeat_count'] as int?,
      completedCount: d['completed_count'] as int? ?? 0,
      status: orNull(d['status']) ?? ReminderStatus.pending,
      notified: d['notified'] == 1,
      lastCompletedAt: d['last_completed_at'] as String?,
      createdAt: d['created_at'] as String,
    );
  }

  final int id;
  final int vehicleId;
  final String title;
  final String? description;
  final String? attachments;
  final String? kind;
  final String? category;
  final String? dueDate;
  final String? time;
  final num? dueOdometer;
  final String? frequencyType;
  final num? frequencyValue;
  final String? periodUnit;
  final num? periodValue;
  final int? repeatCount;
  final int completedCount;
  final String status;
  final bool notified;
  final String? lastCompletedAt;
  final String createdAt;

  /// Legacy `reminderScheduleId` (maintenanceScheduleNotifications.ts): the
  /// maintenance schedule a generated reminder belongs to, encoded as
  /// `[schedule:<id>]` in its description; null for ordinary reminders.
  int? get scheduleId {
    const prefix = '[schedule:';
    final text = description ?? '';
    final start = text.indexOf(prefix);
    if (start < 0) return null;
    final end = text.indexOf(']', start);
    if (end < 0) return null;
    // JS Number(): blank is 0; only integers count.
    final raw = text.substring(start + prefix.length, end).trim();
    final id = raw.isEmpty ? 0 : num.tryParse(raw);
    return id != null && id == id.truncate() && id.isFinite ? id.toInt() : null;
  }
}

class ReminderInput {
  const ReminderInput({
    required this.vehicleId,
    required this.title,
    this.description,
    this.attachments,
    this.kind,
    this.category,
    this.dueDate,
    this.time,
    this.dueOdometer,
    this.frequencyType,
    this.frequencyValue,
    this.periodUnit,
    this.periodValue,
    this.repeatCount,
    this.status,
  });

  final int vehicleId;
  final String title;
  final String? description;
  final String? attachments;
  final String? kind;
  final String? category;
  final String? dueDate;
  final String? time;
  final num? dueOdometer;
  final String? frequencyType;
  final num? frequencyValue;
  final String? periodUnit;
  final num? periodValue;
  final int? repeatCount;
  final String? status;
}

/// Legacy `Partial<ReminderInput>` for [ReminderRepository.update]: null
/// keeps the field, `Patch(x)` sets it (including `Patch(null)`).
class ReminderPatch {
  const ReminderPatch({
    this.vehicleId,
    this.title,
    this.description,
    this.attachments,
    this.kind,
    this.category,
    this.dueDate,
    this.time,
    this.dueOdometer,
    this.frequencyType,
    this.frequencyValue,
    this.periodUnit,
    this.periodValue,
    this.repeatCount,
    this.status,
  });

  final int? vehicleId;
  final String? title;
  final Patch<String?>? description;
  final Patch<String?>? attachments;
  final Patch<String?>? kind;
  final Patch<String?>? category;
  final Patch<String?>? dueDate;
  final Patch<String?>? time;
  final Patch<num?>? dueOdometer;
  final Patch<String?>? frequencyType;
  final Patch<num?>? frequencyValue;
  final Patch<String?>? periodUnit;
  final Patch<num?>? periodValue;
  final Patch<int?>? repeatCount;
  final String? status;
}

/// What a completion records (legacy `completeReminder` options).
class ReminderCompletion {
  const ReminderCompletion({
    this.odometer,
    this.serviceType,
    this.description,
    this.partsCost,
    this.laborCost,
  });

  final num? odometer;

  /// When set, an expense or maintenance record is created for the work.
  final String? serviceType;
  final String? description;
  final num? partsCost;
  final num? laborCost;
}

class ReminderRepository {
  ReminderRepository(this._db, {Now? now}) : _now = now ?? DateTime.now;
  final AppDatabase _db;
  final Now _now;

  /// Excludes the reminders that back safety checks (legacy).
  static const _notSafetyCheck =
      'id NOT IN (SELECT reminder_id FROM safety_check_plans WHERE reminder_id IS NOT NULL)';

  Future<List<Reminder>> list(int? vehicleId) async {
    final rows = await _db.customSelect('''SELECT * FROM reminders
             WHERE (? IS NULL OR vehicle_id = ?)
               AND $_notSafetyCheck
             ORDER BY
               CASE status WHEN 'pending' THEN 0 WHEN 'overdue' THEN 1 ELSE 2 END,
               COALESCE(due_date, '9999-12-31'),
               COALESCE(due_odometer, 2147483647) ASC,
               id DESC''', variables: sqlArgs([vehicleId, vehicleId])).get();
    return rows.map(Reminder.fromRow).toList();
  }

  Future<Reminder?> byId(int id) async {
    final row = await _db
        .customSelect(
          'SELECT * FROM reminders WHERE id = ?',
          variables: [Variable.withInt(id)],
        )
        .getSingleOrNull();
    return row == null ? null : Reminder.fromRow(row);
  }

  Future<List<Reminder>> active(int vehicleId) async {
    final rows = await _db
        .customSelect(
          '''SELECT * FROM reminders
             WHERE vehicle_id = ? AND status IN ('pending', 'overdue')
               AND $_notSafetyCheck
             ORDER BY
               CASE status WHEN 'pending' THEN 0 ELSE 1 END,
               COALESCE(due_date, '9999-12-31'),
               COALESCE(due_odometer, 2147483647) ASC,
               id DESC''',
          variables: [Variable.withInt(vehicleId)],
        )
        .get();
    return rows.map(Reminder.fromRow).toList();
  }

  Future<Reminder?> create(ReminderInput input) async {
    final id = await _db.customInsert(
      '''INSERT INTO reminders
           (vehicle_id, title, description, kind, category, due_date, time, due_odometer, frequency_type, frequency_value, period_unit, period_value, repeat_count, completed_count, status, notified, attachments)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 0, ?, 0, ?)''',
      variables: sqlArgs([
        input.vehicleId,
        input.title.trim(),
        _trimOrNull(input.description),
        input.kind,
        _trimOrNull(input.category),
        _trimOrNull(input.dueDate),
        input.time,
        input.dueOdometer,
        _orNull(input.frequencyType),
        input.frequencyValue,
        input.periodUnit,
        input.periodValue,
        input.repeatCount,
        _orNull(input.status) ?? ReminderStatus.pending,
        input.attachments,
      ]),
    );
    return byId(id);
  }

  Future<Reminder?> update(int id, ReminderPatch input) async {
    final c = await byId(id);
    if (c == null) return null;
    T pick<T>(Patch<T>? p, T current) => p == null ? current : p.value;
    String? trimmed(Patch<String?>? p, String? current) =>
        p == null ? current : _trimOrNull(p.value);
    await _db.customUpdate(
      '''UPDATE reminders SET
           vehicle_id = ?, title = ?, description = ?, kind = ?, category = ?, due_date = ?, time = ?, due_odometer = ?,
           frequency_type = ?, frequency_value = ?, period_unit = ?, period_value = ?,
           repeat_count = ?, status = ?, notified = ?, attachments = ?
         WHERE id = ?''',
      variables: sqlArgs([
        input.vehicleId ?? c.vehicleId,
        input.title?.trim() ?? c.title,
        trimmed(input.description, c.description),
        pick(input.kind, c.kind),
        trimmed(input.category, c.category),
        trimmed(input.dueDate, c.dueDate),
        pick(input.time, c.time),
        pick(input.dueOdometer, c.dueOdometer),
        input.frequencyType == null
            ? c.frequencyType
            : _orNull(input.frequencyType!.value),
        pick(input.frequencyValue, c.frequencyValue),
        pick(input.periodUnit, c.periodUnit),
        pick(input.periodValue, c.periodValue),
        pick(input.repeatCount, c.repeatCount),
        input.status ?? c.status,
        // Setting it back to pending re-arms the notification.
        input.status == ReminderStatus.pending ? 0 : (c.notified ? 1 : 0),
        pick(input.attachments, c.attachments),
        id,
      ]),
    );
    return byId(id);
  }

  /// Also disables any safety check the reminder backs (legacy).
  Future<void> delete(int id) async {
    await _db.customStatement(
      'UPDATE safety_check_plans SET enabled = 0 WHERE reminder_id = ?',
      [id],
    );
    await _db.customStatement('DELETE FROM reminders WHERE id = ?', [id]);
  }

  /// Legacy `setReminderNotified`: a notified pending reminder is overdue.
  Future<void> setNotified(int id, bool notified) => _db.customStatement(
    '''UPDATE reminders SET notified = ?,
         status = CASE WHEN status = 'pending' THEN 'overdue' ELSE status END
       WHERE id = ?''',
    [notified ? 1 : 0, id],
  );

  /// Legacy `completeReminder`: optionally logs the work, then advances a
  /// recurring reminder to its next occurrence or marks it done.
  ///
  /// Dates are UTC calendar dates, as legacy (`toISOString().slice(0, 10)`).
  Future<Reminder?> complete(
    int id, [
    ReminderCompletion done = const ReminderCompletion(),
  ]) async {
    final c = await byId(id);
    if (c == null || c.status == ReminderStatus.done) return c;

    final now = _now();
    final todayUtc = _isoDate(now.toUtc());
    final serviceType = done.serviceType;
    if (serviceType != null && serviceType.isNotEmpty) {
      if (c.kind == ReminderKind.expense) {
        await ExpenseRepository(_db).create(
          ExpenseInput(
            vehicleId: c.vehicleId,
            date: todayUtc,
            title: c.title,
            category: serviceType,
            categories: [serviceType],
            items: [(category: serviceType, amount: 0)],
            description: done.description ?? c.description,
            amount: 0,
            odometer: done.odometer ?? c.dueOdometer,
          ),
        );
      } else {
        await MaintenanceRepository(_db).create(
          MaintenanceInput(
            vehicleId: c.vehicleId,
            date: todayUtc,
            serviceType: serviceType,
            description: done.description ?? c.title,
            partsCost: done.partsCost ?? 0,
            laborCost: done.laborCost ?? 0,
            cost: (done.partsCost ?? 0) + (done.laborCost ?? 0),
            odometer: done.odometer ?? c.dueOdometer,
          ),
        );
      }
    }

    final completedCount = c.completedCount + 1;
    var nextDueDate = c.dueDate;
    var nextDueOdometer = c.dueOdometer;
    var nextStatus = ReminderStatus.done;
    final repeatsLeft = c.repeatCount == null || c.repeatCount! <= 0
        ? true
        : completedCount < c.repeatCount!;
    final value = c.frequencyValue;
    if (repeatsLeft &&
        _orNull(c.frequencyType) != null &&
        value != null &&
        value > 0) {
      if (c.frequencyType == FrequencyType.days) {
        // `new Date('YYYY-MM-DD')` is UTC midnight; days are 24 h steps.
        final base = c.dueDate == null
            ? now.toUtc()
            : DateTime.tryParse('${c.dueDate}T00:00:00Z') ?? now.toUtc();
        nextDueDate = _isoDate(
          base.add(Duration(milliseconds: (value * 86400000).round())),
        );
        nextStatus = ReminderStatus.pending;
      } else if (c.frequencyType == FrequencyType.km ||
          c.frequencyType == FrequencyType.hours) {
        nextDueOdometer = (c.dueOdometer ?? done.odometer ?? 0) + value;
        nextStatus = ReminderStatus.pending;
      }
    }

    await _db.customStatement(
      '''UPDATE reminders SET
           due_date = ?, due_odometer = ?, status = ?, notified = 0,
           completed_count = ?, last_completed_at = ?
         WHERE id = ?''',
      [
        nextDueDate,
        nextDueOdometer,
        nextStatus,
        completedCount,
        jsIsoString(now),
        id,
      ],
    );
    return byId(id);
  }

  Future<List<ReminderTemplate>> templates() async {
    final rows = await _db
        .customSelect(
          'SELECT * FROM reminder_templates ORDER BY is_default DESC, name ASC',
        )
        .get();
    return rows.map(ReminderTemplate.fromRow).toList();
  }
}

/// Legacy `isReminderDue`: due date reached (UTC today, as legacy), or the
/// odometer at or past the due reading.
bool isReminderDue(Reminder r, num? vehicleOdometer, {DateTime? now}) {
  if (r.status == ReminderStatus.done) return false;
  final due = r.dueDate;
  if (due != null && due.isNotEmpty) {
    if (due.compareTo(_isoDate((now ?? DateTime.now()).toUtc())) <= 0) {
      return true;
    }
  }
  return r.dueOdometer != null &&
      vehicleOdometer != null &&
      vehicleOdometer >= r.dueOdometer!;
}

/// Legacy `isReminderWithinKm` (the "maintenance due soon" banner).
bool isReminderWithinKm(Reminder r, num? vehicleOdometer, num withinKm) {
  if (r.status == ReminderStatus.done || r.dueOdometer == null) return false;
  if (vehicleOdometer == null) return true;
  return r.dueOdometer! - vehicleOdometer <= withinKm;
}

/// Legacy `remindersDueForNotification`.
List<Reminder> remindersDueForNotification(
  List<Reminder> reminders,
  num vehicleOdometer, {
  DateTime? now,
}) => [
  for (final r in reminders)
    if (isReminderDue(r, vehicleOdometer, now: now)) r,
];

class ReminderTemplate {
  const ReminderTemplate({
    required this.id,
    required this.name,
    required this.kind,
    required this.category,
    required this.description,
    required this.dueMode,
    required this.dueOdometer,
    required this.time,
    required this.frequencyType,
    required this.frequencyValue,
    required this.periodUnit,
    required this.periodValue,
    required this.repeatCount,
    required this.isDefault,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ReminderTemplate.fromRow(QueryRow r) {
    final d = r.data;
    return ReminderTemplate(
      id: d['id'] as int,
      name: d['name'] as String,
      kind: d['kind'] as String,
      category: d['category'] as String?,
      description: d['description'] as String?,
      dueMode: d['due_mode'] as String,
      dueOdometer: d['due_odometer'] as num?,
      time: d['time'] as String?,
      frequencyType: d['frequency_type'] as String?,
      frequencyValue: d['frequency_value'] as num?,
      periodUnit: d['period_unit'] as String?,
      periodValue: d['period_value'] as num?,
      repeatCount: d['repeat_count'] as int?,
      isDefault: (d['is_default'] as int? ?? 0) != 0,
      createdAt: d['created_at'] as String,
      updatedAt: d['updated_at'] as String,
    );
  }

  final int id;
  final String name;
  final String kind;
  final String? category;
  final String? description;

  /// 'odometer' | 'date'.
  final String dueMode;
  final num? dueOdometer;
  final String? time;
  final String? frequencyType;
  final num? frequencyValue;
  final String? periodUnit;
  final num? periodValue;
  final int? repeatCount;
  final bool isDefault;
  final String createdAt;
  final String updatedAt;
}

/// JS `Date.prototype.toISOString()`: UTC, always milliseconds.
String jsIsoString(DateTime t) {
  final u = t.toUtc();
  String two(int v) => v.toString().padLeft(2, '0');
  return '${_isoDate(u)}T${two(u.hour)}:${two(u.minute)}:${two(u.second)}'
      '.${u.millisecond.toString().padLeft(3, '0')}Z';
}

String _isoDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String? _orNull(String? s) => s == null || s.isEmpty ? null : s;
String? _trimOrNull(String? s) => _orNull(s?.trim());
