import type { QueryDateBounds } from '@/db/query-options';
import type { SQLiteDatabase } from 'expo-sqlite';

import { syncVehicleOdometer } from '@/db/vehicles';

export type Reading = {
  id: number;
  vehicleId: number;
  date: string;
  time: string | null;
  odometer: number;
  driverId: number | null;
  notes: string | null;
  attachments: string | null;
  createdAt: string;
};

export type ReadingInput = {
  vehicleId: number;
  date: string;
  time?: string | null;
  odometer: number;
  driverId?: number | null;
  notes?: string | null;
  attachments?: string | null;
};

type ReadingRow = {
  id: number;
  vehicle_id: number;
  date: string;
  time: string | null;
  odometer: number;
  driver_id: number | null;
  notes: string | null;
  attachments: string | null;
  created_at: string;
};

function mapReading(row: ReadingRow): Reading {
  return {
    id: row.id,
    vehicleId: row.vehicle_id,
    date: row.date,
    time: row.time,
    odometer: row.odometer,
    driverId: row.driver_id,
    notes: row.notes,
    attachments: row.attachments,
    createdAt: row.created_at,
  };
}

export async function getReadings(
  db: SQLiteDatabase,
  vehicleId: number | null,
  bounds: QueryDateBounds | null = null,
): Promise<Reading[]> {
  const rows = await db.getAllAsync<ReadingRow>(
    `SELECT * FROM readings
     WHERE (? IS NULL OR vehicle_id = ?) AND (? IS NULL OR date BETWEEN ? AND ?)
     ORDER BY date DESC, id DESC`,
    vehicleId,
    vehicleId,
    bounds?.from ?? null,
    bounds?.from ?? null,
    bounds?.to ?? null,
  );
  return rows.map(mapReading);
}

export async function getReadingById(
  db: SQLiteDatabase,
  id: number,
): Promise<Reading | null> {
  const row = await db.getFirstAsync<ReadingRow>(
    'SELECT * FROM readings WHERE id = ?',
    id,
  );
  return row ? mapReading(row) : null;
}

export async function createReading(
  db: SQLiteDatabase,
  input: ReadingInput,
): Promise<Reading | null> {
  const result = await db.runAsync(
    `INSERT INTO readings
       (vehicle_id, date, time, odometer, driver_id, notes, attachments)
     VALUES (?, ?, ?, ?, ?, ?, ?)`,
    input.vehicleId,
    input.date,
    input.time ?? null,
    input.odometer,
    input.driverId ?? null,
    input.notes ?? null,
    input.attachments ?? null,
  );
  await syncVehicleOdometer(db, input.vehicleId);
  return getReadingById(db, result.lastInsertRowId);
}

export async function updateReading(
  db: SQLiteDatabase,
  id: number,
  input: ReadingInput,
): Promise<Reading | null> {
  await db.runAsync(
    `UPDATE readings
     SET vehicle_id = ?, date = ?, time = ?, odometer = ?, driver_id = ?, notes = ?, attachments = ?
     WHERE id = ?`,
    input.vehicleId,
    input.date,
    input.time ?? null,
    input.odometer,
    input.driverId ?? null,
    input.notes ?? null,
    input.attachments ?? null,
    id,
  );
  await syncVehicleOdometer(db, input.vehicleId);
  return getReadingById(db, id);
}

export async function deleteReading(
  db: SQLiteDatabase,
  id: number,
): Promise<void> {
  const reading = await getReadingById(db, id);
  await db.runAsync('DELETE FROM readings WHERE id = ?', id);
  if (reading) {
    await syncVehicleOdometer(db, reading.vehicleId);
  }
}
