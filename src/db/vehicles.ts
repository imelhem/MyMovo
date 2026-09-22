import type { SQLiteDatabase } from 'expo-sqlite';

import type { OdometerUnit } from '@/db/settings';

export function toOdometerUnit(value: string | null | undefined): OdometerUnit {
  return value === 'mi' || value === 'hours' ? value : 'km';
}

export const FUEL_TYPES = ['Gasoline', 'Diesel', 'Electric', 'Hybrid', 'LPG'];

export const VEHICLE_FUEL_TYPES = [
  'Gasoline',
  'Diesel',
  'Electric',
  'Hybrid Gasoline',
  'Hybrid Diesel',
  'LPG',
];

export const HYBRID_FUEL_OPTIONS = ['Gasoline', 'Diesel', 'LPG'];

export function hybridBaseFuel(fuelType: string | null): string {
  return fuelType != null && fuelType.toLowerCase().includes('diesel')
    ? 'Diesel'
    : 'Gasoline';
}

export type Vehicle = {
  id: number;
  name: string | null;
  make: string;
  model: string;
  year: number | null;
  plate: string | null;
  fuelType: string | null;
  isPluginHybrid: boolean;
  photoUri: string | null;
  odometer: number;
  odometerUnit: OdometerUnit;
  notes: string | null;
  createdAt: string;
  updatedAt: string;
};

export type VehicleInput = {
  name?: string | null;
  make: string;
  model: string;
  year?: string | number | null;
  plate?: string | null;
  fuelType?: string | null;
  isPluginHybrid?: boolean | null;
  photoUri?: string | null;
  odometer?: number | null;
  odometerUnit?: OdometerUnit | null;
  notes?: string | null;
};

type VehicleRow = {
  id: number;
  name: string | null;
  make: string;
  model: string;
  year: number | null;
  license_plate: string | null;
  fuel_type: string | null;
  is_plugin: number;
  photo_uri: string | null;
  odometer: number;
  odometer_unit: string | null;
  notes: string | null;
  created_at: string;
  updated_at: string;
};

function mapVehicle(row: VehicleRow): Vehicle {
  return {
    id: row.id,
    name: row.name,
    make: row.make,
    model: row.model,
    year: Number.isFinite(row.year) ? row.year : null,
    plate: row.license_plate,
    fuelType: row.fuel_type,
    isPluginHybrid: row.is_plugin === 1,
    photoUri: row.photo_uri,
    odometer: row.odometer,
    odometerUnit: toOdometerUnit(row.odometer_unit),
    notes: row.notes,
    createdAt: row.created_at,
    updatedAt: row.updated_at,
  };
}

function toIntYear(value: string | number | null | undefined): number | null {
  if (value == null || value === '') {
    return null;
  }
  const parsed = Number(value);
  return Number.isFinite(parsed) ? Math.trunc(parsed) : null;
}

function displayName(vehicle: {
  name: string | null;
  make: string;
  model: string;
}): string {
  return (
    vehicle.name?.trim() ||
    [vehicle.make.trim(), vehicle.model.trim()].filter(Boolean).join(' ') ||
    'My Vehicle'
  );
}

export async function getVehicles(db: SQLiteDatabase): Promise<Vehicle[]> {
  const rows = await db.getAllAsync<VehicleRow>(
    'SELECT * FROM vehicles ORDER BY id ASC',
  );
  return rows.map(mapVehicle);
}

export async function getVehicleById(
  db: SQLiteDatabase,
  id: number,
): Promise<Vehicle | null> {
  const row = await db.getFirstAsync<VehicleRow>(
    'SELECT * FROM vehicles WHERE id = ?',
    id,
  );
  return row ? mapVehicle(row) : null;
}

export async function getPrimaryVehicle(
  db: SQLiteDatabase,
): Promise<Vehicle | null> {
  let vehicles = await getVehicles(db);
  if (vehicles.length === 0) {
    const created = await createVehicle(db, { make: '', model: '' });
    vehicles = created ? [created] : [];
  }
  return vehicles[0] ?? null;
}

