import type { SQLiteDatabase } from 'expo-sqlite';

import { ensureListSeeded } from '@/db/lists';

export const DATABASE_NAME = 'vehico.db';

const MIGRATIONS = `
  PRAGMA journal_mode = WAL;
  PRAGMA foreign_keys = ON;

  CREATE TABLE IF NOT EXISTS vehicles (
    id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    name TEXT,
    make TEXT NOT NULL,
    model TEXT NOT NULL,
    year INTEGER,
    license_plate TEXT,
    fuel_type TEXT,
    photo_uri TEXT,
    vin TEXT,
    is_plugin INTEGER NOT NULL DEFAULT 0,
    odometer INTEGER NOT NULL DEFAULT 0,
    odometer_unit TEXT NOT NULL DEFAULT 'km',
    notes TEXT,
    created_at TEXT NOT NULL DEFAULT (datetime('now')),
    updated_at TEXT NOT NULL DEFAULT (datetime('now'))
  );

  CREATE TABLE IF NOT EXISTS fuel_logs (
    id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    vehicle_id INTEGER NOT NULL REFERENCES vehicles (id) ON DELETE CASCADE,
    date TEXT NOT NULL DEFAULT (date('now')),
    time TEXT,
    odometer INTEGER,
    fuel_type TEXT,
    liters REAL NOT NULL,
    cost REAL NOT NULL,
    price_per_liter REAL,
    full_tank INTEGER NOT NULL DEFAULT 0,
    station TEXT,
    notes TEXT,
    created_at TEXT NOT NULL DEFAULT (datetime('now'))
  );

  CREATE TABLE IF NOT EXISTS expenses (
    id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    vehicle_id INTEGER NOT NULL REFERENCES vehicles (id) ON DELETE CASCADE,
    date TEXT NOT NULL DEFAULT (date('now')),
    time TEXT,
    title TEXT,
    category TEXT NOT NULL,
    description TEXT,
    amount REAL NOT NULL,
    discount REAL NOT NULL DEFAULT 0,
    odometer INTEGER,
    payment_method TEXT,
    notes TEXT,
    created_at TEXT NOT NULL DEFAULT (datetime('now'))
  );

  CREATE TABLE IF NOT EXISTS maintenance_records (
    id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    vehicle_id INTEGER NOT NULL REFERENCES vehicles (id) ON DELETE CASCADE,
    date TEXT NOT NULL DEFAULT (date('now')),
    type TEXT NOT NULL DEFAULT 'other',
    service_type TEXT,
    description TEXT,
    cost REAL NOT NULL DEFAULT 0,
    parts_cost REAL NOT NULL DEFAULT 0,
    labor_cost REAL NOT NULL DEFAULT 0,
    total_cost REAL NOT NULL DEFAULT 0,
    odometer INTEGER,
    notes TEXT,
    created_at TEXT NOT NULL DEFAULT (datetime('now'))
  );

  CREATE TABLE IF NOT EXISTS reminders (
    id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    vehicle_id INTEGER NOT NULL REFERENCES vehicles (id) ON DELETE CASCADE,
    title TEXT NOT NULL,
    description TEXT,
    due_date TEXT,
    due_odometer INTEGER,
    frequency_type TEXT,
    frequency_value INTEGER,
    status TEXT NOT NULL DEFAULT 'pending',
    notified INTEGER NOT NULL DEFAULT 0,
    last_completed_at TEXT,
    created_at TEXT NOT NULL DEFAULT (datetime('now'))
  );

  CREATE TABLE IF NOT EXISTS scan_jobs (
    id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    vehicle_id INTEGER REFERENCES vehicles (id) ON DELETE SET NULL,
    job_type TEXT NOT NULL,
    status TEXT NOT NULL DEFAULT 'pending',
    payload TEXT,
    result TEXT,
    started_at TEXT,
    finished_at TEXT,
    created_at TEXT NOT NULL DEFAULT (datetime('now')),
    updated_at TEXT NOT NULL DEFAULT (datetime('now'))
  );

  CREATE TABLE IF NOT EXISTS app_settings (
    key TEXT PRIMARY KEY NOT NULL,
    value TEXT NOT NULL,
    updated_at TEXT NOT NULL DEFAULT (datetime('now'))
  );

  CREATE TABLE IF NOT EXISTS data_lists (
    id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    category TEXT NOT NULL,
    name TEXT NOT NULL,
    created_at TEXT NOT NULL DEFAULT (datetime('now')),
    UNIQUE (category, name)
  );

  CREATE TABLE IF NOT EXISTS expense_items (
    id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    expense_id INTEGER NOT NULL REFERENCES expenses (id) ON DELETE CASCADE,
    category TEXT NOT NULL,
    amount REAL NOT NULL DEFAULT 0,
    UNIQUE (expense_id, category)
  );

  CREATE INDEX IF NOT EXISTS idx_fuel_logs_vehicle_id ON fuel_logs (vehicle_id);
  CREATE INDEX IF NOT EXISTS idx_expenses_vehicle_id ON expenses (vehicle_id);
  CREATE INDEX IF NOT EXISTS idx_maintenance_records_vehicle_id ON maintenance_records (vehicle_id);
  CREATE INDEX IF NOT EXISTS idx_reminders_vehicle_id ON reminders (vehicle_id);
  CREATE INDEX IF NOT EXISTS idx_scan_jobs_vehicle_id ON scan_jobs (vehicle_id);
  CREATE INDEX IF NOT EXISTS idx_expense_items_expense_id ON expense_items (expense_id);
`;

