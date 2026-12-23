import type { SQLiteDatabase } from 'expo-sqlite';

import type { OdometerUnit } from '@/db/settings';

export function toOdometerUnit(value: string | null | undefined): OdometerUnit {
  return value === 'mi' || value === 'hours' ? value : 'km';
}

export const VEHICLE_TYPES = [
  'Car',
  'Motorcycle',
  'Bus',
  'Truck',
  'Airplane',
  'Boat',
  'Tractor',
  'Generator',
  'Other',
];

/** Equipment tracked by an hour meter instead of a distance odometer. */
export const EQUIPMENT_TYPES = ['Airplane', 'Boat', 'Tractor', 'Generator'];

export function isEquipmentVehicleType(
  type: string | null | undefined,
): boolean {
  return type != null && EQUIPMENT_TYPES.includes(type);
}

export const FUEL_TYPES = [
  'Gasoline',
  'Diesel',
  'Electric',
  'Hybrid',
  'LPG',
  'CNG',
  'Hydrogen',
  'DEF',
];

export const VEHICLE_FUEL_TYPES = [
  'Gasoline',
  'Diesel',
  'Electric',
  'Hybrid Gasoline',
  'Hybrid Diesel',
  'LPG',
  'CNG',
  'Hydrogen',
  'DEF',
];

export const HYBRID_FUEL_OPTIONS = ['Gasoline', 'Diesel', 'LPG', 'CNG'];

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
  vehicleType: string;
  fuelType: string | null;
  isPluginHybrid: boolean;
  hasAdblue: boolean;
  photoUri: string | null;
  odometer: number;
  odometerUnit: OdometerUnit;
  driverId: number | null;
  isActive: boolean;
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
  vehicleType?: string;
  fuelType?: string | null;
  isPluginHybrid?: boolean | null;
  hasAdblue?: boolean | null;
  photoUri?: string | null;
  odometer?: number | null;
  odometerUnit?: OdometerUnit | null;
  driverId?: number | null;
  isActive?: boolean | null;
  notes?: string | null;
};

type VehicleRow = {
  id: number;
  name: string | null;
  make: string;
  model: string;
  year: number | null;
  license_plate: string | null;
  vehicle_type: string | null;
  fuel_type: string | null;
  is_plugin: number;
  has_adblue: number;
  photo_uri: string | null;
  odometer: number;
  odometer_unit: string | null;
  driver_id: number | null;
  is_active: number;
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
    vehicleType: row.vehicle_type ?? 'Car',
    fuelType: row.fuel_type,
    isPluginHybrid: row.is_plugin === 1,
    hasAdblue: row.has_adblue === 1,
    photoUri: row.photo_uri,
    odometer: row.odometer,
    odometerUnit: toOdometerUnit(row.odometer_unit),
    driverId: row.driver_id,
    isActive: row.is_active === 1,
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
  const vehicles = await getVehicles(db);
  return vehicles[0] ?? null;
}

