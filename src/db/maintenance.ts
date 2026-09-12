import type { SQLiteDatabase } from 'expo-sqlite';

import { syncVehicleOdometer } from '@/db/vehicles';

export type MaintenanceRecord = {
  id: number;
  vehicleId: number;
  date: string;
  serviceType: string;
  description: string | null;
  partsCost: number;
  laborCost: number;
  totalCost: number;
  odometer: number | null;
  notes: string | null;
  createdAt: string;
};

export type MaintenanceInput = {
  vehicleId: number;
  date: string;
  serviceType: string;
  description?: string | null;
  partsCost?: number | null;
  laborCost?: number | null;
  totalCost?: number | null;
  odometer?: number | null;
  notes?: string | null;
};

type MaintenanceRow = {
  id: number;
  vehicle_id: number;
  date: string;
  service_type: string | null;
  type: string | null;
  description: string | null;
  parts_cost: number;
  labor_cost: number;
  total_cost: number;
  cost: number | null;
  odometer: number | null;
  notes: string | null;
  created_at: string;
};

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

function mapMaintenance(row: MaintenanceRow): MaintenanceRecord {
  const partsCost = row.parts_cost ?? 0;
  const laborCost = row.labor_cost ?? 0;
  const total = computeTotal({
    partsCost,
    laborCost,
    totalCost: row.total_cost ?? null,
  });
  return {
    id: row.id,
    vehicleId: row.vehicle_id,
    date: row.date,
    serviceType: row.service_type || row.type || 'Other',
    description: row.description,
    partsCost,
    laborCost,
    totalCost: total,
    odometer: row.odometer,
    notes: row.notes,
    createdAt: row.created_at,
  };
}

export async function getMaintenanceRecords(
  db: SQLiteDatabase,
  vehicleId: number,
): Promise<MaintenanceRecord[]> {
  const rows = await db.getAllAsync<MaintenanceRow>(
    `SELECT * FROM maintenance_records
     WHERE vehicle_id = ?
     ORDER BY date DESC, id DESC`,
    vehicleId,
  );
  return rows.map(mapMaintenance);
}

export async function getMaintenanceById(
  db: SQLiteDatabase,
  id: number,
): Promise<MaintenanceRecord | null> {
  const row = await db.getFirstAsync<MaintenanceRow>(
    'SELECT * FROM maintenance_records WHERE id = ?',
    id,
  );
  return row ? mapMaintenance(row) : null;
}

export async function createMaintenance(
  db: SQLiteDatabase,
  input: MaintenanceInput,
): Promise<MaintenanceRecord | null> {
  const partsCost = input.partsCost ?? 0;
  const laborCost = input.laborCost ?? 0;
  const totalCost = computeTotal({
    partsCost,
    laborCost,
    totalCost: input.totalCost,
  });

  const result = await db.runAsync(
    `INSERT INTO maintenance_records
       (vehicle_id, date, type, service_type, description, parts_cost, labor_cost, total_cost, odometer, notes)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    input.vehicleId,
    input.date,
    input.serviceType,
    input.serviceType,
    input.description?.trim() || null,
    partsCost,
    laborCost,
    totalCost,
    input.odometer ?? null,
    input.notes?.trim() || null,
  );
  await syncVehicleOdometer(db, input.vehicleId);
  return getMaintenanceById(db, result.lastInsertRowId);
}

export async function updateMaintenance(
  db: SQLiteDatabase,
  id: number,
  input: MaintenanceInput,
): Promise<MaintenanceRecord | null> {
  const partsCost = input.partsCost ?? 0;
  const laborCost = input.laborCost ?? 0;
  const totalCost = computeTotal({
    partsCost,
    laborCost,
    totalCost: input.totalCost,
  });

  await db.runAsync(
    `UPDATE maintenance_records
     SET date = ?, type = ?, service_type = ?, description = ?,
         parts_cost = ?, labor_cost = ?, total_cost = ?, odometer = ?, notes = ?
     WHERE id = ?`,
    input.date,
    input.serviceType,
    input.serviceType,
    input.description?.trim() || null,
    partsCost,
    laborCost,
    totalCost,
    input.odometer ?? null,
    input.notes?.trim() || null,
    id,
  );
  await syncVehicleOdometer(db, input.vehicleId);
  return getMaintenanceById(db, id);
}

export async function deleteMaintenance(
  db: SQLiteDatabase,
  id: number,
): Promise<void> {
  const record = await getMaintenanceById(db, id);
  await db.runAsync('DELETE FROM maintenance_records WHERE id = ?', id);
  if (record) {
    await syncVehicleOdometer(db, record.vehicleId);
  }
}
