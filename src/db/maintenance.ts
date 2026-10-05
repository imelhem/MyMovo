import type { SQLiteDatabase } from 'expo-sqlite';

import { syncVehicleOdometer } from '@/db/vehicles';

export type MaintenanceKind = 'preventive' | 'corrective' | 'other';

export const MAINTENANCE_KINDS: MaintenanceKind[] = [
  'preventive',
  'corrective',
  'other',
];

export function toMaintenanceKind(
  value: string | null | undefined,
): MaintenanceKind {
  return value === 'preventive' || value === 'corrective' ? value : 'other';
}

export type MaintenanceItem = {
  serviceType: string;
  amount: number;
};

export type MaintenanceRecord = {
  id: number;
  vehicleId: number;
  date: string;
  time: string | null;
  title: string | null;
  type: MaintenanceKind;
  serviceType: string;
  serviceTypes: string[];
  items: MaintenanceItem[];
  description: string | null;
  cost: number;
  partsCost: number;
  laborCost: number;
  totalCost: number;
  discount: number;
  odometer: number | null;
  locationId: number | null;
  driverId: number | null;
  paymentMethod: string | null;
  notes: string | null;
  attachments: string | null;
  createdAt: string;
};

export type MaintenanceInput = {
  vehicleId: number;
  date: string;
  time?: string | null;
  title?: string | null;
  type?: MaintenanceKind;
  serviceType: string;
  serviceTypes?: string[];
  items?: MaintenanceItem[];
  description: string | null;
  cost: number;
  partsCost?: number | null;
  laborCost?: number | null;
  totalCost?: number | null;
  discount?: number | null;
  odometer?: number | null;
  locationId?: number | null;
  driverId?: number | null;
  paymentMethod?: string | null;
  notes?: string | null;
  attachments?: string | null;
};

type MaintenanceRow = {
  id: number;
  vehicle_id: number;
  date: string;
  time: string | null;
  title: string | null;
  type: string | null;
  service_type: string | null;
  description: string | null;
  cost: number | null;
  parts_cost: number;
  labor_cost: number;
  total_cost: number;
  discount: number | null;
  odometer: number | null;
  location_id: number | null;
  driver_id: number | null;
  payment_method: string | null;
  notes: string | null;
  attachments: string | null;
  created_at: string;
};

function cleanServiceType(name: string): string {
  return name.trim().replace(/\s+/g, ' ');
}

function normalizeItems(
  serviceType: string,
  serviceTypes?: string[],
  items?: MaintenanceItem[],
): MaintenanceItem[] {
  const seen = new Set<string>();
  const out: MaintenanceItem[] = [];
  const push = (name: string, amount: number) => {
    const clean = cleanServiceType(name);
    if (clean === '') {
      return;
    }
    const key = clean.toLowerCase();
    if (seen.has(key)) {
      return;
    }
    seen.add(key);
    out.push({
      serviceType: clean,
      amount: Number.isFinite(amount) && amount > 0 ? amount : 0,
    });
  };
  if (items) {
    for (const item of items) {
      push(item.serviceType, item.amount);
    }
  }
  for (const name of serviceTypes ?? []) {
    push(name, 0);
  }
  push(serviceType, 0);
  return out;
}

function computeTotal(params: {
  partsCost: number | null;
  laborCost: number | null;
  totalCost?: number | null;
}): number {
  if (params.totalCost != null && params.totalCost > 0) {
    return params.totalCost;
  }
  const parts = params.partsCost ?? 0;
  const labor = params.laborCost ?? 0;
  return parts + labor;
}

async function getItemsFor(
  db: SQLiteDatabase,
  maintenanceIds: number[],
): Promise<Map<number, MaintenanceItem[]>> {
  const map = new Map<number, MaintenanceItem[]>();
  if (maintenanceIds.length === 0) {
    return map;
  }
  const placeholders = maintenanceIds.map(() => '?').join(', ');
  const rows = await db.getAllAsync<{
    maintenance_id: number;
    service_type: string;
    amount: number | null;
  }>(
    `SELECT maintenance_id, service_type, amount FROM maintenance_items
     WHERE maintenance_id IN (${placeholders})
     ORDER BY service_type COLLATE NOCASE ASC`,
    ...maintenanceIds,
  );
  for (const row of rows) {
    const list = map.get(row.maintenance_id) ?? [];
    list.push({ serviceType: row.service_type, amount: row.amount ?? 0 });
    map.set(row.maintenance_id, list);
  }
  return map;
}

function mapMaintenance(
  row: MaintenanceRow,
  items: MaintenanceItem[],
): MaintenanceRecord {
  const partsCost = row.parts_cost ?? 0;
  const laborCost = row.labor_cost ?? 0;
  const total = computeTotal({
    partsCost,
    laborCost,
    totalCost: row.total_cost ?? null,
  });
  const primary = row.service_type || row.type || 'Other';
  const rest = items.filter(
    (item) => item.serviceType.toLowerCase() !== primary.toLowerCase(),
  );
  const ordered = items.some(
    (item) => item.serviceType.toLowerCase() === primary.toLowerCase(),
  )
    ? [
        items.find(
          (item) => item.serviceType.toLowerCase() === primary.toLowerCase(),
        )!,
        ...rest,
      ]
    : [{ serviceType: primary, amount: 0 }, ...items];
  return {
    id: row.id,
    vehicleId: row.vehicle_id,
    date: row.date,
    time: row.time,
    title: row.title,
    type: toMaintenanceKind(row.type),
    serviceType: primary,
    serviceTypes: ordered.map((item) => item.serviceType),
    items: ordered,
    description: row.description,
    cost: row.cost ?? total,
    partsCost,
    laborCost,
    totalCost: total,
    discount: row.discount ?? 0,
    odometer: row.odometer,
    locationId: row.location_id,
    driverId: row.driver_id,
    paymentMethod: row.payment_method,
    notes: row.notes,
    attachments: row.attachments,
    createdAt: row.created_at,
  };
}

