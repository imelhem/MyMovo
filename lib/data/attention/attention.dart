// Port of legacy-rn/src/db/attention.ts (the read side: status, the merged
// list and the counts). The log/complete actions come with the reminders
// screen.
import '../../core/dates.dart';
import '../db/database.dart' show AppDatabase;
import '../reminders/reminders.dart';
import '../safety/safety_checks.dart';
import '../schedules/schedule_engine.dart';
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
  items.sort((a, b) {
    var c = a.status.index.compareTo(b.status.index);
    if (c != 0) return c;
    c = (a.dueDate ?? '9999').compareTo(b.dueDate ?? '9999');
    if (c != 0) return c;
    final ao = a.dueOdometer ?? double.infinity;
    final bo = b.dueOdometer ?? double.infinity;
    // Infinity - Infinity is NaN in JS, which counts as a tie.
    if (ao != bo) return ao.compareTo(bo);
    return a.key.compareTo(b.key);
  });
  return items;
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
