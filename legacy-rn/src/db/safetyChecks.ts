import { getVehicleById, isDieselFuel } from '@/db/vehicles';
import type { SQLiteDatabase } from 'expo-sqlite';
import {
  createReminder,
  deleteReminder,
  getReminderById,
  updateReminder,
} from '@/db/reminders';
import { todayISO } from '@/utils/date';

export const SAFETY_CHECKS = [
  {
    kind: 'adblue',
    logs: 3,
    days: 30,
    title: 'AdBlue level check',
    category: 'AdBlue',
    description:
      'Check the AdBlue/DEF level or remaining range on the dashboard. Follow the vehicle manual and refill when indicated. Respond promptly to low-level warnings.',
  },
  {
    kind: 'tires',
    logs: 3,
    days: 30,
    title: 'Tire pressure check',
    category: 'Tires',
    description:
      'Check cold tire pressure, including the spare, using the door-placard pressure. Inspect for visible damage. Check before long trips too.',
  },
  {
    kind: 'washer',
    logs: 3,
    days: 30,
    title: 'Windshield washer fluid check',
    category: 'Fluids',
    description:
      'Check the washer reservoir and spray operation. Refill with suitable windshield washer fluid for the climate.',
  },
  {
    kind: 'brakes',
    logs: 10,
    days: 180,
    title: 'Brake pad inspection',
    category: 'Brakes',
    description:
      'Suggested inspection prompt, not a replacement interval. Follow your vehicle maintenance manual. Arrange an earlier inspection if braking performance changes or a brake warning appears.',
  },
] as const;
export type SafetyKind = (typeof SAFETY_CHECKS)[number]['kind'];
const LOG_TABLES = [
  'fuel_logs',
  'expenses',
  'maintenance_records',
  'readings',
  'routes',
  'incomes',
  'checklist_runs',
] as const;
type Cursor = Record<string, number>;
export type SafetyCheckPlan = {
  id: number;
  vehicleId: number;
  kind: SafetyKind;
  logInterval: number;
  dayInterval: number;
  lastCheckedAt: string;
  cursor: Cursor;
  reminderId: number | null;
  enabled: boolean;
  logsSinceCheck: number;
  due: boolean;
  dueDate: string;
};
type Row = {
  id: number;
  vehicle_id: number;
  kind: SafetyKind;
  log_interval: number;
  day_interval: number;
  last_checked_at: string;
  log_cursor: string;
  reminder_id: number | null;
  enabled: number;
};
export function safetyDueDate(from: string, days: number) {
  const date = new Date(`${from}T12:00:00`);
  date.setDate(date.getDate() + days);
  return `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, '0')}-${String(date.getDate()).padStart(2, '0')}`;
}
async function logIds(db: SQLiteDatabase, vehicleId: number) {
  return Object.fromEntries(
    await Promise.all(
      LOG_TABLES.map(
        async (table) =>
          [
            table,
            await db.getAllAsync<{ id: number }>(
              `SELECT id FROM ${table} WHERE vehicle_id = ?`,
              vehicleId,
            ),
          ] as const,
      ),
    ),
  );
}
function cursorFrom(ids: Awaited<ReturnType<typeof logIds>>): Cursor {
  return Object.fromEntries(
    LOG_TABLES.map((table) => [
      table,
      ids[table].reduce((max, row) => Math.max(max, row.id), 0),
    ]),
  );
}
async function syncSafetyChecksImpl(
  db: SQLiteDatabase,
  vehicleId: number,
  today = todayISO(),
): Promise<SafetyCheckPlan[]> {
  const vehicle = await getVehicleById(db, vehicleId);
  const adblueAvailable =
    !!vehicle?.hasAdblue && isDieselFuel(vehicle.fuelType);
  if (!adblueAvailable) {
    const old = await db.getFirstAsync<Row>(
      "SELECT * FROM safety_check_plans WHERE vehicle_id = ? AND kind = 'adblue'",
      vehicleId,
    );
    if (old?.reminder_id != null) await deleteReminder(db, old.reminder_id);
    await db.runAsync(
      "DELETE FROM safety_check_plans WHERE vehicle_id = ? AND kind = 'adblue'",
      vehicleId,
    );
  }
  const ids = await logIds(db, vehicleId);
  const initialCursor = JSON.stringify(cursorFrom(ids));
  for (const rule of SAFETY_CHECKS) {
    if (rule.kind === 'adblue' && !adblueAvailable) continue;
    await db.runAsync(
      `INSERT OR IGNORE INTO safety_check_plans (vehicle_id, kind, log_interval, day_interval, last_checked_at, log_cursor) VALUES (?, ?, ?, ?, ?, ?)`,
      vehicleId,
      rule.kind,
      rule.logs,
      rule.days,
      today,
      initialCursor,
    );
  }
  const rows = await db.getAllAsync<Row>(
    'SELECT * FROM safety_check_plans WHERE vehicle_id = ? ORDER BY id',
    vehicleId,
  );
  const plans: SafetyCheckPlan[] = [];
  for (const row of rows) {
    const rule = SAFETY_CHECKS.find((rule) => rule.kind === row.kind);
    if (!rule) continue;
    let cursor: Cursor;
    try {
      const parsed: unknown = JSON.parse(row.log_cursor);
      cursor =
        parsed != null && typeof parsed === 'object' && !Array.isArray(parsed)
          ? Object.fromEntries(
              LOG_TABLES.map((table) => [
                table,
                Number((parsed as Cursor)[table]) || 0,
              ]),
            )
          : cursorFrom(ids);
    } catch {
      cursor = cursorFrom(ids);
    }
    const count = LOG_TABLES.reduce(
      (sum, table) =>
        sum + ids[table].filter((log) => log.id > (cursor[table] ?? 0)).length,
      0,
    );
    const dueDate = safetyDueDate(row.last_checked_at, row.day_interval);
    const due = count >= row.log_interval || today >= dueDate;
    let reminderId = row.reminder_id;
    if (row.enabled) {
      const reminder =
        reminderId != null ? await getReminderById(db, reminderId) : null;
      if (!reminder) {
        const created = await createReminder(db, {
          vehicleId,
          title: rule.title,
          kind: 'maintenance',
          category: rule.category,
          description: rule.description,
          dueDate: due ? today : dueDate,
        });
        reminderId = created?.id ?? null;
        await db.runAsync(
          'UPDATE safety_check_plans SET reminder_id = ? WHERE id = ?',
          reminderId,
          row.id,
        );
      } else if (
        due &&
        (reminder.dueDate == null || reminder.dueDate > today)
      ) {
        await updateReminder(db, reminder.id, {
          dueDate: today,
          status: 'pending',
        });
      }
    }
    plans.push({
      id: row.id,
      vehicleId,
      kind: row.kind,
      logInterval: row.log_interval,
      dayInterval: row.day_interval,
      lastCheckedAt: row.last_checked_at,
      cursor,
      reminderId,
      enabled: !!row.enabled,
      logsSinceCheck: count,
      due,
      dueDate,
    });
  }
  return plans;
}
/** Called inside the log/completion transaction; a failed save cannot reset a check. */
export async function completeSafetyCheck(
  db: SQLiteDatabase,
  reminderId: number,
  today = todayISO(),
): Promise<void> {
  const row = await db.getFirstAsync<Row>(
    'SELECT * FROM safety_check_plans WHERE reminder_id = ? AND enabled = 1',
    reminderId,
  );
  if (!row) return;
  const cursor = cursorFrom(await logIds(db, row.vehicle_id));
  await db.runAsync(
    "UPDATE safety_check_plans SET log_cursor = ?, last_checked_at = ?, updated_at = datetime('now') WHERE id = ?",
    JSON.stringify(cursor),
    today,
    row.id,
  );
  await updateReminder(db, reminderId, {
    dueDate: safetyDueDate(today, row.day_interval),
    status: 'pending',
  });
}
export async function configureSafetyCheck(
  db: SQLiteDatabase,
  id: number,
  logs: number,
  days: number,
) {
  if (
    !Number.isInteger(logs) ||
    logs < 1 ||
    logs > 100 ||
    !Number.isInteger(days) ||
    days < 1 ||
    days > 365
  )
    throw new Error('Invalid check interval');
  const row = await db.getFirstAsync<Row>(
    'SELECT * FROM safety_check_plans WHERE id = ?',
    id,
  );
  if (!row) return;
  await db.runAsync(
    'UPDATE safety_check_plans SET log_interval = ?, day_interval = ?, enabled = 1 WHERE id = ?',
    logs,
    days,
    id,
  );
  if (row.reminder_id != null)
    await updateReminder(db, row.reminder_id, {
      dueDate: safetyDueDate(row.last_checked_at, days),
      status: 'pending',
    });
}