async function writeMaintenanceItems(
  db: SQLiteDatabase,
  maintenanceId: number,
  items: MaintenanceItem[],
): Promise<void> {
  await db.runAsync(
    'DELETE FROM maintenance_items WHERE maintenance_id = ?',
    maintenanceId,
  );
  for (const item of items) {
    await db.runAsync(
      'INSERT OR IGNORE INTO maintenance_items (maintenance_id, service_type, amount) VALUES (?, ?, ?)',
      maintenanceId,
      item.serviceType,
      item.amount,
    );
  }
}

export async function getMaintenanceRecords(
  db: SQLiteDatabase,
  vehicleId: number | null,
): Promise<MaintenanceRecord[]> {
  const rows = await db.getAllAsync<MaintenanceRow>(
    `SELECT * FROM maintenance_records
     WHERE (? IS NULL OR vehicle_id = ?)
     ORDER BY date DESC, id DESC`,
    vehicleId,
    vehicleId,
  );
  const byId = await getItemsFor(
    db,
    rows.map((r) => r.id),
  );
  return rows.map((row) => mapMaintenance(row, byId.get(row.id) ?? []));
}

export async function getMaintenanceById(
  db: SQLiteDatabase,
  id: number,
): Promise<MaintenanceRecord | null> {
  const row = await db.getFirstAsync<MaintenanceRow>(
    'SELECT * FROM maintenance_records WHERE id = ?',
    id,
  );
  if (!row) {
    return null;
  }
  const byId = await getItemsFor(db, [row.id]);
  return mapMaintenance(row, byId.get(row.id) ?? []);
}

export async function createMaintenance(
  db: SQLiteDatabase,
  input: MaintenanceInput,
): Promise<MaintenanceRecord | null> {
  const items = normalizeItems(
    input.serviceType,
    input.serviceTypes,
    input.items,
  );
  const primary = items[0]?.serviceType ?? cleanServiceType(input.serviceType);
  const partsCost = input.partsCost ?? 0;
  const laborCost = input.laborCost ?? 0;
  const totalCost = computeTotal({
    partsCost,
    laborCost,
    totalCost: input.totalCost,
  });

  const result = await db.runAsync(
    `INSERT INTO maintenance_records
       (vehicle_id, date, time, title, type, service_type, description, cost, parts_cost, labor_cost, total_cost, discount, odometer, location_id, driver_id, payment_method, notes, attachments)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    input.vehicleId,
    input.date,
    input.time ?? null,
    input.title ?? null,
    input.type ?? 'other',
    primary,
    input.description,
    input.cost,
    partsCost,
    laborCost,
    totalCost,
    input.discount ?? 0,
    input.odometer ?? null,
    input.locationId ?? null,
    input.driverId ?? null,
    input.paymentMethod ?? null,
    input.notes ?? null,
    input.attachments ?? null,
  );
  const id = result.lastInsertRowId;
  await writeMaintenanceItems(db, id, items);
  await syncVehicleOdometer(db, input.vehicleId);
  return getMaintenanceById(db, id);
}

export async function updateMaintenance(
  db: SQLiteDatabase,
  id: number,
  input: MaintenanceInput,
): Promise<MaintenanceRecord | null> {
  const items = normalizeItems(
    input.serviceType,
    input.serviceTypes,
    input.items,
  );
  const primary = items[0]?.serviceType ?? cleanServiceType(input.serviceType);
  const partsCost = input.partsCost ?? 0;
  const laborCost = input.laborCost ?? 0;
  const totalCost = computeTotal({
    partsCost,
    laborCost,
    totalCost: input.totalCost,
  });

  await db.runAsync(
    `UPDATE maintenance_records
     SET date = ?, time = ?, title = ?, type = ?, service_type = ?, description = ?,
         cost = ?, parts_cost = ?, labor_cost = ?, total_cost = ?, discount = ?, odometer = ?,
         location_id = ?, driver_id = ?, payment_method = ?, notes = ?, attachments = ?
     WHERE id = ?`,
    input.date,
    input.time ?? null,
    input.title ?? null,
    input.type ?? 'other',
    primary,
    input.description,
    input.cost,
    partsCost,
    laborCost,
    totalCost,
    input.discount ?? 0,
    input.odometer ?? null,
    input.locationId ?? null,
    input.driverId ?? null,
    input.paymentMethod ?? null,
    input.notes ?? null,
    input.attachments ?? null,
    id,
  );
  await writeMaintenanceItems(db, id, items);
  await syncVehicleOdometer(db, input.vehicleId);
  return getMaintenanceById(db, id);
}

export async function deleteMaintenance(
  db: SQLiteDatabase,
  id: number,
): Promise<void> {
  const record = await getMaintenanceById(db, id);
  await db.runAsync(
    'DELETE FROM maintenance_items WHERE maintenance_id = ?',
    id,
  );
  await db.runAsync('DELETE FROM maintenance_records WHERE id = ?', id);
  if (record) {
    await syncVehicleOdometer(db, record.vehicleId);
  }
}
