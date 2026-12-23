import type { QueryDateBounds } from '@/db/query-options';
import type { SQLiteDatabase } from 'expo-sqlite';

import { syncVehicleOdometer } from '@/db/vehicles';

export type Income = {
  id: number;
  vehicleId: number;
  date: string;
  time: string | null;
  source: string;
  description: string | null;
  amount: number;
  routeId: number | null;
  driverId: number | null;
  odometer: number | null;
  paymentMethod: string | null;
  notes: string | null;
  attachments?: string | null;
  createdAt: string;
};

export type IncomeInput = {
  vehicleId: number;
  date: string;
  time?: string | null;
  source: string;
  description?: string | null;
  amount: number;
  routeId?: number | null;
  driverId?: number | null;
  odometer?: number | null;
  paymentMethod?: string | null;
  notes?: string | null;
  attachments?: string | null;
};

type IncomeRow = {
  id: number;
  vehicle_id: number;
  date: string;
  time: string | null;
  source: string | null;
  description: string | null;
  amount: number | null;
  route_id: number | null;
  driver_id: number | null;
  odometer: number | null;
  payment_method: string | null;
  notes: string | null;
  attachments?: string | null;
  created_at: string;
};

function mapIncome(row: IncomeRow): Income {
  return {
    id: row.id,
    vehicleId: row.vehicle_id,
    date: row.date,
    time: row.time,
    source: row.source ?? 'Other',
    description: row.description,
    amount: row.amount ?? 0,
    routeId: row.route_id,
    driverId: row.driver_id,
    odometer: row.odometer,
    paymentMethod: row.payment_method,
    notes: row.notes,
    attachments: row.attachments ?? null,
    createdAt: row.created_at,
  };
}

export async function getIncomes(
  db: SQLiteDatabase,
  vehicleId: number | null,
  bounds: QueryDateBounds | null = null,
): Promise<Income[]> {
  const rows = await db.getAllAsync<IncomeRow>(
    'SELECT * FROM incomes WHERE (? IS NULL OR vehicle_id = ?) AND (? IS NULL OR date BETWEEN ? AND ?) ORDER BY date DESC, id DESC',
    vehicleId,
    vehicleId,
    bounds?.from ?? null,
    bounds?.from ?? null,
    bounds?.to ?? null,
  );
  return rows.map(mapIncome);
}

export async function getIncomeById(
  db: SQLiteDatabase,
  id: number,
): Promise<Income | null> {
  const row = await db.getFirstAsync<IncomeRow>(
    'SELECT * FROM incomes WHERE id = ?',
    id,
  );
  return row ? mapIncome(row) : null;
}

export async function getIncomesByRoute(
  db: SQLiteDatabase,
  routeId: number,
): Promise<Income[]> {
  const rows = await db.getAllAsync<IncomeRow>(
    'SELECT * FROM incomes WHERE route_id = ? ORDER BY date DESC, id DESC',
    routeId,
  );
  return rows.map(mapIncome);
}

export async function createIncome(
  db: SQLiteDatabase,
  input: IncomeInput,
): Promise<Income | null> {
  const result = await db.runAsync(
    `INSERT INTO incomes
       (vehicle_id, date, time, source, description, amount, route_id, driver_id, odometer, payment_method, notes, attachments)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    input.vehicleId,
    input.date,
    input.time ?? null,
    input.source.trim() === '' ? 'Other' : input.source.trim(),
    input.description?.trim() || null,
    input.amount,
    input.routeId ?? null,
    input.driverId ?? null,
    input.odometer ?? null,
    input.paymentMethod?.trim() || null,
    input.notes?.trim() || null,
    input.attachments ?? null,
  );
  if (input.odometer != null) {
    await syncVehicleOdometer(db, input.vehicleId);
  }
  return getIncomeById(db, result.lastInsertRowId);
}

export async function updateIncome(
  db: SQLiteDatabase,
  id: number,
  input: IncomeInput,
): Promise<Income | null> {
  const current = await getIncomeById(db, id);
  if (!current) {
    return null;
  }
  await db.runAsync(
    `UPDATE incomes
     SET vehicle_id = ?, date = ?, time = ?, source = ?, description = ?, amount = ?, route_id = ?,
         driver_id = ?, odometer = ?, payment_method = ?, notes = ?, attachments = ?
     WHERE id = ?`,
    input.vehicleId,
    input.date,
    input.time ?? null,
    input.source.trim() === '' ? 'Other' : input.source.trim(),
    input.description?.trim() || null,
    input.amount,
    input.routeId ?? null,
    input.driverId ?? null,
    input.odometer ?? null,
    input.paymentMethod?.trim() || null,
    input.notes?.trim() || null,
    input.attachments ?? null,
    id,
  );
  await syncVehicleOdometer(db, input.vehicleId);
  return getIncomeById(db, id);
}

export async function deleteIncome(
  db: SQLiteDatabase,
  id: number,
): Promise<void> {
  const income = await getIncomeById(db, id);
  await db.runAsync('DELETE FROM incomes WHERE id = ?', id);
  if (income) {
    await syncVehicleOdometer(db, income.vehicleId);
  }
}

export type IncomeTotals = {
  total: number;
  count: number;
  perTrip: number | null;
  bySource: { source: string; total: number }[];
  byDriver: { driverId: number; total: number; count: number }[];
};

export function summarizeIncomes(incomes: Income[]): IncomeTotals {
  const total = incomes.reduce((sum, income) => sum + income.amount, 0);
  const sourceMap = new Map<string, number>();
  const driverMap = new Map<number, { total: number; count: number }>();
  for (const income of incomes) {
    sourceMap.set(
      income.source,
      (sourceMap.get(income.source) ?? 0) + income.amount,
    );
    if (income.driverId != null) {
      const entry = driverMap.get(income.driverId) ?? { total: 0, count: 0 };
      entry.total += income.amount;
      entry.count += 1;
      driverMap.set(income.driverId, entry);
    }
  }
  const trips = incomes.filter((income) => income.routeId != null);
  return {
    total,
    count: incomes.length,
    perTrip: trips.length > 0 ? total / trips.length : null,
    bySource: [...sourceMap.entries()]
      .map(([source, value]) => ({ source, total: value }))
      .sort((a, b) => b.total - a.total),
    byDriver: [...driverMap.entries()]
      .map(([driverId, entry]) => ({
        driverId,
        total: entry.total,
        count: entry.count,
      }))
      .sort((a, b) => b.total - a.total),
  };
}
