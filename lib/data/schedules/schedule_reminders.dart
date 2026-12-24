// Port of legacy-rn/src/db/maintenanceScheduleNotifications.ts: generates
// one `[schedule:<id>]` reminder per due-soon or overdue schedule, so the
// existing reminder notifications cover schedules too.
import '../db/database.dart' show AppDatabase;
import '../patch.dart';
import '../reminders/reminders.dart';
import '../vehicles/vehicles.dart';
import 'schedule_engine.dart';
import 'schedules.dart';

const reminderLeadDays = 30;

typedef ScheduleReminderCreate = ({
  int scheduleId,
  int vehicleId,
  String title,
  String? dueDate,
  num? dueOdometer,
  String frequencyType,
  num? frequencyValue,
});

typedef ScheduleReminderPlan = ({
  List<ScheduleReminderCreate> create,
  List<({int reminderId, ReminderPatch patch})> update,
  List<int> deleteReminderIds,
});

/// Legacy `desiredScheduleReminders` (pure).
ScheduleReminderPlan desiredScheduleReminders(
  List<EvaluatedSchedule> schedules,
  List<Reminder> existing,
) {
  final create = <ScheduleReminderCreate>[];
  final update = <({int reminderId, ReminderPatch patch})>[];
  final mine = [
    for (final r in existing)
      if (r.scheduleId != null) r,
  ];
  // Last row wins on duplicates, as the legacy Map.
  final bySchedule = {for (final r in mine) r.scheduleId!: r};
  final seen = <int>{};

  for (final s in schedules) {
    if (s.effectiveStatus == ScheduleStatus.normal) continue;
    seen.add(s.id);
    // Legacy tests `!= null` here, not `> 0`.
    final frequencyType = s.schedule.distanceInterval != null
        ? FrequencyType.km
        : FrequencyType.days;
    final frequencyValue = frequencyType == FrequencyType.km
        ? s.schedule.distanceInterval
        : s.schedule.timeIntervalDays;
    final row = bySchedule[s.id];
    if (row == null) {
      create.add((
        scheduleId: s.id,
        vehicleId: s.vehicleId,
        title: s.name,
        dueDate: s.nextDueDate,
        dueOdometer: s.nextDueDistance,
        frequencyType: frequencyType,
        frequencyValue: frequencyValue,
      ));
      continue;
    }
    final changed =
        row.dueDate != s.nextDueDate ||
        row.dueOdometer != s.nextDueDistance ||
        row.title != s.name ||
        row.vehicleId != s.vehicleId ||
        row.status == ReminderStatus.done;
    if (changed) {
      update.add((
        reminderId: row.id,
        // Status pending also clears `notified`, which re-arms the reminder.
        patch: ReminderPatch(
          title: s.name,
          dueDate: Patch(s.nextDueDate),
          dueOdometer: Patch(s.nextDueDistance),
          frequencyType: Patch(frequencyType),
          frequencyValue: Patch(frequencyValue),
          status: ReminderStatus.pending,
        ),
      ));
    }
  }
  return (
    create: create,
    update: update,
    deleteReminderIds: [
      for (final r in mine)
        if (!seen.contains(r.scheduleId)) r.id,
    ],
  );
}

/// Legacy `syncScheduleReminders`: idempotent; returns the fresh reminders.
Future<({int created, int updated, int deleted, List<Reminder> reminders})>
syncScheduleReminders(
  AppDatabase db, {
  int? vehicleId,
  DateTime Function()? now,
}) async {
  final vehicles = await VehicleRepository(db).all();
  final scoped = vehicleId == null
      ? vehicles
      : vehicles.where((v) => v.id == vehicleId).toList();
  final reminders = ReminderRepository(db, now: now);
  Future<List<Reminder>> collect() async => [
    for (final v in scoped) ...await reminders.list(v.id),
  ];

  final plan = desiredScheduleReminders(
    await ScheduleRepository(
      db,
      now: now,
    ).evaluate(vehicleId: vehicleId, vehicles: vehicles),
    await collect(),
  );
  for (final c in plan.create) {
    await reminders.create(
      ReminderInput(
        vehicleId: c.vehicleId,
        title: c.title,
        description: '[schedule:${c.scheduleId}]',
        kind: ReminderKind.maintenance,
        dueDate: c.dueDate,
        dueOdometer: c.dueOdometer,
        frequencyType: c.frequencyType,
        frequencyValue: c.frequencyValue,
      ),
    );
  }
  for (final u in plan.update) {
    await reminders.update(u.reminderId, u.patch);
  }
  for (final id in plan.deleteReminderIds) {
    await reminders.delete(id);
  }
  return (
    created: plan.create.length,
    updated: plan.update.length,
    deleted: plan.deleteReminderIds.length,
    reminders: await collect(),
  );
}
