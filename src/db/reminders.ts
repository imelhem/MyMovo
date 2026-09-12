import type { SQLiteDatabase } from 'expo-sqlite';

import { createMaintenance } from '@/db/maintenance';
import type { Vehicle } from '@/db/vehicles';

export type Reminder = {
  id: number;
  vehicleId: number;
  title: string;
  description: string | null;
  dueDate: string | null;
  dueOdometer: number | null;
  frequencyType: 'none' | 'days' | 'km' | null;
  frequencyValue: number | null;
  status: 'pending' | 'done' | 'overdue';
  notified: boolean;
  lastCompletedAt: string | null;
  createdAt: string;
};

export type ReminderInput = {
  vehicleId: number;
  title: string;
  description?: string | null;
  dueDate?: string | null;
  dueOdometer?: number | null;
  frequencyType?: 'none' | 'days' | 'km' | null;
  frequencyValue?: number | null;
  status?: 'pending' | 'done' | 'overdue';
};

type ReminderRow = {
  id: number;
  vehicle_id: number;
  title: string;
  description: string | null;
  due_date: string | null;
  due_odometer: number | null;
  frequency_type: string | null;
  frequency_value: number | null;
  status: string;
  notified: number;
  last_completed_at: string | null;
  created_at: string;
};

function mapReminder(row: ReminderRow): Reminder {
  return {
    id: row.id,
    vehicleId: row.vehicle_id,
    title: row.title,
    description: row.description,
    dueDate: row.due_date,
    dueOdometer: row.due_odometer,
    frequencyType: (row.frequency_type as Reminder['frequencyType']) || null,
    frequencyValue: row.frequency_value,
    status: (row.status as Reminder['status']) || 'pending',
    notified: row.notified === 1,
    lastCompletedAt: row.last_completed_at,
    createdAt: row.created_at,
  };
}

export async function getReminders(
  db: SQLiteDatabase,
  vehicleId: number,
): Promise<Reminder[]> {
  const rows = await db.getAllAsync<ReminderRow>(
    `SELECT * FROM reminders
     WHERE vehicle_id = ?
     ORDER BY
       CASE status WHEN 'pending' THEN 0 WHEN 'overdue' THEN 1 ELSE 2 END,
       COALESCE(due_date, '9999-12-31'),
       COALESCE(due_odometer, 2147483647) ASC,
       id DESC`,
    vehicleId,
  );
  return rows.map(mapReminder);
}

export async function getReminderById(
  db: SQLiteDatabase,
  id: number,
): Promise<Reminder | null> {
  const row = await db.getFirstAsync<ReminderRow>(
    'SELECT * FROM reminders WHERE id = ?',
    id,
  );
  return row ? mapReminder(row) : null;
}

export async function getActiveReminders(
  db: SQLiteDatabase,
  vehicleId: number,
): Promise<Reminder[]> {
  const rows = await db.getAllAsync<ReminderRow>(
    `SELECT * FROM reminders
     WHERE vehicle_id = ? AND status IN ('pending', 'overdue')
     ORDER BY
       CASE status WHEN 'pending' THEN 0 ELSE 1 END,
       COALESCE(due_date, '9999-12-31'),
       COALESCE(due_odometer, 2147483647) ASC,
       id DESC`,
    vehicleId,
  );
  return rows.map(mapReminder);
}

export async function createReminder(
  db: SQLiteDatabase,
  input: ReminderInput,
): Promise<Reminder | null> {
  const result = await db.runAsync(
    `INSERT INTO reminders
       (vehicle_id, title, description, due_date, due_odometer, frequency_type, frequency_value, status, notified)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, 0)`,
    input.vehicleId,
    input.title.trim(),
    input.description?.trim() || null,
    input.dueDate?.trim() || null,
    input.dueOdometer ?? null,
    input.frequencyType || null,
    input.frequencyValue ?? null,
    input.status || 'pending',
  );
  return getReminderById(db, result.lastInsertRowId);
}

export async function updateReminder(
  db: SQLiteDatabase,
  id: number,
  input: Partial<ReminderInput>,
): Promise<Reminder | null> {
  const current = await getReminderById(db, id);
  if (!current) {
    return null;
  }
  await db.runAsync(
    `UPDATE reminders SET
       title = ?, description = ?, due_date = ?, due_odometer = ?,
       frequency_type = ?, frequency_value = ?, status = ?, notified = ?
     WHERE id = ?`,
    input.title?.trim() ?? current.title,
    input.description !== undefined
      ? input.description?.trim() || null
      : current.description,
    input.dueDate !== undefined ? input.dueDate?.trim() || null : current.dueDate,
    input.dueOdometer !== undefined
      ? input.dueOdometer ?? null
      : current.dueOdometer,
    input.frequencyType !== undefined
      ? input.frequencyType || null
      : current.frequencyType,
    input.frequencyValue !== undefined
      ? input.frequencyValue ?? null
      : current.frequencyValue,
    input.status ?? current.status,
    input.status === 'pending' ? 0 : current.notified ? 1 : 0,
    id,
  );
  return getReminderById(db, id);
}

