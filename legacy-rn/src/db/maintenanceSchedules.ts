/**
 * Smart maintenance schedules — persistence.
 *
 * A schedule is the recurring PLAN ("oil every 10,000 km or 6 months"). A
 * `reminders` row is the generated due-soon instance. Keeping them apart is what
 * lets the notification architecture keep working untouched: the engine writes
 * reminder rows, and `remindersDueForNotification` + `syncReminderNotifications`
 * do the rest exactly as they always have.
 *
 * `status` is stored for querying, but `evaluateSchedule` is what every read
 * path uses, so a stale stored value can never report an overdue service as
 * NORMAL.
 */
import type { SQLiteDatabase } from 'expo-sqlite';

import { getVehicles, type Vehicle } from '@/db/vehicles';

import {
  computeNextDue,
  effectiveScheduleStatus,
  evaluateSchedule,
  type ScheduleStatus,
} from './maintenanceScheduleEngine';

export type {
  ScheduleStatus,
  EvaluatedSchedule,
} from './maintenanceScheduleEngine';

export type MaintenanceSchedule = {
  id: number;
  vehicleId: number;
  name: string;
  category: string;
  /** Service interval in the vehicle's odometer unit; null disables the trigger. */
  distanceInterval: number | null;
  /** Service interval in days; null disables the trigger. */
  timeIntervalDays: number | null;
  lastDistance: number | null;
  lastServiceDate: string | null;
  nextDueDistance: number | null;
  nextDueDate: string | null;
  /** Last computed status; reads re-derive it. */
  status: ScheduleStatus;
  notes: string | null;
  createdAt: string;
  updatedAt: string;
};

export type MaintenanceScheduleInput = {
  vehicleId: number;
  name: string;
  category?: string | null;
  distanceInterval?: number | null;
  timeIntervalDays?: number | null;
  lastDistance?: number | null;
  lastServiceDate?: string | null;
  notes?: string | null;
};

type ScheduleRow = {
  id: number;
  vehicle_id: number;
  name: string;
  category: string | null;
  distance_interval: number | null;
  time_interval_days: number | null;
  last_distance: number | null;
  last_service_date: string | null;
  next_due_distance: number | null;
  next_due_date: string | null;
  status: string | null;
  notes: string | null;
  created_at: string;
  updated_at: string;
};

const SELECT = 'SELECT * FROM maintenance_schedules';

function toStatus(value: string | null): ScheduleStatus {
  return value === 'due_soon' || value === 'overdue' ? value : 'normal';
}

function mapSchedule(row: ScheduleRow): MaintenanceSchedule {
  return {
    id: row.id,
    vehicleId: row.vehicle_id,
    name: row.name,
    category: row.category || 'Other',
    distanceInterval: row.distance_interval,
    timeIntervalDays: row.time_interval_days,
    lastDistance: row.last_distance,
    lastServiceDate: row.last_service_date,
    nextDueDistance: row.next_due_distance,
    nextDueDate: row.next_due_date,
    status: toStatus(row.status),
    notes: row.notes,
    createdAt: row.created_at,
    updatedAt: row.updated_at,
  };
}

/** Local `YYYY-MM-DD`, matching the rest of the app. */
function todayISO(): string {
  const now = new Date();
  return `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}-${String(
    now.getDate(),
  ).padStart(2, '0')}`;
}

/**
 * Normalises an interval to a positive integer, or null.
 *
 * Zero and negatives are treated as "not configured" rather than as a service
 * due every 0 km, which would make the schedule permanently overdue.
 */
function cleanInterval(value: number | null | undefined): number | null {
  if (value == null || !Number.isFinite(value)) {
    return null;
  }
  const rounded = Math.round(value);
  return rounded > 0 ? rounded : null;
}

/** Raw rows, for callers that evaluate themselves. */
export async function getMaintenanceSchedules(
  db: SQLiteDatabase,
  vehicleId: number | null = null,
): Promise<MaintenanceSchedule[]> {
  const rows = await db.getAllAsync<ScheduleRow>(
    vehicleId == null
      ? `${SELECT} ORDER BY name COLLATE NOCASE`
      : `${SELECT} WHERE vehicle_id = ? ORDER BY name COLLATE NOCASE`,
    ...(vehicleId == null ? [] : [vehicleId]),
  );
  return rows.map(mapSchedule);
}

