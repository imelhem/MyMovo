import type { SQLiteDatabase } from 'expo-sqlite';

import { syncVehicleOdometer } from '@/db/vehicles';

export type FuelLog = {
  id: number;
  vehicleId: number;
  date: string;
  time: string | null;
  odometer: number | null;
  fuelType: string | null;
  liters: number;
  cost: number;
  pricePerLiter: number | null;
  fullTank: boolean;
  station: string | null;
  notes: string | null;
  createdAt: string;
};

export type FuelLogInput = {
  vehicleId: number;
  date: string;
  time?: string | null;
  odometer: number | null;
  fuelType?: string | null;
  liters: number;
  cost: number;
  pricePerLiter: number | null;
  fullTank: boolean;
  station: string | null;
  notes?: string | null;
};

type FuelLogRow = {
  id: number;
  vehicle_id: number;
  date: string;
  time: string | null;
  odometer: number | null;
  fuel_type: string | null;
  liters: number;
  cost: number;
  price_per_liter: number | null;
  full_tank: number;
  station: string | null;
  notes: string | null;
  created_at: string;
};

function mapFuelLog(row: FuelLogRow): FuelLog {
  return {
    id: row.id,
    vehicleId: row.vehicle_id,
    date: row.date,
    time: row.time,
    odometer: row.odometer,
    fuelType: row.fuel_type,
    liters: row.liters,
    cost: row.cost,
    pricePerLiter: row.price_per_liter,
    fullTank: row.full_tank === 1,
    station: row.station,
    notes: row.notes,
    createdAt: row.created_at,
  };
}

export async function getFuelLogs(
  db: SQLiteDatabase,
  vehicleId: number,
): Promise<FuelLog[]> {
  const rows = await db.getAllAsync<FuelLogRow>(
    `SELECT * FROM fuel_logs
     WHERE vehicle_id = ?
     ORDER BY date DESC, id DESC`,
    vehicleId,
  );
  return rows.map(mapFuelLog);
}

export async function getFuelLogById(
  db: SQLiteDatabase,
  id: number,
): Promise<FuelLog | null> {
  const row = await db.getFirstAsync<FuelLogRow>(
    'SELECT * FROM fuel_logs WHERE id = ?',
    id,
  );
  return row ? mapFuelLog(row) : null;
}

export async function getLatestOdometer(
  db: SQLiteDatabase,
  vehicleId: number,
  excludeId?: number,
): Promise<number | null> {
  const state = await db.getFirstAsync<{ latest: number | null }>(
    `SELECT MAX(odometer) AS latest FROM fuel_logs
     WHERE vehicle_id = ? AND odometer IS NOT NULL AND id != ?
     GROUP BY vehicle_id`,
    vehicleId,
    excludeId ?? -1,
  );
  return state?.latest ?? null;
}

export async function getLatestFuelLog(
  db: SQLiteDatabase,
  vehicleId: number,
  excludeId?: number,
): Promise<Pick<FuelLog, 'date' | 'odometer' | 'pricePerLiter'> | null> {
  const row = await db.getFirstAsync<FuelLogRow>(
    `SELECT * FROM fuel_logs
     WHERE vehicle_id = ? AND id != ?
     ORDER BY date DESC, id DESC
     LIMIT 1`,
    vehicleId,
    excludeId ?? -1,
  );
  if (!row) {
    return null;
  }
  return { date: row.date, odometer: row.odometer, pricePerLiter: row.price_per_liter };
}

export type FuelLogNeighbor = {
  id: number;
  date: string;
  time: string | null;
  odometer: number | null;
};

export type FuelLogNeighbors = {
  prev: FuelLogNeighbor | null;
  next: FuelLogNeighbor | null;
  clash: FuelLogNeighbor | null;
};

function normalizeTimeKey(time: string | null | undefined): string {
  return time != null && /^\d{2}:\d{2}$/.test(time.trim())
    ? time.trim()
    : '00:00';
}

