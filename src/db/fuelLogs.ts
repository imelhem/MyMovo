import type { SQLiteDatabase } from 'expo-sqlite';

import { syncVehicleOdometer } from '@/db/vehicles';

export type FuelLog = {
  id: number;
  vehicleId: number;
  date: string;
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

export async function createFuelLog(
  db: SQLiteDatabase,
  input: FuelLogInput,
): Promise<FuelLog | null> {
  const result = await db.runAsync(
    `INSERT INTO fuel_logs
       (vehicle_id, date, odometer, fuel_type, liters, cost, price_per_liter, full_tank, station, notes)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    input.vehicleId,
    input.date,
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
     SET date = ?, odometer = ?, fuel_type = ?, liters = ?, cost = ?, price_per_liter = ?,
         full_tank = ?, station = ?, notes = ?
     WHERE id = ?`,
    input.date,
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
