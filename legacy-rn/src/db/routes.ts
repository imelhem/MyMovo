import type { QueryDateBounds } from '@/db/query-options';
import type { SQLiteDatabase } from 'expo-sqlite';

export type RouteType = 'trip' | 'freight';

export type Route = {
  id: number;
  vehicleId: number;
  routeType: RouteType;
  originPlaceId: number | null;
  startDate: string | null;
  startTime: string | null;
  startOdometer: number | null;
  destPlaceId: number | null;
  endDate: string | null;
  endTime: string | null;
  endOdometer: number | null;
  distance: number;
  total: number;
  cargoType: string | null;
  contractor: string | null;
  unit: string | null;
  amount: number;
  weight: number | null;
  volume: number | null;
  freightValue: number;
  installments: number | null;
  driverId: number | null;
  income: number;
  driverPay: number;
  reason: string | null;
  notes: string | null;
  attachments: string | null;
  createdAt: string;
};

export function routeNet(route: Pick<Route, 'income' | 'driverPay'>): number {
  return route.income - route.driverPay;
}

export type RouteInput = {
  vehicleId: number;
  routeType: RouteType;
  originPlaceId?: number | null;
  startDate?: string | null;
  startTime?: string | null;
  startOdometer?: number | null;
  destPlaceId?: number | null;
  endDate?: string | null;
  endTime?: string | null;
  endOdometer?: number | null;
  distance?: number | null;
  total?: number | null;
  cargoType?: string | null;
  contractor?: string | null;
  unit?: string | null;
  amount?: number | null;
  weight?: number | null;
  volume?: number | null;
  freightValue?: number | null;
  installments?: number | null;
  driverId?: number | null;
  income?: number | null;
  driverPay?: number | null;
  reason?: string | null;
  notes?: string | null;
  attachments?: string | null;
};

type RouteRow = {
  id: number;
  vehicle_id: number;
  route_type: string | null;
  origin_place_id: number | null;
  start_date: string | null;
  start_time: string | null;
  start_odometer: number | null;
  dest_place_id: number | null;
  end_date: string | null;
  end_time: string | null;
  end_odometer: number | null;
  distance: number | null;
  total: number | null;
  cargo_type: string | null;
  contractor: string | null;
  unit: string | null;
  amount: number | null;
  weight: number | null;
  volume: number | null;
  freight_value: number | null;
  installments: number | null;
  driver_id: number | null;
  income: number | null;
  driver_pay: number | null;
  reason: string | null;
  notes: string | null;
  attachments: string | null;
  created_at: string;
};

function mapRoute(row: RouteRow): Route {
  return {
    id: row.id,
    vehicleId: row.vehicle_id,
    routeType: row.route_type === 'freight' ? 'freight' : 'trip',
    originPlaceId: row.origin_place_id,
    startDate: row.start_date,
    startTime: row.start_time,
    startOdometer: row.start_odometer,
    destPlaceId: row.dest_place_id,
    endDate: row.end_date,
    endTime: row.end_time,
    endOdometer: row.end_odometer,
    distance: row.distance ?? 0,
    total: row.total ?? 0,
    cargoType: row.cargo_type,
    contractor: row.contractor,
    unit: row.unit,
    amount: row.amount ?? 0,
    weight: row.weight,
    volume: row.volume,
    freightValue: row.freight_value ?? 0,
    installments: row.installments,
    driverId: row.driver_id,
    income: row.income ?? 0,
    driverPay: row.driver_pay ?? 0,
    reason: row.reason,
    notes: row.notes,
    attachments: row.attachments,
    createdAt: row.created_at,
  };
}