function mapNeighbor(row: FuelLogRow): FuelLogNeighbor {
  return { id: row.id, date: row.date, time: row.time, odometer: row.odometer };
}

/**
 * Records immediately before/after a (date, time) position for a vehicle,
 * plus any *other* record sitting exactly on that position. Used when editing
 * so the odometer is checked against its real neighbours instead of the
 * newest record in the table.
 */
export async function getFuelLogNeighbors(
  db: SQLiteDatabase,
  vehicleId: number,
  date: string,
  time: string | null | undefined,
  excludeId?: number,
): Promise<FuelLogNeighbors> {
  const key = normalizeTimeKey(time);
  const excluded = excludeId ?? -1;
  const [prev, next, clash] = await Promise.all([
    db.getFirstAsync<FuelLogRow>(
      `SELECT * FROM fuel_logs
       WHERE vehicle_id = ? AND id != ?
         AND (date < ? OR (date = ? AND COALESCE(time, '00:00') < ?))
       ORDER BY date DESC, COALESCE(time, '00:00') DESC, id DESC
       LIMIT 1`,
      vehicleId,
      excluded,
      date,
      date,
      key,
    ),
    db.getFirstAsync<FuelLogRow>(
      `SELECT * FROM fuel_logs
       WHERE vehicle_id = ? AND id != ?
         AND (date > ? OR (date = ? AND COALESCE(time, '00:00') > ?))
       ORDER BY date ASC, COALESCE(time, '00:00') ASC, id ASC
       LIMIT 1`,
      vehicleId,
      excluded,
      date,
      date,
      key,
    ),
    db.getFirstAsync<FuelLogRow>(
      `SELECT * FROM fuel_logs
       WHERE vehicle_id = ? AND id != ?
         AND date = ? AND COALESCE(time, '00:00') = ?
       LIMIT 1`,
      vehicleId,
      excluded,
      date,
      key,
    ),
  ]);
  return {
    prev: prev ? mapNeighbor(prev) : null,
    next: next ? mapNeighbor(next) : null,
    clash: clash ? mapNeighbor(clash) : null,
  };
}

export async function createFuelLog(
  db: SQLiteDatabase,
  input: FuelLogInput,
): Promise<FuelLog | null> {
  const result = await db.runAsync(
    `INSERT INTO fuel_logs
       (vehicle_id, date, time, odometer, fuel_type, liters, cost, price_per_liter, full_tank, station, notes)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    input.vehicleId,
    input.date,
    input.time ?? null,
    input.odometer,
    input.fuelType ?? null,
    input.liters,
    input.cost,
    input.pricePerLiter,
    input.fullTank ? 1 : 0,
    input.station,
    input.notes ?? null,
  );
  await syncVehicleOdometer(db, input.vehicleId);
  return getFuelLogById(db, result.lastInsertRowId);
}

export async function updateFuelLog(
  db: SQLiteDatabase,
  id: number,
  input: FuelLogInput,
): Promise<FuelLog | null> {
  await db.runAsync(
    `UPDATE fuel_logs
     SET date = ?, time = ?, odometer = ?, fuel_type = ?, liters = ?, cost = ?, price_per_liter = ?,
         full_tank = ?, station = ?, notes = ?
     WHERE id = ?`,
    input.date,
    input.time ?? null,
    input.odometer,
    input.fuelType ?? null,
    input.liters,
    input.cost,
    input.pricePerLiter,
    input.fullTank ? 1 : 0,
    input.station,
    input.notes ?? null,
    id,
  );
  await syncVehicleOdometer(db, input.vehicleId);
  return getFuelLogById(db, id);
}

export async function deleteFuelLog(
  db: SQLiteDatabase,
  id: number,
): Promise<void> {
  const log = await getFuelLogById(db, id);
  await db.runAsync('DELETE FROM fuel_logs WHERE id = ?', id);
  if (log) {
    await syncVehicleOdometer(db, log.vehicleId);
  }
}