export async function getMaintenanceScheduleById(
  db: SQLiteDatabase,
  id: number,
): Promise<MaintenanceSchedule | null> {
  const row = await db.getFirstAsync<ScheduleRow>(`${SELECT} WHERE id = ?`, id);
  return row ? mapSchedule(row) : null;
}

/**
 * Schedules with their DERIVED status and runway attached.
 *
 * This is the read path everything else should use: the stored `status` column
 * is only ever a cache of this computation.
 */
export async function evaluateSchedules(
  db: SQLiteDatabase,
  vehicleId: number | null = null,
  today = todayISO(),
  cachedVehicles?: Vehicle[],
): Promise<import('./maintenanceScheduleEngine').EvaluatedSchedule[]> {
  const [schedules, vehicles] = await Promise.all([
    getMaintenanceSchedules(db, vehicleId),
    cachedVehicles ?? getVehicles(db),
  ]);
  const odometerById = new Map(vehicles.map((v) => [v.id, v.odometer]));
  return schedules.map((schedule) =>
    evaluateSchedule(
      schedule,
      odometerById.get(schedule.vehicleId) ?? 0,
      today,
    ),
  );
}

export type CreateScheduleResult =
  | { ok: true; schedule: MaintenanceSchedule }
  | { ok: false; reason: 'no_trigger' };

