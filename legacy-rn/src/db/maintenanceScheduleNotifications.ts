/**
 * Bridge from maintenance schedules into the EXISTING reminder/notification
 * architecture.
 *
 * WHY A BRIDGE AT ALL
 * -------------------
 * The notification stack already works and is already tested: `reminders` holds
 * `due_odometer` and `due_date`, `remindersDueForNotification()` decides what
 * is due, and `syncReminderNotifications()` schedules the OS notification.
 * Rebuilding any of that for schedules would duplicate working code.
 *
 * So the engine GENERATES reminder rows from schedules and gets out of the way.
 * The one non-obvious requirement is IDEMPOTENCE: a schedule must map to
 * exactly one reminder, forever. Re-syncing on every app launch would otherwise
 * pile up duplicate notifications, so rows are matched by a deterministic key
 * (`schedule:<id>`) stored in the reminder's description and updated in place.
 */
import type { SQLiteDatabase } from 'expo-sqlite';

import {
  createReminder,
  deleteReminder,
  getReminders,
  updateReminder,
  type Reminder,
  type ReminderInput,
} from '@/db/reminders';
import { getVehicles } from '@/db/vehicles';

import { evaluateSchedules } from './maintenanceSchedules';
import type { EvaluatedSchedule } from './maintenanceScheduleEngine';

/** Marker embedded in the reminder description so we can find our own rows. */
const SCHEDULE_KEY_PREFIX = '[schedule:';

function scheduleKey(scheduleId: number): string {
  return `${SCHEDULE_KEY_PREFIX}${scheduleId}]`;
}

/** The schedule id encoded in a reminder, or null if it is not ours. */
export function reminderScheduleId(reminder: Reminder): number | null {
  const description = reminder.description ?? '';
  const start = description.indexOf(SCHEDULE_KEY_PREFIX);
  if (start < 0) {
    return null;
  }
  const end = description.indexOf(']', start);
  if (end < 0) {
    return null;
  }
  const id = Number(description.slice(start + SCHEDULE_KEY_PREFIX.length, end));
  return Number.isInteger(id) ? id : null;
}

/**
 * The due-soon window a schedule generates a reminder at.
 *
 * Matches the engine's own DUE_SOON boundary, so the notification arrives
 * exactly when the dashboard starts flagging it -- not a day earlier, and not
 * only once it is already overdue.
 */
export const REMINDER_LEAD_DAYS = 30;

/**
 * The reminder rows that should exist for a set of schedules.
 *
 * Pure: takes evaluated schedules and the existing reminders, returns the rows
 * to create/update and the ids to delete. All the idempotence reasoning lives
 * here where it can be tested without a database.
 */