export async function createVehicle(
  db: SQLiteDatabase,
  input: VehicleInput,
): Promise<Vehicle | null> {
  const make = input.make.trim() || 'myMovo';
  const model = input.model.trim() || 'My Vehicle';
  const result = await db.runAsync(
    `INSERT INTO vehicles
       (name, make, model, year, license_plate, vehicle_type, fuel_type, is_plugin, has_adblue, photo_uri, odometer, odometer_unit, driver_id, is_active, notes)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    input.name?.trim() || null,
    make,
    model,
    toIntYear(input.year),
    input.plate?.trim() || null,
    input.vehicleType || 'Car',
    input.fuelType?.trim() || null,
    input.isPluginHybrid ? 1 : 0,
    isDieselFuel(input.fuelType) && input.hasAdblue ? 1 : 0,
    input.photoUri || null,
    input.odometer ?? 0,
    toOdometerUnit(input.odometerUnit),
    input.driverId ?? null,
    input.isActive !== false ? 1 : 0,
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

  const make = input.make?.trim() || current.make || 'myMovo';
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

  const nextVehicleType =
    input.vehicleType !== undefined
      ? input.vehicleType || 'Car'
      : current.vehicleType;
  const nextDriverId =
    input.driverId !== undefined ? input.driverId : current.driverId;
  const nextIsActive =
    input.isActive !== undefined
      ? input.isActive
        ? 1
        : 0
      : current.isActive
        ? 1
        : 0;

  await db.runAsync(
    `UPDATE vehicles SET
       name = ?,
       make = ?,
       model = ?,
       year = ?,
       license_plate = ?,
       vehicle_type = ?,
       fuel_type = ?,
       is_plugin = ?,
       has_adblue = ?,
       photo_uri = ?,
       odometer = ?,
       odometer_unit = ?,
       driver_id = ?,
       is_active = ?,
       notes = ?,
       updated_at = datetime('now')
     WHERE id = ?`,
    name,
    make,
    model,
    nextYear,
    nextPlate,
    nextVehicleType,
    nextFuelType,
    nextIsPlugin,
    isDieselFuel(nextFuelType) && (input.hasAdblue ?? current.hasAdblue)
      ? 1
      : 0,
    nextPhotoUri,
    nextOdometer,
    nextOdometerUnit,
    nextDriverId,
    nextIsActive,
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

/** Driver ids assigned to a vehicle, in assignment order. */
export async function getVehicleDriverIds(
  db: SQLiteDatabase,
  vehicleId: number,
): Promise<number[]> {
  const rows = await db.getAllAsync<{ driver_id: number }>(
    `SELECT driver_id FROM vehicle_drivers
     WHERE vehicle_id = ?
     ORDER BY driver_id ASC`,
    vehicleId,
  );
  const ids = rows.map((row) => row.driver_id);
  // Vehicles created before the join table existed only have the legacy column.
  if (ids.length === 0) {
    const vehicle = await getVehicleById(db, vehicleId);
    return vehicle?.driverId != null ? [vehicle.driverId] : [];
  }
  return ids;
}

/**
 * Replaces a vehicle's driver list. The first driver is mirrored into
 * `vehicles.driver_id` so legacy single-driver readers stay correct.
 */
export async function setVehicleDrivers(
  db: SQLiteDatabase,
  vehicleId: number,
  driverIds: number[],
): Promise<void> {
  const unique = [...new Set(driverIds.filter((id) => Number.isFinite(id)))];
  await db.withTransactionAsync(async () => {
    await db.runAsync(
      'DELETE FROM vehicle_drivers WHERE vehicle_id = ?',
      vehicleId,
    );
    for (const driverId of unique) {
      await db.runAsync(
        'INSERT OR IGNORE INTO vehicle_drivers (vehicle_id, driver_id) VALUES (?, ?)',
        vehicleId,
        driverId,
      );
    }
    await db.runAsync(
      `UPDATE vehicles SET driver_id = ?, updated_at = datetime('now') WHERE id = ?`,
      unique[0] ?? null,
      vehicleId,
    );
  });
}

/** Driver names assigned to a vehicle, for lists and detail views. */
export async function getVehicleDriverNames(
  db: SQLiteDatabase,
  vehicleId: number,
): Promise<string[]> {
  const rows = await db.getAllAsync<{ name: string }>(
    `SELECT d.name AS name
     FROM vehicle_drivers vd
     JOIN drivers d ON d.id = vd.driver_id
     WHERE vd.vehicle_id = ?
     ORDER BY d.name COLLATE NOCASE ASC`,
    vehicleId,
  );
  if (rows.length > 0) {
    return rows.map((row) => row.name);
  }
  const vehicle = await getVehicleById(db, vehicleId);
  if (vehicle?.driverId == null) {
    return [];
  }
  const driver = await db.getFirstAsync<{ name: string }>(
    'SELECT name FROM drivers WHERE id = ?',
    vehicle.driverId,
  );
  return driver ? [driver.name] : [];
}

export async function syncVehicleOdometer(
  db: SQLiteDatabase,
  vehicleId: number,
): Promise<void> {
  const vehicle = await getVehicleById(db, vehicleId);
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
  'fuel_logs' | 'expenses' | 'maintenance_records' | 'readings';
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

/**
 * Whether any log records exist for a vehicle (fuel, expense,
 * maintenance or reading logs). Used to lock the manual odometer field
 * on the car form so the odometer can only move via log records.
 */
export async function hasLogRecords(
  db: SQLiteDatabase,
  vehicleId: number,
): Promise<boolean> {
  const tables = ['fuel_logs', 'expenses', 'maintenance_records', 'readings'];
  for (const table of tables) {
    const row = await db.getFirstAsync<{ id: number }>(
      `SELECT id FROM ${table} WHERE vehicle_id = ? LIMIT 1`,
      vehicleId,
    );
    if (row) {
      return true;
    }
  }
  return false;
}

export { displayName };

export function isDieselFuel(fuelType: string | null | undefined): boolean {
  return (fuelType ?? '').toLowerCase().includes('diesel');
}

/** Count primary records, rather than counting their line items twice. */
export async function vehicleRecordCount(
  db: SQLiteDatabase,
  vehicleId: number,
): Promise<number> {
  let count = 0;
  for (const table of [
    'fuel_logs',
    'expenses',
    'maintenance_records',
    'reminders',
    'readings',
    'routes',
    'checklist_runs',
    'incomes',
    'insurance_policies',
    'maintenance_schedules',
  ]) {
    const row = await db.getFirstAsync<{ count: number }>(
      `SELECT COUNT(*) AS count FROM ${table} WHERE vehicle_id = ?`,
      vehicleId,
    );
    count += row?.count ?? 0;
  }
  return count;
}
