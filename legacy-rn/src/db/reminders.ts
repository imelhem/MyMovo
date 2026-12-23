import type { SQLiteDatabase } from 'expo-sqlite';

import { createExpense } from '@/db/expenses';
import { createMaintenance } from '@/db/maintenance';
import type { Vehicle } from '@/db/vehicles';

export type ReminderKind = 'maintenance' | 'expense';

export type PeriodUnit = 'day' | 'week' | 'month';

export type Reminder = {
  id: number;
  vehicleId: number;
  title: string;
  description: string | null;
  attachments?: string | null;
  kind: ReminderKind | null;
  category: string | null;
  dueDate: string | null;
  time: string | null;
  dueOdometer: number | null;
  frequencyType: 'none' | 'days' | 'km' | 'hours' | null;
  frequencyValue: number | null;
  periodUnit: PeriodUnit | null;
  periodValue: number | null;
  repeatCount: number | null;
  completedCount: number;
  status: 'pending' | 'done' | 'overdue';
  notified: boolean;
  lastCompletedAt: string | null;
  createdAt: string;
};

export type ReminderInput = {
  vehicleId: number;
  title: string;
  description?: string | null;
  attachments?: string | null;
  kind?: ReminderKind | null;
  category?: string | null;
  dueDate?: string | null;
  time?: string | null;
  dueOdometer?: number | null;
  frequencyType?: 'none' | 'days' | 'km' | 'hours' | null;
  frequencyValue?: number | null;
  periodUnit?: PeriodUnit | null;
  periodValue?: number | null;
  repeatCount?: number | null;
  status?: 'pending' | 'done' | 'overdue';
};

type ReminderRow = {
  id: number;
  vehicle_id: number;
  title: string;
  description: string | null;
  attachments?: string | null;
  kind: string | null;
  category: string | null;
  due_date: string | null;
  time: string | null;
  due_odometer: number | null;
  frequency_type: string | null;
  frequency_value: number | null;
  period_unit: string | null;
  period_value: number | null;
  repeat_count: number | null;
  completed_count: number | null;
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
    attachments: row.attachments ?? null,
    kind: (row.kind as ReminderKind) || null,
    category: row.category,
    dueDate: row.due_date,
    time: row.time,
    dueOdometer: row.due_odometer,
    frequencyType: (row.frequency_type as Reminder['frequencyType']) || null,
    frequencyValue: row.frequency_value,
    periodUnit: (row.period_unit as PeriodUnit) || null,
    periodValue: row.period_value,
    repeatCount: row.repeat_count,
    completedCount: row.completed_count ?? 0,
    status: (row.status as Reminder['status']) || 'pending',
    notified: row.notified === 1,
    lastCompletedAt: row.last_completed_at,
    createdAt: row.created_at,
  };
}

export async function getReminders(
  db: SQLiteDatabase,
  vehicleId: number | null,
): Promise<Reminder[]> {
  const rows = await db.getAllAsync<ReminderRow>(
    `SELECT * FROM reminders
     WHERE (? IS NULL OR vehicle_id = ?)
       AND id NOT IN (SELECT reminder_id FROM safety_check_plans WHERE reminder_id IS NOT NULL)
     ORDER BY
       CASE status WHEN 'pending' THEN 0 WHEN 'overdue' THEN 1 ELSE 2 END,
       COALESCE(due_date, '9999-12-31'),
       COALESCE(due_odometer, 2147483647) ASC,
       id DESC`,
    vehicleId,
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
       AND id NOT IN (SELECT reminder_id FROM safety_check_plans WHERE reminder_id IS NOT NULL)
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
       (vehicle_id, title, description, kind, category, due_date, time, due_odometer, frequency_type, frequency_value, period_unit, period_value, repeat_count, completed_count, status, notified, attachments)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 0, ?, 0, ?)`,
    input.vehicleId,
    input.title.trim(),
    input.description?.trim() || null,
    input.kind ?? null,
    input.category?.trim() || null,
    input.dueDate?.trim() || null,
    input.time ?? null,
    input.dueOdometer ?? null,
    input.frequencyType || null,
    input.frequencyValue ?? null,
    input.periodUnit ?? null,
    input.periodValue ?? null,
    input.repeatCount ?? null,
    input.status || 'pending',
    input.attachments ?? null,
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
       vehicle_id = ?, title = ?, description = ?, kind = ?, category = ?, due_date = ?, time = ?, due_odometer = ?,
       frequency_type = ?, frequency_value = ?, period_unit = ?, period_value = ?,
       repeat_count = ?, status = ?, notified = ?, attachments = ?
     WHERE id = ?`,
    input.vehicleId ?? current.vehicleId,
    input.title?.trim() ?? current.title,
    input.description !== undefined
      ? input.description?.trim() || null
      : current.description,
    input.kind !== undefined ? input.kind : current.kind,
    input.category !== undefined
      ? input.category?.trim() || null
      : current.category,
    input.dueDate !== undefined
      ? input.dueDate?.trim() || null
      : current.dueDate,
    input.time !== undefined ? (input.time ?? null) : current.time,
    input.dueOdometer !== undefined
      ? (input.dueOdometer ?? null)
      : current.dueOdometer,
    input.frequencyType !== undefined
      ? input.frequencyType || null
      : current.frequencyType,
    input.frequencyValue !== undefined
      ? (input.frequencyValue ?? null)
      : current.frequencyValue,
    input.periodUnit !== undefined ? input.periodUnit : current.periodUnit,
    input.periodValue !== undefined
      ? (input.periodValue ?? null)
      : current.periodValue,
    input.repeatCount !== undefined
      ? (input.repeatCount ?? null)
      : current.repeatCount,
    input.status ?? current.status,
    input.status === 'pending' ? 0 : current.notified ? 1 : 0,
    input.attachments !== undefined
      ? input.attachments
      : (current.attachments ?? null),
    id,
  );
  return getReminderById(db, id);
}

