import type { SQLiteDatabase } from 'expo-sqlite';
import {
  evaluateSchedules,
  completeMaintenanceSchedule,
  type EvaluatedSchedule,
} from './maintenanceSchedules';
import {
  getActiveReminders,
  completeReminder,
  getReminders,
  createReminder,
  updateReminder,
  type Reminder,
} from './reminders';
import { syncSafetyChecks } from './safetyChecks';
import { getVehicleById, getVehicles, type Vehicle } from './vehicles';
import {
  reminderScheduleId,
  syncScheduleReminders,
} from './maintenanceScheduleNotifications';
import { reminderLogRoute } from './reminderLogging';
import { todayISO } from '@/utils/date';
export type AttentionStatus = 'overdue' | 'soon' | 'upcoming';
export type AttentionItem = {
  key: string;
  kind: 'reminder' | 'service' | 'safety';
  title: string;
  dueDate: string | null;
  dueOdometer: number | null;
  status: AttentionStatus;
  reminder?: Reminder;
  schedule?: EvaluatedSchedule;
  vehicleId: number;
};
export function reminderAttentionStatus(
  reminder: Pick<Reminder, 'dueDate' | 'dueOdometer' | 'status'>,
  odometer: number | null,
  unit = 'km',
  today = todayISO(),
): AttentionStatus {
  const distance =
    reminder.dueOdometer != null && odometer != null
      ? reminder.dueOdometer - odometer
      : null;
  if (
    reminder.status === 'overdue' ||
    (reminder.dueDate != null && reminder.dueDate < today) ||
    (distance != null && distance <= 0)
  )
    return 'overdue';
  const days =
    reminder.dueDate == null
      ? null
      : (Date.parse(`${reminder.dueDate}T12:00:00Z`) -
          Date.parse(`${today}T12:00:00Z`)) /
        86400000;
  if (
    (days != null && days <= 30) ||
    (distance != null &&
      distance <= (unit === 'hours' ? 50 : unit === 'mi' ? 600 : 1000))
  )
    return 'soon';
  return 'upcoming';
}
export function buildAttentionItems(
  reminders: Reminder[],
  schedules: EvaluatedSchedule[],
  safetyIds: number[],
  vehicle: Vehicle,
  today = todayISO(),
): AttentionItem[] {
  const items: AttentionItem[] = reminders
    .filter(
      (r) =>
        r.status !== 'done' &&
        reminderScheduleId(r) == null &&
        !safetyIds.includes(r.id),
    )
    .map((r) => ({
      key: `reminder:${r.id}`,
      kind: safetyIds.includes(r.id) ? 'safety' : 'reminder',
      title: r.title,
      dueDate: r.dueDate,
      dueOdometer: r.dueOdometer,
      status: reminderAttentionStatus(
        r,
        vehicle.odometer,
        vehicle.odometerUnit,
        today,
      ),
      reminder: r,
      vehicleId: vehicle.id,
    }));
  for (const schedule of schedules)
    items.push({
      key: `service:${schedule.id}`,
      kind: 'service',
      title: schedule.name,
      dueDate: schedule.nextDueDate,
      dueOdometer: schedule.nextDueDistance,
      status:
        schedule.effectiveStatus === 'overdue'
          ? 'overdue'
          : schedule.effectiveStatus === 'due_soon'
            ? 'soon'
            : 'upcoming',
      schedule,
      vehicleId: vehicle.id,
    });
  const rank = { overdue: 0, soon: 1, upcoming: 2 };
  return items.sort(
    (a, b) =>
      rank[a.status] - rank[b.status] ||
      (a.dueDate ?? '9999').localeCompare(b.dueDate ?? '9999') ||
      (a.dueOdometer ?? Infinity) - (b.dueOdometer ?? Infinity) ||
      a.key.localeCompare(b.key),
  );
}
export async function loadAttention(
  db: SQLiteDatabase,
  vehicleId: number,
  today = todayISO(),
) {
  const plans = await syncSafetyChecks(db, vehicleId, today);
  const [vehicle, reminders, schedules] = await Promise.all([
    getVehicleById(db, vehicleId),
    getActiveReminders(db, vehicleId),
    evaluateSchedules(db, vehicleId, today),
  ]);
  return vehicle
    ? buildAttentionItems(
        reminders,
        schedules,
        plans.flatMap((p) => (p.reminderId == null ? [] : [p.reminderId])),
        vehicle,
        today,
      )
    : [];
}
export function attentionCounts(items: AttentionItem[]) {
  return {
    soon: items.filter((i) => i.status === 'soon').length,
    overdue: items.filter((i) => i.status === 'overdue').length,
    upcoming: items.filter((i) => i.status === 'upcoming').length,
  };
}
/** Reuse the transactional log/completion path, including for an upcoming service. */
export async function attentionLogRoute(
  db: SQLiteDatabase,
  item: AttentionItem,
) {
  if (!item.schedule) {
    if (!item.reminder) throw new Error('Missing reminder');
    return reminderLogRoute(item.reminder);
  }
  const schedule = item.schedule;
  const existing = (await getReminders(db, item.vehicleId)).find(
    (r) => reminderScheduleId(r) === schedule.id,
  );
  const input = {
    vehicleId: item.vehicleId,
    title: schedule.name,
    kind: 'maintenance' as const,
    category: schedule.category,
    description: `[schedule:${schedule.id}]${schedule.notes ? `\n${schedule.notes}` : ''}`,
    dueDate: schedule.nextDueDate,
    dueOdometer: schedule.nextDueDistance,
    status: 'pending' as const,
  };
  const reminder = existing
    ? await updateReminder(db, existing.id, input)
    : await createReminder(db, input);
  if (!reminder) throw new Error('Could not prepare schedule');
  return reminderLogRoute(reminder);
}

