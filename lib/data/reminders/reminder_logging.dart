// Port of legacy-rn/src/db/reminderLogging.ts: "Log it" on a reminder opens
// a new expense or service form, and saving that record completes the
// reminder in the same transaction.
import 'package:drift/drift.dart' show Variable;

import '../db/database.dart' show AppDatabase;
import '../logs/expenses.dart';
import '../logs/fuel_logs.dart';
import '../logs/maintenance.dart';
import '../safety/safety_checks.dart';
import '../schedules/schedules.dart';
import '../sql.dart';
import 'reminders.dart';

/// Legacy `reminderLogRoute`: always a new log carrying `reminderId`, never
/// the reminder's own edit form.
String reminderLogRoute(Reminder reminder) => reminderLogLocation(
  id: reminder.id,
  vehicleId: reminder.vehicleId,
  kind: reminder.kind,
);

String reminderLogLocation({
  required int id,
  required int vehicleId,
  String? kind,
}) => Uri(
  path: kind == 'expense' ? '/expense-form' : '/maintenance-form',
  queryParameters: {'reminderId': '$id', 'vehicleId': '$vehicleId'},
).toString();

/// A save that must not go through; nothing was written.
class ReminderLogException implements Exception {
  ReminderLogException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// What the logging form knows about its reminder.
class ReminderLogLink {
  const ReminderLogLink({
    required this.reminderId,
    required this.vehicleId,
    required this.odometer,
    this.date,
    this.allowCompleted = false,
    this.completionCount,
  });

  final int? reminderId;
  final int vehicleId;
  final num? odometer;
  final String? date;

  /// The user explicitly chose to add a log to a completed reminder.
  final bool allowCompleted;

  /// Completion being logged, captured when the form opened.
  final int? completionCount;
}

/// Legacy `createLogAndCompleteReminder`. [createLog] writes an [Expense], a
/// [MaintenanceRecord] or a [FuelLog]; a failed write or completion rolls
/// back both.
/// A record is attached once per completion, so a retried form is a no-op.
Future<void> createLogAndCompleteReminder(
  AppDatabase db,
  ReminderLogLink link,
  Future<Object?> Function() createLog, {
  Now? now,
}) => withLogTransaction(db, () async {
  final reminders = ReminderRepository(db, now: now);
  Reminder? linked;
  var completionCount = 0;
  final reminderId = link.reminderId;
  if (reminderId != null) {
    final reminder = await reminders.byId(reminderId);
    linked = reminder;
    if (reminder == null) {
      throw ReminderLogException('Reminder no longer exists');
    }
    final done = reminder.status == ReminderStatus.done;
    if (done && !link.allowCompleted) {
      throw ReminderLogException('Reminder is already completed');
    }
    if (reminder.vehicleId != link.vehicleId) {
      throw ReminderLogException(
        'Reminder vehicle mismatch (${reminder.vehicleId} vs ${link.vehicleId})',
      );
    }
    final expected = reminder.completedCount + (done ? 0 : 1);
    completionCount = link.completionCount ?? expected;
    final attached = await db
        .customSelect(
          'SELECT reminder_id FROM reminder_log_links WHERE reminder_id = ? AND completed_count = ?',
          variables: [Variable(reminder.id), Variable(completionCount)],
        )
        .getSingleOrNull();
    if (attached != null) return;
    if (completionCount != expected) {
      throw ReminderLogException('Reminder changed while this log was open');
    }
  }

  final record = await createLog();
  final (recordId, recordVehicle, isExpense) = switch (record) {
    Expense e => (e.id, e.vehicleId, true),
    MaintenanceRecord m => (m.id, m.vehicleId, false),
    FuelLog f => (f.id, f.vehicleId, false),
    _ => (null, null, false),
  };
  if (recordId == null || recordVehicle != link.vehicleId) {
    throw ReminderLogException('Log could not be saved');
  }

  if (reminderId != null && linked?.status != ReminderStatus.done) {
    final completed = await reminders.complete(
      reminderId,
      ReminderCompletion(odometer: link.odometer),
    );
    if (completed == null) {
      throw ReminderLogException('Reminder could not be completed');
    }
    await SafetyCheckRepository(
      db,
      now: now,
    ).complete(reminderId, today: link.date);
    final scheduleId = linked?.scheduleId;
    if (scheduleId != null) {
      final schedule = await ScheduleRepository(
        db,
        now: now,
      ).complete(scheduleId, atDistance: link.odometer, atDate: link.date);
      if (schedule == null || schedule.vehicleId != link.vehicleId) {
        throw ReminderLogException('Schedule could not be completed');
      }
      await reminders.update(
        reminderId,
        const ReminderPatch(status: ReminderStatus.done),
      );
    }
  }
  // Deliberate change: legacy wrote a fuel log's id into `maintenance_id`
  // (it tells the two apart by a `category` field), which breaks the foreign
  // key or links an unrelated service record. The table holds only expenses
  // and services, so a fuel log completes the reminder without a link row.
  if (reminderId != null && record is! FuelLog) {
    await db.customInsert(
      'INSERT INTO reminder_log_links (reminder_id, completed_count, expense_id, maintenance_id) VALUES (?, ?, ?, ?)',
      variables: sqlArgs([
        reminderId,
        completionCount,
        isExpense ? recordId : null,
        isExpense ? null : recordId,
      ]),
    );
  }
});