export async function createMaintenanceSchedule(
  db: SQLiteDatabase,
  input: MaintenanceScheduleInput,
  today = todayISO(),
): Promise<CreateScheduleResult> {
  const distanceInterval = cleanInterval(input.distanceInterval);
  const timeIntervalDays = cleanInterval(input.timeIntervalDays);
  // A schedule with neither trigger could never come due. Rejecting it here is
  // clearer than storing a row that silently never fires.
  if (distanceInterval == null && timeIntervalDays == null) {
    return { ok: false, reason: 'no_trigger' };
  }

  const vehicle = (await getVehicles(db)).find((v) => v.id === input.vehicleId);
  const { nextDueDistance, nextDueDate } = computeNextDue(
    {
      distanceInterval,
      timeIntervalDays,
      lastDistance: cleanInterval(input.lastDistance),
      lastServiceDate: input.lastServiceDate?.trim() || null,
    },
    vehicle?.odometer ?? 0,
    today,
  );
  const status = effectiveScheduleStatus(
    {
      distanceInterval,
      timeIntervalDays,
      nextDueDistance,
      nextDueDate,
    },
    vehicle?.odometer ?? 0,
    today,
  );

  const result = await db.runAsync(
    `INSERT INTO maintenance_schedules
       (vehicle_id, name, category, distance_interval, time_interval_days,
        last_distance, last_service_date, next_due_distance, next_due_date, status, notes)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    input.vehicleId,
    input.name.trim(),
    input.category?.trim() || 'Other',
    distanceInterval,
    timeIntervalDays,
    cleanInterval(input.lastDistance),
    input.lastServiceDate?.trim() || null,
    nextDueDistance,
    nextDueDate,
    status,
    input.notes?.trim() || null,
  );
  const created = await getMaintenanceScheduleById(db, result.lastInsertRowId);
  return { ok: true, schedule: created as MaintenanceSchedule };
}

export async function updateMaintenanceSchedule(
  db: SQLiteDatabase,
  id: number,
  input: MaintenanceScheduleInput,
  today = todayISO(),
): Promise<CreateScheduleResult> {
  const distanceInterval = cleanInterval(input.distanceInterval);
  const timeIntervalDays = cleanInterval(input.timeIntervalDays);
  if (distanceInterval == null && timeIntervalDays == null) {
    return { ok: false, reason: 'no_trigger' };
  }

  const vehicle = (await getVehicles(db)).find((v) => v.id === input.vehicleId);
  const { nextDueDistance, nextDueDate } = computeNextDue(
    {
      distanceInterval,
      timeIntervalDays,
      lastDistance: cleanInterval(input.lastDistance),
      lastServiceDate: input.lastServiceDate?.trim() || null,
    },
    vehicle?.odometer ?? 0,
    today,
  );
  const status = effectiveScheduleStatus(
    {
      distanceInterval,
      timeIntervalDays,
      nextDueDistance,
      nextDueDate,
    },
    vehicle?.odometer ?? 0,
    today,
  );

  const result = await db.runAsync(
    `UPDATE maintenance_schedules SET
       vehicle_id = ?, name = ?, category = ?, distance_interval = ?,
       time_interval_days = ?, last_distance = ?, last_service_date = ?,
       next_due_distance = ?, next_due_date = ?, status = ?, notes = ?,
       updated_at = datetime('now')
     WHERE id = ?`,
    input.vehicleId,
    input.name.trim(),
    input.category?.trim() || 'Other',
    distanceInterval,
    timeIntervalDays,
    cleanInterval(input.lastDistance),
    input.lastServiceDate?.trim() || null,
    nextDueDistance,
    nextDueDate,
    status,
    input.notes?.trim() || null,
    id,
  );
  if (result.changes === 0) {
    return { ok: false, reason: 'no_trigger' };
  }
  const updated = await getMaintenanceScheduleById(db, id);
  return { ok: true, schedule: updated as MaintenanceSchedule };
}

export async function deleteMaintenanceSchedule(
  db: SQLiteDatabase,
  id: number,
): Promise<boolean> {
  const result = await db.runAsync(
    'DELETE FROM maintenance_schedules WHERE id = ?',
    id,
  );
  return result.changes > 0;
}

/**
 * Records that a service was done, and rolls the schedule forward.
 *
 * This is the "completed" action. It resets BOTH clocks from one moment in
 * time, which is what stops a hybrid schedule drifting: after an oil change the
 * distance target is recalculated from today's odometer and the date target
 * from today, not from the old, stale anchor.
 */
export async function completeMaintenanceSchedule(
  db: SQLiteDatabase,
  id: number,
  atDistance?: number | null,
  atDate?: string | null,
): Promise<MaintenanceSchedule | null> {
  const existing = await getMaintenanceScheduleById(db, id);
  if (!existing) {
    return null;
  }
  const today = atDate ?? todayISO();
  const { nextDueDistance, nextDueDate } = computeNextDue(
    {
      distanceInterval: existing.distanceInterval,
      timeIntervalDays: existing.timeIntervalDays,
      lastDistance: cleanInterval(atDistance) ?? existing.lastDistance ?? null,
      lastServiceDate: today,
    },
    existing.lastDistance ?? 0,
    today,
  );
  await db.runAsync(
    `UPDATE maintenance_schedules SET
       last_distance = ?, last_service_date = ?, next_due_distance = ?,
       next_due_date = ?, status = 'normal', updated_at = datetime('now')
     WHERE id = ?`,
    cleanInterval(atDistance) ?? existing.lastDistance ?? null,
    today,
    nextDueDistance,
    nextDueDate,
    id,
  );
  await db.runAsync(
    `INSERT INTO app_settings (key,value) VALUES (?,?)
     ON CONFLICT(key) DO UPDATE SET value=excluded.value`,
    `schedule_completed_${id}`,
    today,
  );
  return getMaintenanceScheduleById(db, id);
}

export type ScheduleSummary = {
  totalCount: number;
  dueSoonCount: number;
  overdueCount: number;
  /** Schedules serviceable in the current calendar month, by last_service_date. */
  completedThisMonthCount: number;
};

export async function summarizeMaintenanceSchedules(
  db: SQLiteDatabase,
  vehicleId: number | null = null,
  today = todayISO(),
): Promise<ScheduleSummary> {
  const evaluated = await evaluateSchedules(db, vehicleId, today);
  const monthPrefix = today.slice(0, 7);

  return {
    totalCount: evaluated.length,
    dueSoonCount: evaluated.filter((s) => s.effectiveStatus === 'due_soon')
      .length,
    overdueCount: evaluated.filter((s) => s.effectiveStatus === 'overdue')
      .length,
    completedThisMonthCount: evaluated.filter(
      (s) => s.lastServiceDate?.startsWith(monthPrefix) ?? false,
    ).length,
  };
}
