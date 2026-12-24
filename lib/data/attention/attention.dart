// Port of legacy-rn/src/db/attention.ts (the read side: status, the merged
// list and the counts). The log/complete actions come with the reminders
// screen.
import '../../core/dates.dart';
import '../db/database.dart' show AppDatabase;
import '../patch.dart';
import '../reminders/reminder_logging.dart';
import '../reminders/reminders.dart';
import '../safety/safety_checks.dart';
import '../schedules/schedule_engine.dart';
import '../schedules/schedule_reminders.dart';
import '../schedules/schedules.dart';
import '../vehicles/vehicles.dart';

enum AttentionStatus { overdue, soon, upcoming }

enum AttentionKind { reminder, service, safety }

class AttentionItem {
  const AttentionItem({
    required this.key,
    required this.kind,
    required this.title,
    required this.dueDate,
    required this.dueOdometer,
    required this.status,
    required this.vehicleId,
    this.reminder,
    this.schedule,
  });

  final String key;
  final AttentionKind kind;
  final String title;
  final String? dueDate;
  final num? dueOdometer;
  final AttentionStatus status;
  final Reminder? reminder;
  final EvaluatedSchedule? schedule;
  final int vehicleId;
}

/// `Date.parse('${iso}T12:00:00Z')`: only a bare YYYY-MM-DD parses.
int? _noonMs(String iso) =>
    RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(iso) ? utcDateMs(iso) : null;

/// Legacy `reminderAttentionStatus`.
AttentionStatus reminderAttentionStatus({
  required String? dueDate,
  required num? dueOdometer,
  required String status,
  required num? odometer,
  String unit = 'km',
  required String today,
}) {
  final distance = dueOdometer != null && odometer != null
      ? dueOdometer - odometer
      : null;
  if (status == ReminderStatus.overdue ||
      (dueDate != null && dueDate.compareTo(today) < 0) ||
      (distance != null && distance <= 0)) {
    return AttentionStatus.overdue;
  }
  final a = dueDate == null ? null : _noonMs(dueDate);
  final b = _noonMs(today);
  // NaN in legacy when either side fails to parse: never "soon" by date.
  final days = a == null || b == null ? null : (a - b) / 86400000;
  final window = switch (unit) {
    'hours' => 50,
    'mi' => 600,
    _ => 1000,
  };
  if ((days != null && days <= 30) ||
      (distance != null && distance <= window)) {
    return AttentionStatus.soon;
  }
  return AttentionStatus.upcoming;
}

/// Legacy `buildAttentionItems`. Safety-check reminders are left out here
/// (legacy filters them before it would label them 'safety').
List<AttentionItem> buildAttentionItems(
  List<Reminder> reminders,
  List<EvaluatedSchedule> schedules,
  List<int> safetyIds,
  Vehicle vehicle,
  String today,
) {
  final items = <AttentionItem>[
    for (final r in reminders)
      if (r.status != ReminderStatus.done &&
          r.scheduleId == null &&
          !safetyIds.contains(r.id))
        AttentionItem(
          key: 'reminder:${r.id}',
          kind: AttentionKind.reminder,
          title: r.title,
          dueDate: r.dueDate,
          dueOdometer: r.dueOdometer,
          status: reminderAttentionStatus(
            dueDate: r.dueDate,
            dueOdometer: r.dueOdometer,
            status: r.status,
            odometer: vehicle.odometer,
            unit: vehicle.odometerUnit.name,
            today: today,
          ),
          reminder: r,
          vehicleId: vehicle.id,
        ),
    for (final s in schedules)
      AttentionItem(
        key: 'service:${s.id}',
        kind: AttentionKind.service,
        title: s.name,
        dueDate: s.nextDueDate,
        dueOdometer: s.nextDueDistance,
        status: switch (s.effectiveStatus) {
          ScheduleStatus.overdue => AttentionStatus.overdue,
          ScheduleStatus.dueSoon => AttentionStatus.soon,
          ScheduleStatus.normal => AttentionStatus.upcoming,
        },
        schedule: s,
        vehicleId: vehicle.id,
      ),
  ];
  items.sort(_byUrgency);
  return items;
}