export async function deleteReminder(
  db: SQLiteDatabase,
  id: number,
): Promise<void> {
  await db.runAsync(
    'UPDATE safety_check_plans SET enabled = 0 WHERE reminder_id = ?',
    id,
  );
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
    attachments?: string | null;
    partsCost?: number | null;
    laborCost?: number | null;
  } = {},
): Promise<Reminder | null> {
  const current = await getReminderById(db, id);
  if (!current || current.status === 'done') {
    return current;
  }

  if (serviceType) {
    if (current.kind === 'expense') {
      await createExpense(db, {
        vehicleId: current.vehicleId,
        date: new Date().toISOString().slice(0, 10),
        title: current.title,
        category: serviceType,
        categories: [serviceType],
        items: [{ category: serviceType, amount: 0 }],
        description: description ?? current.description,
        amount: 0,
        odometer: odometer ?? current.dueOdometer,
        notes: null,
      });
    } else {
      await createMaintenance(db, {
        vehicleId: current.vehicleId,
        date: new Date().toISOString().slice(0, 10),
        serviceType,
        description: description ?? current.title,
        partsCost: partsCost ?? 0,
        laborCost: laborCost ?? 0,
        cost: (partsCost ?? 0) + (laborCost ?? 0),
        odometer: odometer ?? current.dueOdometer,
      });
    }
  }

  const now = new Date();
  const completedCount = (current.completedCount ?? 0) + 1;
  let nextDueDate = current.dueDate;
  let nextDueOdometer = current.dueOdometer;
  let nextStatus: Reminder['status'] = 'done';

  const repeatsLeft =
    current.repeatCount == null || current.repeatCount <= 0
      ? true
      : completedCount < current.repeatCount;

  if (
    repeatsLeft &&
    current.frequencyType &&
    current.frequencyValue &&
    current.frequencyValue > 0
  ) {
    if (current.frequencyType === 'days') {
      const base = current.dueDate ? new Date(current.dueDate) : now;
      const advanced = new Date(
        base.getTime() + current.frequencyValue * 24 * 60 * 60 * 1000,
      );
      nextDueDate = advanced.toISOString().slice(0, 10);
      nextStatus = 'pending';
    } else if (
      current.frequencyType === 'km' ||
      current.frequencyType === 'hours'
    ) {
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
       completed_count = ?,
       last_completed_at = ?
     WHERE id = ?`,
    nextDueDate,
    nextDueOdometer,
    nextStatus,
    completedCount,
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

export type ReminderTemplate = {
  id: number;
  name: string;
  kind: ReminderKind;
  category: string | null;
  description: string | null;
  attachments?: string | null;
  dueMode: 'odometer' | 'date';
  dueOdometer: number | null;
  time: string | null;
  frequencyType: 'days' | 'km' | 'hours' | null;
  frequencyValue: number | null;
  periodUnit: PeriodUnit | null;
  periodValue: number | null;
  repeatCount: number | null;
  isDefault: boolean;
  createdAt: string;
  updatedAt: string;
};

function mapReminderTemplateRow(row: any): ReminderTemplate {
  return {
    id: row.id,
    name: row.name,
    kind: row.kind,
    category: row.category ?? null,
    description: row.description ?? null,
    dueMode: row.due_mode,
    dueOdometer: row.due_odometer ?? null,
    time: row.time ?? null,
    frequencyType: row.frequency_type ?? null,
    frequencyValue: row.frequency_value ?? null,
    periodUnit: row.period_unit ?? null,
    periodValue: row.period_value ?? null,
    repeatCount: row.repeat_count ?? null,
    isDefault: !!row.is_default,
    createdAt: row.created_at,
    updatedAt: row.updated_at,
  };
}

export async function getReminderTemplates(
  db: SQLiteDatabase,
): Promise<ReminderTemplate[]> {
  const result = await db.getAllAsync<unknown>(
    'SELECT * FROM reminder_templates ORDER BY is_default DESC, name ASC',
  );
  return result.map(mapReminderTemplateRow);
}