export function desiredScheduleReminders(
  schedules: EvaluatedSchedule[],
  existing: Reminder[],
  odometerByVehicle: Map<number, number>,
): {
  create: {
    scheduleId: number;
    vehicleId: number;
    title: string;
    dueDate: string | null;
    dueOdometer: number | null;
    frequencyType: 'none' | 'days' | 'km';
    frequencyValue: number | null;
  }[];
  update: { reminderId: number; patch: Parameters<typeof updateReminder>[2] }[];
  deleteReminderIds: number[];
} {
  const create: ReturnType<typeof desiredScheduleReminders>['create'] = [];
  const update: ReturnType<typeof desiredScheduleReminders>['update'] = [];
  const deleteReminderIds: number[] = [];

  const mine = existing.filter(
    (reminder) => reminderScheduleId(reminder) != null,
  );
  const byScheduleId = new Map<number, Reminder>();
  for (const reminder of mine) {
    byScheduleId.set(reminderScheduleId(reminder) as number, reminder);
  }

  const seen = new Set<number>();

  for (const schedule of schedules) {
    // NORMAL schedules need no reminder: creating one would nag a service that
    // is thousands of kilometres away.
    if (schedule.effectiveStatus === 'normal') {
      continue;
    }
    seen.add(schedule.id);
    const odometer = odometerByVehicle.get(schedule.vehicleId) ?? 0;
    const frequencyType =
      schedule.distanceInterval != null && schedule.timeIntervalDays != null
        ? 'km'
        : schedule.distanceInterval != null
          ? 'km'
          : 'days';
    const frequencyValue =
      frequencyType === 'km'
        ? schedule.distanceInterval
        : schedule.timeIntervalDays;

    const existingRow = byScheduleId.get(schedule.id);

    if (!existingRow) {
      create.push({
        scheduleId: schedule.id,
        vehicleId: schedule.vehicleId,
        title: schedule.name,
        dueDate: schedule.nextDueDate,
        dueOdometer: schedule.nextDueDistance,
        frequencyType,
        frequencyValue,
      });
      continue;
    }

    // Roll the existing row forward rather than duplicating it.
    const changed =
      existingRow.dueDate !== schedule.nextDueDate ||
      existingRow.dueOdometer !== schedule.nextDueDistance ||
      existingRow.title !== schedule.name ||
      existingRow.vehicleId !== schedule.vehicleId ||
      existingRow.status === 'done';
    if (changed) {
      update.push({
        reminderId: existingRow.id,
        patch: {
          title: schedule.name,
          dueDate: schedule.nextDueDate,
          dueOdometer: schedule.nextDueDistance,
          frequencyType,
          frequencyValue,
          // Clearing `done` is what re-arms a rolled-over service. The
          // completed COUNT is not resettable through `ReminderInput`, so it is
          // left alone; it is a lifetime tally, not a per-cycle one.
          status: 'pending',
          notified: 0,
        } as Partial<ReminderInput>,
      });
    }
    void odometer;
  }

  // Any schedule-derived reminder whose schedule is gone, or whose schedule is
  // back to NORMAL, must be removed or it will keep firing.
  for (const reminder of mine) {
    const scheduleId = reminderScheduleId(reminder) as number;
    if (!seen.has(scheduleId)) {
      deleteReminderIds.push(reminder.id);
    }
  }

  return { create, update, deleteReminderIds };
}

export type SyncResult = {
  created: number;
  updated: number;
  deleted: number;
  /** Reminders the caller should feed to the notification pipeline. */
  reminders: Reminder[];
};

/**
 * Reconciles reminder rows with the current schedules.
 *
 * Idempotent: calling it repeatedly converges to the same rows. Intended to run
 * on app focus, alongside whatever already triggers `syncReminderNotifications`.
 */
export async function syncScheduleReminders(
  db: SQLiteDatabase,
  vehicleId: number | null = null,
): Promise<SyncResult> {
  const vehicles = await getVehicles(db);
  const scoped =
    vehicleId == null ? vehicles : vehicles.filter((v) => v.id === vehicleId);
  const odometerByVehicle = new Map(vehicles.map((v) => [v.id, v.odometer]));

  // `getReminders` requires a concrete vehicle, so a fleet-wide sync collects
  // per vehicle rather than changing that function's signature.
  const existing: Reminder[] = [];
  for (const vehicle of scoped) {
    existing.push(...(await getReminders(db, vehicle.id)));
  }

  const schedules = await evaluateSchedules(db, vehicleId);

  const plan = desiredScheduleReminders(schedules, existing, odometerByVehicle);

  for (const item of plan.create) {
    await createReminder(db, {
      vehicleId: item.vehicleId,
      title: item.title,
      description: `${scheduleKey(item.scheduleId)}`,
      kind: 'maintenance',
      dueDate: item.dueDate,
      dueOdometer: item.dueOdometer,
      frequencyType: item.frequencyType,
      frequencyValue: item.frequencyValue,
    });
  }

  for (const item of plan.update) {
    await updateReminder(db, item.reminderId, item.patch);
  }

  for (const reminderId of plan.deleteReminderIds) {
    await deleteReminder(db, reminderId);
  }

  // Re-read so the caller hands the notification pipeline fresh rows.
  const after: Reminder[] = [];
  for (const vehicle of scoped) {
    after.push(...(await getReminders(db, vehicle.id)));
  }

  return {
    created: plan.create.length,
    updated: plan.update.length,
    deleted: plan.deleteReminderIds.length,
    reminders: after,
  };
}