/// Overdue, soon, upcoming; then due date, due distance and key.
int _byUrgency(AttentionItem a, AttentionItem b) {
  var c = a.status.index.compareTo(b.status.index);
  if (c != 0) return c;
  c = (a.dueDate ?? '9999').compareTo(b.dueDate ?? '9999');
  if (c != 0) return c;
  final ao = a.dueOdometer ?? double.infinity;
  final bo = b.dueOdometer ?? double.infinity;
  // Infinity - Infinity is NaN in JS, which counts as a tie.
  if (ao != bo) return ao.compareTo(bo);
  return a.key.compareTo(b.key);
}

/// Legacy `loadAttention`: syncs safety checks first, then merges active
/// reminders and evaluated schedules for one vehicle.
Future<List<AttentionItem>> loadAttention(
  AppDatabase db,
  int vehicleId, {
  String? today,
  Now? now,
}) async {
  final day = today ?? todayIso((now ?? DateTime.now)());
  final plans = await SafetyCheckRepository(
    db,
    now: now,
  ).sync(vehicleId, today: day);
  final vehicle = await VehicleRepository(db).byId(vehicleId);
  if (vehicle == null) return const [];
  return buildAttentionItems(
    await ReminderRepository(db, now: now).active(vehicleId),
    await ScheduleRepository(
      db,
      now: now,
    ).evaluate(vehicleId: vehicleId, today: day),
    [
      for (final p in plans)
        if (p.reminderId != null) p.reminderId!,
    ],
    vehicle,
    day,
  );
}

typedef AttentionCounts = ({int soon, int overdue, int upcoming});

AttentionCounts attentionCounts(List<AttentionItem> items) => (
  soon: items.where((i) => i.status == AttentionStatus.soon).length,
  overdue: items.where((i) => i.status == AttentionStatus.overdue).length,
  upcoming: items.where((i) => i.status == AttentionStatus.upcoming).length,
);

/// Legacy `attentionLogRoute`: "Log it" for any attention row. A service
/// gets (or refreshes) its generated reminder, so saving the log goes
/// through [createLogAndCompleteReminder] like any other reminder.
Future<String> attentionLogRoute(
  AppDatabase db,
  AttentionItem item, {
  Now? now,
}) async {
  final schedule = item.schedule;
  if (schedule == null) {
    final reminder = item.reminder;
    if (reminder == null) throw StateError('Missing reminder');
    return reminderLogRoute(reminder);
  }
  final reminders = ReminderRepository(db, now: now);
  final existing = (await reminders.list(item.vehicleId))
      .where((r) => r.scheduleId == schedule.id)
      .firstOrNull;
  final notes = schedule.notes ?? '';
  final description =
      '[schedule:${schedule.id}]${notes.isNotEmpty ? '\n$notes' : ''}';
  final reminder = existing != null
      ? await reminders.update(
          existing.id,
          ReminderPatch(
            vehicleId: item.vehicleId,
            title: schedule.name,
            kind: const Patch('maintenance'),
            category: Patch(schedule.category),
            description: Patch(description),
            dueDate: Patch(schedule.nextDueDate),
            dueOdometer: Patch(schedule.nextDueDistance),
            status: ReminderStatus.pending,
          ),
        )
      : await reminders.create(
          ReminderInput(
            vehicleId: item.vehicleId,
            title: schedule.name,
            kind: 'maintenance',
            category: schedule.category,
            description: description,
            dueDate: schedule.nextDueDate,
            dueOdometer: schedule.nextDueDistance,
            status: ReminderStatus.pending,
          ),
        );
  if (reminder == null) throw StateError('Could not prepare schedule');
  return reminderLogRoute(reminder);
}

typedef AttentionWorkspace = ({
  List<AttentionItem> items,
  int completedThisMonth,
  int vehicleCount,
});