export async function deleteReminder(
  db: SQLiteDatabase,
  id: number,
): Promise<void> {
  await db.runAsync('DELETE FROM reminders WHERE id = ?', id);
}

export async function setReminderNotified(
  db: SQLiteDatabase,
  id: number,
  notified: boolean,
): Promise<void> {
  await db.runAsync(
    `UPDATE reminders SET notified = ?, status = CASE WHEN status = 'pending' THEN 'overdue' ELSE status END WHERE id = ?`,
    notified ? 1 : 0,
    id,
  );
}

/**
 * Marks a reminder as done. If the reminder has an odometer- or day-based
 * frequency, it advances to the next occurrence and resets the notified flag;
 * otherwise it is set to 'done'. Optionally records a maintenance entry that
 * captures the work performed.
 */
export async function completeReminder(
  db: SQLiteDatabase,
  id: number,
  {
    odometer,
    serviceType,
    description,
    partsCost,
    laborCost,
  }: {
    odometer?: number | null;
    serviceType?: string;
    description?: string | null;
    partsCost?: number | null;
    laborCost?: number | null;
  } = {},
): Promise<Reminder | null> {
  const current = await getReminderById(db, id);
  if (!current) {
    return null;
  }

  if (serviceType) {
    await createMaintenance(db, {
      vehicleId: current.vehicleId,
      date: new Date().toISOString().slice(0, 10),
      serviceType,
      description: description ?? current.title,
      partsCost: partsCost ?? 0,
      laborCost: laborCost ?? 0,
      odometer: odometer ?? current.dueOdometer,
    });
  }

  const now = new Date();
  let nextDueDate = current.dueDate;
  let nextDueOdometer = current.dueOdometer;
  let nextStatus: Reminder['status'] = 'done';

  if (current.frequencyType && current.frequencyValue && current.frequencyValue > 0) {
    if (current.frequencyType === 'days') {
      const base = current.dueDate ? new Date(current.dueDate) : now;
      const advanced = new Date(
        base.getTime() + current.frequencyValue * 24 * 60 * 60 * 1000,
      );
      nextDueDate = advanced.toISOString().slice(0, 10);
      nextStatus = 'pending';
    } else if (current.frequencyType === 'km') {
      nextDueOdometer =
        (current.dueOdometer ?? odometer ?? 0) + current.frequencyValue;
      nextStatus = 'pending';
    }
  }

  await db.runAsync(
    `UPDATE reminders SET
       due_date = ?,
       due_odometer = ?,
       status = ?,
       notified = 0,
       last_completed_at = ?
     WHERE id = ?`,
    nextDueDate,
    nextDueOdometer,
    nextStatus,
    now.toISOString(),
    id,
  );

  return getReminderById(db, id);
}

export { isReminderDue, isReminderWithinKm };

/**
 * A reminder is due (and triggers a notification) when its due date has
 * passed, or when the vehicle odometer is at or beyond the due odometer.
 */
function isReminderDue(
  reminder: Pick<Reminder, 'status' | 'dueDate' | 'dueOdometer'>,
  vehicleOdometer: number | null,
): boolean {
  if (reminder.status === 'done') {
    return false;
  }
  if (reminder.dueDate) {
    const today = new Date().toISOString().slice(0, 10);
    if (reminder.dueDate <= today) {
      return true;
    }
  }
  if (reminder.dueOdometer != null && vehicleOdometer != null) {
    if (vehicleOdometer >= reminder.dueOdometer) {
      return true;
    }
  }
  return false;
}

/**
 * True when a due-odometer reminder is within `withinKm` of the current
 * odometer (used for the "maintenance due soon" banner).
 */
function isReminderWithinKm(
  reminder: Pick<Reminder, 'status' | 'dueOdometer'>,
  vehicleOdometer: number | null,
  withinKm: number,
): boolean {
  if (reminder.status === 'done' || reminder.dueOdometer == null) {
    return false;
  }
  if (vehicleOdometer == null) {
    return true;
  }
  return reminder.dueOdometer - vehicleOdometer <= withinKm;
}

export function remindersDueForNotification(
  reminders: Reminder[],
  vehicle: Pick<Vehicle, 'odometer'>,
): Reminder[] {
  return reminders.filter((r) => isReminderDue(r, vehicle.odometer));
}