export async function createVehicle(
  db: SQLiteDatabase,
  input: VehicleInput,
): Promise<Vehicle | null> {
  const make = input.make.trim() || 'Vehico';
  const model = input.model.trim() || 'My Vehicle';
  const result = await db.runAsync(
    `INSERT INTO vehicles
       (name, make, model, year, license_plate, fuel_type, is_plugin, photo_uri, odometer, odometer_unit, notes)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    input.name?.trim() || null,
    make,
    model,
    toIntYear(input.year),
    input.plate?.trim() || null,
    input.fuelType?.trim() || null,
    input.isPluginHybrid ? 1 : 0,
    input.photoUri || null,
    input.odometer ?? 0,
    toOdometerUnit(input.odometerUnit),
    input.notes?.trim() || null,
  );
  return getVehicleById(db, result.lastInsertRowId);
}

export async function updateVehicle(
  db: SQLiteDatabase,
  id: number,
  input: VehicleInput,
): Promise<Vehicle | null> {
  const current = await getVehicleById(db, id);
  if (!current) {
    return null;
  }

  const make = input.make?.trim() || current.make || 'Vehico';
  const model = input.model?.trim() || current.model || 'My Vehicle';

  const name = input.name !== undefined ? input.name || null : current.name;
  const nextYear =
    input.year !== undefined ? toIntYear(input.year) : current.year;
  const nextPlate =
    input.plate !== undefined ? input.plate || null : current.plate;
  const nextFuelType =
    input.fuelType !== undefined ? input.fuelType || null : current.fuelType;
  const nextPhotoUri =
    input.photoUri !== undefined ? input.photoUri || null : current.photoUri;
  const nextNotes =
    input.notes !== undefined ? input.notes || null : current.notes;
  const nextOdometer =
    input.odometer != null ? Number(input.odometer) : current.odometer;
  const nextOdometerUnit =
  input.odometerUnit != null
    ? toOdometerUnit(input.odometerUnit)
    : current.odometerUnit;
  const nextIsPlugin =
    input.isPluginHybrid !== undefined
      ? input.isPluginHybrid
        ? 1
        : 0
      : current.isPluginHybrid
        ? 1
        : 0;

  await db.runAsync(
    `UPDATE vehicles SET
       name = ?,
       make = ?,
       model = ?,
       year = ?,
       license_plate = ?,
       fuel_type = ?,
       is_plugin = ?,
       photo_uri = ?,
       odometer = ?,
       odometer_unit = ?,
       notes = ?,
       updated_at = datetime('now')
     WHERE id = ?`,
    name,
    make,
    model,
    nextYear,
    nextPlate,
    nextFuelType,
    nextIsPlugin,
    nextPhotoUri,
    nextOdometer,
    nextOdometerUnit,
    nextNotes,
    id,
  );

  return getVehicleById(db, id);
}

export async function deleteVehicle(
  db: SQLiteDatabase,
  id: number,
): Promise<void> {
  await db.runAsync('DELETE FROM vehicles WHERE id = ?', id);
}

export async function updateVehicleOdometer(
  db: SQLiteDatabase,
  vehicleId: number,
  odometer: number | null,
): Promise<void> {
  if (odometer == null) {
    return;
  }
  await db.runAsync(
    `UPDATE vehicles
     SET odometer = MAX(odometer, ?), updated_at = datetime('now')
     WHERE id = ?`,
    odometer,
    vehicleId,
  );
}

export async function setVehicleOdometer(
  db: SQLiteDatabase,
  vehicleId: number,
  odometer: number | null,
): Promise<void> {
  await db.runAsync(
    `UPDATE vehicles SET odometer = ?, updated_at = datetime('now') WHERE id = ?`,
    odometer ?? 0,
    vehicleId,
  );
}

export async function syncVehicleOdometer(
  db: SQLiteDatabase,
  vehicleId: number,
): Promise<void> {  const vehicle = await getVehicleById(db, vehicleId);
  if (!vehicle) {
    return;
  }
  const [fuel, expense, service, reading] = await Promise.all([
    db.getFirstAsync<{ latest: number | null }>(
      `SELECT MAX(odometer) AS latest FROM fuel_logs
       WHERE vehicle_id = ? AND odometer IS NOT NULL`,
      vehicleId,
    ),
    db.getFirstAsync<{ latest: number | null }>(
      `SELECT MAX(odometer) AS latest FROM expenses
       WHERE vehicle_id = ? AND odometer IS NOT NULL`,
      vehicleId,
    ),
    db.getFirstAsync<{ latest: number | null }>(
      `SELECT MAX(odometer) AS latest FROM maintenance_records
       WHERE vehicle_id = ? AND odometer IS NOT NULL`,
      vehicleId,
    ),
    db.getFirstAsync<{ latest: number | null }>(
      `SELECT MAX(odometer) AS latest FROM readings
       WHERE vehicle_id = ? AND odometer IS NOT NULL`,
      vehicleId,
    ),
  ]);
  const max = Math.max(
    vehicle.odometer,
    fuel?.latest ?? 0,
    expense?.latest ?? 0,
    service?.latest ?? 0,
    reading?.latest ?? 0,
  );
  await db.runAsync(
    `UPDATE vehicles SET odometer = ?, updated_at = datetime('now') WHERE id = ?`,
    max,
    vehicleId,
  );
}

export type OdometerSourceTable =
  | 'fuel_logs'
  | 'expenses'
  | 'maintenance_records'
  | 'readings';

/**
 * Highest known odometer reading for a vehicle across the vehicle record
 * itself plus fuel, expense, maintenance and reading logs. Used for entry
 * hints and monotonic validation so they never go stale when the newest
 * reading came from somewhere other than the current form's own table.
 */
export async function getLatestOdometerReading(
  db: SQLiteDatabase,
  vehicleId: number,
  exclude?: { table: OdometerSourceTable; id: number },
): Promise<number | null> {
  const vehicle = await getVehicleById(db, vehicleId);
  const tables: OdometerSourceTable[] = [
    'fuel_logs',
    'expenses',
    'maintenance_records',
    'readings',
  ];
  const readings = await Promise.all(
    tables.map(async (table) => {
      const skipId = exclude?.table === table ? exclude.id : -1;
      const row = await db.getFirstAsync<{ latest: number | null }>(
        `SELECT MAX(odometer) AS latest FROM ${table}
         WHERE vehicle_id = ? AND odometer IS NOT NULL AND id != ?`,
        vehicleId,
        skipId,
      );
      return row?.latest ?? 0;
    }),
  );
  const max = Math.max(vehicle?.odometer ?? 0, ...readings);
  return max > 0 ? max : null;
}

export { displayName };