const pendingSyncs = new WeakMap<
  SQLiteDatabase,
  Map<number, Promise<SafetyCheckPlan[]>>
>();
export function syncSafetyChecks(
  db: SQLiteDatabase,
  vehicleId: number,
  today = todayISO(),
): Promise<SafetyCheckPlan[]> {
  let pending = pendingSyncs.get(db);
  if (!pending) {
    pending = new Map();
    pendingSyncs.set(db, pending);
  }
  const running = pending.get(vehicleId);
  if (running) return running;
  const task = syncSafetyChecksImpl(db, vehicleId, today).finally(() =>
    pending!.delete(vehicleId),
  );
  pending.set(vehicleId, task);
  return task;
}

export async function isSafetyCheckReminder(
  db: SQLiteDatabase,
  reminderId: number,
): Promise<boolean> {
  return (
    (await db.getFirstAsync<{ id: number }>(
      'SELECT id FROM safety_check_plans WHERE reminder_id = ? AND enabled = 1',
      reminderId,
    )) != null
  );
}

export async function pauseSafetyCheck(db: SQLiteDatabase, id: number) {
  const row = await db.getFirstAsync<Row>(
    'SELECT * FROM safety_check_plans WHERE id = ?',
    id,
  );
  if (!row) return;
  if (row.reminder_id != null) await deleteReminder(db, row.reminder_id);
  else
    await db.runAsync(
      'UPDATE safety_check_plans SET enabled = 0 WHERE id = ?',
      id,
    );
}

/** Snoozes survive restarts without generating activity records. */
export async function snoozeSafetyPrompt(
  db: SQLiteDatabase,
  planId: number,
  now = Date.now(),
) {
  await db.runAsync(
    `INSERT INTO app_settings (key, value) VALUES (?, ?)
     ON CONFLICT(key) DO UPDATE SET value = excluded.value`,
    `safety_snooze_${planId}`,
    String(now + 86400000),
  );
}
export async function dueSafetyPrompt(
  db: SQLiteDatabase,
  vehicleId: number,
  now = Date.now(),
) {
  const plans = await syncSafetyChecks(db, vehicleId);
  for (const plan of plans.filter((plan) => plan.enabled && plan.due)) {
    const snooze = await db.getFirstAsync<{ value: string }>(
      'SELECT value FROM app_settings WHERE key = ?',
      `safety_snooze_${plan.id}`,
    );
    if (!snooze || Number(snooze.value) <= now) return plan;
  }
  return null;
}