/** A reminder workspace can cover one vehicle or the whole garage. */
export async function loadAttentionWorkspace(
  db: SQLiteDatabase,
  vehicleId: number | null,
  today = todayISO(),
) {
  const fleet = await getVehicles(db);
  const scoped =
    vehicleId == null
      ? fleet
      : fleet.filter((vehicle) => vehicle.id === vehicleId);
  const plans = await Promise.all(
    scoped.map((vehicle) => syncSafetyChecks(db, vehicle.id, today)),
  );
  const [reminders, schedules, completionRows] = await Promise.all([
    getReminders(db, vehicleId),
    evaluateSchedules(db, vehicleId, today, fleet),
    db.getAllAsync<{ key: string; value: string }>(
      "SELECT key, value FROM app_settings WHERE key LIKE 'schedule_completed_%'",
    ),
  ]);
  const active = reminders.filter(
    (r) => r.status === 'pending' || r.status === 'overdue',
  );
  const remindersByVehicle = new Map<number, Reminder[]>();
  const schedulesByVehicle = new Map<number, EvaluatedSchedule[]>();
  for (const r of active) {
    const bucket = remindersByVehicle.get(r.vehicleId) ?? [];
    bucket.push(r);
    remindersByVehicle.set(r.vehicleId, bucket);
  }
  for (const s of schedules) {
    const bucket = schedulesByVehicle.get(s.vehicleId) ?? [];
    bucket.push(s);
    schedulesByVehicle.set(s.vehicleId, bucket);
  }
  const items = scoped
    .flatMap((vehicle, index) =>
      buildAttentionItems(
        remindersByVehicle.get(vehicle.id) ?? [],
        schedulesByVehicle.get(vehicle.id) ?? [],
        plans[index].flatMap((p) =>
          p.reminderId == null ? [] : [p.reminderId],
        ),
        vehicle,
        today,
      ),
    )
    .sort((a, b) => {
      const rank = { overdue: 0, soon: 1, upcoming: 2 };
      return (
        rank[a.status] - rank[b.status] ||
        (a.dueDate ?? '9999').localeCompare(b.dueDate ?? '9999') ||
        (a.dueOdometer ?? Infinity) - (b.dueOdometer ?? Infinity) ||
        a.key.localeCompare(b.key)
      );
    });
  const month = today.slice(0, 7);
  let completedThisMonth = reminders.filter(
    (r) =>
      reminderScheduleId(r) == null && r.lastCompletedAt?.startsWith(month),
  ).length;
  const completions = new Map(
    completionRows.map((row) => [row.key, row.value]),
  );
  const legacyCompletions = new Map(
    reminders.flatMap((r) => {
      const id = reminderScheduleId(r);
      return id == null ? [] : [[id, r.lastCompletedAt] as const];
    }),
  );
  for (const schedule of schedules) {
    const value =
      completions.get(`schedule_completed_${schedule.id}`) ??
      legacyCompletions.get(schedule.id);
    if (value?.startsWith(month)) completedThisMonth++;
  }
  return { items, completedThisMonth, vehicleCount: fleet.length };
}

/** Explicit completion without creating a financial log; both schedule clocks advance together. */
export async function markAttentionServiced(
  db: SQLiteDatabase,
  item: AttentionItem,
  today = todayISO(),
) {
  const vehicle = await getVehicleById(db, item.vehicleId);
  await db.withTransactionAsync(async () => {
    if (item.schedule) {
      const done = await completeMaintenanceSchedule(
        db,
        item.schedule.id,
        vehicle?.odometer ?? null,
        today,
      );
      if (!done) throw new Error('Task no longer exists');
      const linked = (await getReminders(db, item.vehicleId)).find(
        (reminder) => reminderScheduleId(reminder) === item.schedule!.id,
      );
      if (linked) {
        await completeReminder(db, linked.id, { odometer: vehicle?.odometer });
      }
    } else if (item.reminder) {
      await completeReminder(db, item.reminder.id, {
        odometer: vehicle?.odometer,
      });
    }
  });
  await syncScheduleReminders(db, item.vehicleId);
}
