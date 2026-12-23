import { withLogTransaction, LogNotFoundError } from '@/db/logTransaction';
import type { QueryDateBounds } from '@/db/query-options';
import type { SQLiteDatabase } from 'expo-sqlite';

import { syncVehicleOdometer } from '@/db/vehicles';

export type ChargingType = 'slow' | 'fast' | 'rapid' | 'ultra_rapid';

export type ChargingLocation = 'home' | 'public';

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
  attachments?: string | null;
  createdAt: string;
  // Electric charging fields
  chargingKwh: number | null;
  chargingSpeedKw: number | null;
  chargingDurationMin: number | null;
  chargingType: ChargingType | null;
  chargingStation: string | null;
  chargingNetwork: string | null;
  chargingCostPerKwh: number | null;
  chargingLocation: ChargingLocation | null;
  batteryCapacityKwh: number | null;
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
  attachments?: string | null;
  /**
   * Repair metadata. Optional so existing callers keep compiling, but every
   * write path MUST set them: without `conversion_version` a row is
   * indistinguishable from one written before the conversion fix.
   *
   * `fillUnitAtWrite` records which fill unit was in effect at write time,
   * because `fillUnit` is a global setting that can change at any time and the
   * repair multiplier depends on it. `FILL_FACTORS` may only change together
   * with a `conversionVersion` bump.
   */
  fillUnitAtWrite?: string | null;
  conversionVersion?: number | null;
  updatedAt?: string | null;
  // Electric charging fields
  chargingKwh?: number | null;
  chargingSpeedKw?: number | null;
  chargingDurationMin?: number | null;
  chargingType?: ChargingType | null;
  chargingStation?: string | null;
  chargingNetwork?: string | null;
  chargingCostPerKwh?: number | null;
  chargingLocation?: ChargingLocation | null;
  batteryCapacityKwh?: number | null;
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
  attachments?: string | null;
  created_at: string;
  charging_kwh: number | null;
  charging_speed_kw: number | null;
  charging_duration_min: number | null;
  charging_type: string | null;
  charging_station: string | null;
  charging_network: string | null;
  charging_cost_per_kwh: number | null;
  charging_location: string | null;
  battery_capacity_kwh: number | null;
};

function mapFuelLog(row: FuelLogRow): FuelLog {
  const chargingType: ChargingType | null =
    row.charging_type === 'slow' ||
    row.charging_type === 'fast' ||
    row.charging_type === 'rapid' ||
    row.charging_type === 'ultra_rapid'
      ? row.charging_type
      : null;
  const chargingLocation: ChargingLocation | null =
    row.charging_location === 'home' || row.charging_location === 'public'
      ? row.charging_location
      : null;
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
    attachments: row.attachments ?? null,
    createdAt: row.created_at,
    chargingKwh: row.charging_kwh,
    chargingSpeedKw: row.charging_speed_kw,
    chargingDurationMin: row.charging_duration_min,
    chargingType,
    chargingStation: row.charging_station,
    chargingNetwork: row.charging_network,
    chargingCostPerKwh: row.charging_cost_per_kwh,
    chargingLocation,
    batteryCapacityKwh: row.battery_capacity_kwh,
  };
}

/**
 * Fuel logs for one vehicle, or every vehicle when `vehicleId` is null.
 *
 * The Reports Center needs a genuine "All vehicles" scope, so the list getters
 * accept null rather than making callers fan out over the fleet. Passing a
 * number behaves exactly as before.
 */
export async function getFuelLogs(
  db: SQLiteDatabase,
  vehicleId: number | null,
  bounds: QueryDateBounds | null = null,
): Promise<FuelLog[]> {
  const rows = await db.getAllAsync<FuelLogRow>(
    `SELECT * FROM fuel_logs
     WHERE (? IS NULL OR vehicle_id = ?) AND (? IS NULL OR date BETWEEN ? AND ?)
     ORDER BY date DESC, id DESC`,
    vehicleId,
    vehicleId,
    bounds?.from ?? null,
    bounds?.from ?? null,
    bounds?.to ?? null,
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
  return {
    date: row.date,
    odometer: row.odometer,
    pricePerLiter: row.price_per_liter,
  };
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

async function createFuelLogInTransaction(
  db: SQLiteDatabase,
  input: FuelLogInput,
): Promise<FuelLog | null> {
  const result = await db.runAsync(
    `INSERT INTO fuel_logs
       (vehicle_id, date, time, odometer, fuel_type, liters, cost, price_per_liter, full_tank, station, notes,
         charging_kwh, charging_speed_kw, charging_duration_min,         charging_type, charging_station, charging_network, charging_cost_per_kwh,
         charging_location, battery_capacity_kwh,
         fill_unit_at_write, conversion_version, updated_at, attachments)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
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
    input.chargingKwh ?? null,
    input.chargingSpeedKw ?? null,
    input.chargingDurationMin ?? null,
    input.chargingType ?? null,
    input.chargingStation ?? null,
    input.chargingNetwork ?? null,
    input.chargingCostPerKwh ?? null,
    input.chargingLocation ?? null,
    input.batteryCapacityKwh ?? null,
    input.fillUnitAtWrite ?? null,
    input.conversionVersion ?? null,
    input.updatedAt ?? null,
    input.attachments ?? null,
  );
  await syncVehicleOdometer(db, input.vehicleId);
  const saved = await getFuelLogById(db, result.lastInsertRowId);
  if (!saved) throw new Error('Log could not be read after saving');
  return saved;
}

async function updateFuelLogInTransaction(
  db: SQLiteDatabase,
  id: number,
  input: FuelLogInput,
): Promise<FuelLog | null> {
  const updated = await db.runAsync(
    `UPDATE fuel_logs
     SET vehicle_id = ?, date = ?, time = ?, odometer = ?, fuel_type = ?, liters = ?, cost = ?, price_per_liter = ?,
         full_tank = ?, station = ?, notes = ?,
         charging_kwh = ?, charging_speed_kw = ?, charging_duration_min = ?, charging_type = ?,
         charging_station = ?, charging_network = ?, charging_cost_per_kwh = ?,
         charging_location = ?, battery_capacity_kwh = ?,
         fill_unit_at_write = ?, conversion_version = ?, updated_at = ?, attachments = ?
     WHERE id = ?`,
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
    input.chargingKwh ?? null,
    input.chargingSpeedKw ?? null,
    input.chargingDurationMin ?? null,
    input.chargingType ?? null,
    input.chargingStation ?? null,
    input.chargingNetwork ?? null,
    input.chargingCostPerKwh ?? null,
    input.chargingLocation ?? null,
    input.batteryCapacityKwh ?? null,
    input.fillUnitAtWrite ?? null,
    input.conversionVersion ?? null,
    input.updatedAt ?? null,
    input.attachments ?? null,
    id,
  );
  if (updated.changes !== 1) throw new LogNotFoundError();
  await syncVehicleOdometer(db, input.vehicleId);
  const saved = await getFuelLogById(db, id);
  if (!saved) throw new Error('Log could not be read after saving');
  return saved;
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

export function createFuelLog(
  db: SQLiteDatabase,
  input: FuelLogInput,
): Promise<FuelLog | null> {
  return withLogTransaction(db, (tx) => createFuelLogInTransaction(tx, input));
}

export function updateFuelLog(
  db: SQLiteDatabase,
  id: number,
  input: FuelLogInput,
): Promise<FuelLog | null> {
  return withLogTransaction(db, (tx) =>
    updateFuelLogInTransaction(tx, id, input),
  );
}