/// Legacy `loadAttentionWorkspace`: one vehicle, or the whole garage when
/// [vehicleId] is null.
Future<AttentionWorkspace> loadAttentionWorkspace(
  AppDatabase db,
  int? vehicleId, {
  String? today,
  Now? now,
}) async {
  final day = today ?? todayIso((now ?? DateTime.now)());
  final fleet = await VehicleRepository(db).all();
  final scoped = vehicleId == null
      ? fleet
      : fleet.where((v) => v.id == vehicleId).toList();
  final safety = SafetyCheckRepository(db, now: now);
  final plans = [for (final v in scoped) await safety.sync(v.id, today: day)];
  final reminders = await ReminderRepository(db, now: now).list(vehicleId);
  final schedules = await ScheduleRepository(
    db,
    now: now,
  ).evaluate(vehicleId: vehicleId, today: day, vehicles: fleet);
  final completionRows = await db
      .customSelect(
        "SELECT key, value FROM app_settings WHERE key LIKE 'schedule_completed_%'",
      )
      .get();

  final active = reminders.where(
    (r) =>
        r.status == ReminderStatus.pending ||
        r.status == ReminderStatus.overdue,
  );
  final items = [
    for (final (index, vehicle) in scoped.indexed)
      ...buildAttentionItems(
        [
          for (final r in active)
            if (r.vehicleId == vehicle.id) r,
        ],
        [
          for (final s in schedules)
            if (s.vehicleId == vehicle.id) s,
        ],
        [
          for (final p in plans[index])
            if (p.reminderId != null) p.reminderId!,
        ],
        vehicle,
        day,
      ),
  ]..sort(_byUrgency);

  final month = day.substring(0, 7);
  var completedThisMonth = reminders
      .where(
        (r) =>
            r.scheduleId == null &&
            (r.lastCompletedAt?.startsWith(month) ?? false),
      )
      .length;
  final completions = {
    for (final row in completionRows)
      row.read<String>('key'): row.read<String>('value'),
  };
  // Later reminders win, as a JS Map built from entries.
  final legacyCompletions = {
    for (final r in reminders)
      if (r.scheduleId != null) r.scheduleId!: r.lastCompletedAt,
  };
  for (final schedule in schedules) {
    final value =
        completions['schedule_completed_${schedule.id}'] ??
        legacyCompletions[schedule.id];
    if (value?.startsWith(month) ?? false) completedThisMonth++;
  }
  return (
    items: items,
    completedThisMonth: completedThisMonth,
    vehicleCount: fleet.length,
  );
}

/// Legacy `markAttentionServiced`: completes without a financial log; both
/// schedule clocks advance together.
Future<void> markAttentionServiced(
  AppDatabase db,
  AttentionItem item, {
  String? today,
  Now? now,
}) async {
  final day = today ?? todayIso((now ?? DateTime.now)());
  final vehicle = await VehicleRepository(db).byId(item.vehicleId);
  final reminders = ReminderRepository(db, now: now);
  await db.transaction(() async {
    final schedule = item.schedule;
    final reminder = item.reminder;
    if (schedule != null) {
      final done = await ScheduleRepository(
        db,
        now: now,
      ).complete(schedule.id, atDistance: vehicle?.odometer, atDate: day);
      if (done == null) throw StateError('Task no longer exists');
      final linked = (await reminders.list(item.vehicleId))
          .where((r) => r.scheduleId == schedule.id)
          .firstOrNull;
      if (linked != null) {
        await reminders.complete(
          linked.id,
          ReminderCompletion(odometer: vehicle?.odometer),
        );
      }
    } else if (reminder != null) {
      await reminders.complete(
        reminder.id,
        ReminderCompletion(odometer: vehicle?.odometer),
      );
    }
  });
  await syncScheduleReminders(db, vehicleId: item.vehicleId, now: now);
}

/// A recurring service, or a reminder with a real repeat interval.
bool attentionRepeats(AttentionItem item) {
  if (item.schedule != null) return true;
  final r = item.reminder;
  return r?.frequencyType != null &&
      r!.frequencyType!.isNotEmpty &&
      r.frequencyType != 'none' &&
      (r.frequencyValue ?? 0) > 0;
}