export async function initializeDatabase(db: SQLiteDatabase): Promise<void> {
  await db.execAsync(MIGRATIONS);
  await migrateTableColumns(db, 'vehicles', [
    { column: 'name', sql: 'ALTER TABLE vehicles ADD COLUMN name TEXT' },
    { column: 'fuel_type', sql: 'ALTER TABLE vehicles ADD COLUMN fuel_type TEXT' },
    { column: 'photo_uri', sql: 'ALTER TABLE vehicles ADD COLUMN photo_uri TEXT' },
    {
      column: 'is_plugin',
      sql: 'ALTER TABLE vehicles ADD COLUMN is_plugin INTEGER NOT NULL DEFAULT 0',
    },
    {
      column: 'odometer_unit',
      sql: "ALTER TABLE vehicles ADD COLUMN odometer_unit TEXT NOT NULL DEFAULT 'km'",
    },
  ]);
  await migrateTableColumns(db, 'fuel_logs', [
    {
      column: 'fuel_type',
      sql: 'ALTER TABLE fuel_logs ADD COLUMN fuel_type TEXT',
    },
    {
      column: 'time',
      sql: 'ALTER TABLE fuel_logs ADD COLUMN time TEXT',
    },
  ]);
  await migrateTableColumns(db, 'maintenance_records', [
    {
      column: 'service_type',
      sql: 'ALTER TABLE maintenance_records ADD COLUMN service_type TEXT',
    },
    {
      column: 'parts_cost',
      sql: 'ALTER TABLE maintenance_records ADD COLUMN parts_cost REAL NOT NULL DEFAULT 0',
    },
    {
      column: 'labor_cost',
      sql: 'ALTER TABLE maintenance_records ADD COLUMN labor_cost REAL NOT NULL DEFAULT 0',
    },
    {
      column: 'total_cost',
      sql: 'ALTER TABLE maintenance_records ADD COLUMN total_cost REAL NOT NULL DEFAULT 0',
    },
  ]);
  await migrateTableColumns(db, 'reminders', [
    {
      column: 'notified',
      sql: 'ALTER TABLE reminders ADD COLUMN notified INTEGER NOT NULL DEFAULT 0',
    },
    {
      column: 'last_completed_at',
      sql: 'ALTER TABLE reminders ADD COLUMN last_completed_at TEXT',
    },
  ]);
  await migrateTableColumns(db, 'expenses', [
    {
      column: 'payment_method',
      sql: 'ALTER TABLE expenses ADD COLUMN payment_method TEXT',
    },
    {
      column: 'title',
      sql: 'ALTER TABLE expenses ADD COLUMN title TEXT',
    },
    {
      column: 'time',
      sql: 'ALTER TABLE expenses ADD COLUMN time TEXT',
    },
    {
      column: 'discount',
      sql: 'ALTER TABLE expenses ADD COLUMN discount REAL NOT NULL DEFAULT 0',
    },
  ]);
  await db.execAsync(
    `CREATE TABLE IF NOT EXISTS expense_items (
      id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
      expense_id INTEGER NOT NULL REFERENCES expenses (id) ON DELETE CASCADE,
      category TEXT NOT NULL,
      amount REAL NOT NULL DEFAULT 0,
      UNIQUE (expense_id, category)
    )`,
  );
  await db.execAsync(
    'CREATE INDEX IF NOT EXISTS idx_expense_items_expense_id ON expense_items (expense_id)',
  );
  const itemColumns = await db.getAllAsync<{ name: string }>(
    'PRAGMA table_info(expense_items)',
  );
  if (!itemColumns.some((c) => c.name === 'amount')) {
    await db.execAsync(
      'ALTER TABLE expense_items ADD COLUMN amount REAL NOT NULL DEFAULT 0',
    );
  }
  await db.execAsync(
    `INSERT OR IGNORE INTO expense_items (expense_id, category)
     SELECT id, category FROM expenses
     WHERE category IS NOT NULL AND TRIM(category) != ''`,
  );
  await db.execAsync(
    `UPDATE expense_items SET amount = (
       SELECT e.amount FROM expenses e WHERE e.id = expense_items.expense_id
     )
     WHERE id IN (
       SELECT MIN(id) FROM expense_items GROUP BY expense_id
     ) AND (amount IS NULL OR amount = 0)`,
  );
  await db.execAsync(
    'CREATE INDEX IF NOT EXISTS idx_data_lists_category ON data_lists (category)',
  );
  await ensureListSeeded(db);
}

async function migrateTableColumns(
  db: SQLiteDatabase,
  table: string,
  additions: { column: string; sql: string }[],
): Promise<void> {
  const rows = await db.getAllAsync<{ name: string }>(
    `PRAGMA table_info(${table})`,
  );
  const columns = new Set(rows.map((r) => r.name));
  for (const { column, sql } of additions) {
    if (!columns.has(column)) {
      await db.execAsync(sql);
    }
  }
}