export async function getRoutes(
  db: SQLiteDatabase,
  vehicleId: number | null,
  bounds: QueryDateBounds | null = null,
): Promise<Route[]> {
  const rows = await db.getAllAsync<RouteRow>(
    `SELECT * FROM routes
     WHERE (? IS NULL OR vehicle_id = ?) AND (? IS NULL OR (
       substr(start_date, 1, 10) BETWEEN ? AND ? OR
       substr(end_date, 1, 10) BETWEEN ? AND ? OR
       substr(created_at, 1, 10) BETWEEN ? AND ?))
     ORDER BY COALESCE(start_date, end_date, created_at) DESC, id DESC`,
    vehicleId,
    vehicleId,
    bounds?.from ?? null,
    bounds?.from ?? null,
    bounds?.to ?? null,
    bounds?.from ?? null,
    bounds?.to ?? null,
    bounds?.from ?? null,
    bounds?.to ?? null,
  );
  return rows.map(mapRoute);
}

export async function getRouteById(
  db: SQLiteDatabase,
  id: number,
): Promise<Route | null> {
  const row = await db.getFirstAsync<RouteRow>(
    'SELECT * FROM routes WHERE id = ?',
    id,
  );
  return row ? mapRoute(row) : null;
}

export async function createRoute(
  db: SQLiteDatabase,
  input: RouteInput,
): Promise<Route | null> {
  const result = await db.runAsync(
    `INSERT INTO routes
       (vehicle_id, route_type, origin_place_id, start_date, start_time, start_odometer,
        dest_place_id, end_date, end_time, end_odometer, distance, total,
        cargo_type, contractor, unit, amount, weight, volume, freight_value, installments,
        driver_id, income, driver_pay, reason, notes, attachments)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    input.vehicleId,
    input.routeType,
    input.originPlaceId ?? null,
    input.startDate ?? null,
    input.startTime ?? null,
    input.startOdometer ?? null,
    input.destPlaceId ?? null,
    input.endDate ?? null,
    input.endTime ?? null,
    input.endOdometer ?? null,
    input.distance ?? 0,
    input.total ?? 0,
    input.cargoType ?? null,
    input.contractor ?? null,
    input.unit ?? null,
    input.amount ?? 0,
    input.weight ?? null,
    input.volume ?? null,
    input.freightValue ?? 0,
    input.installments ?? null,
    input.driverId ?? null,
    input.income ?? 0,
    input.driverPay ?? 0,
    input.reason ?? null,
    input.notes ?? null,
    input.attachments ?? null,
  );
  return getRouteById(db, result.lastInsertRowId);
}

export async function updateRoute(
  db: SQLiteDatabase,
  id: number,
  input: RouteInput,
): Promise<Route | null> {
  await db.runAsync(
    `UPDATE routes SET
       vehicle_id = ?, route_type = ?, origin_place_id = ?, start_date = ?, start_time = ?, start_odometer = ?,
       dest_place_id = ?, end_date = ?, end_time = ?, end_odometer = ?, distance = ?, total = ?,
       cargo_type = ?, contractor = ?, unit = ?, amount = ?, weight = ?, volume = ?,
       freight_value = ?, installments = ?, driver_id = ?, income = ?, driver_pay = ?,
       reason = ?, notes = ?, attachments = ?
     WHERE id = ?`,
    input.vehicleId,
    input.routeType,
    input.originPlaceId ?? null,
    input.startDate ?? null,
    input.startTime ?? null,
    input.startOdometer ?? null,
    input.destPlaceId ?? null,
    input.endDate ?? null,
    input.endTime ?? null,
    input.endOdometer ?? null,
    input.distance ?? 0,
    input.total ?? 0,
    input.cargoType ?? null,
    input.contractor ?? null,
    input.unit ?? null,
    input.amount ?? 0,
    input.weight ?? null,
    input.volume ?? null,
    input.freightValue ?? 0,
    input.installments ?? null,
    input.driverId ?? null,
    input.income ?? 0,
    input.driverPay ?? 0,
    input.reason ?? null,
    input.notes ?? null,
    input.attachments ?? null,
    id,
  );
  return getRouteById(db, id);
}

export async function deleteRoute(
  db: SQLiteDatabase,
  id: number,
): Promise<void> {
  await db.runAsync('DELETE FROM routes WHERE id = ?', id);
}
