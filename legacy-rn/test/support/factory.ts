import type { TestDatabase } from './sqlite-adapter';
import { openTestDatabase } from './sqlite-adapter';
import { initializeDatabase } from '@/db/database';

/**
 * Row factories and seeders.
 *
 * Every `src/db/*` function takes `db: SQLiteDatabase` as its first argument.
 * That dependency-injection convention means the entire data layer is testable
 * with ZERO module mocking — the best architectural decision in this codebase,
 * and the reason this harness is ~150 lines rather than a framework.
 */

/** A migrated, empty database. This is what most tests want. */
export async function migratedDatabase(): Promise<TestDatabase> {
  const db = openTestDatabase();
  await initializeDatabase(db);
  return db;
}

/** A truly empty database with only the tables a raw SQL test needs. */
export async function bareDatabase(): Promise<TestDatabase> {
  const db = openTestDatabase();
  await db.execAsync(`
    -- Minimal parent so expense/maintenance rows can reference a vehicle.
    CREATE TABLE vehicles (
      id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
      name TEXT,
      make TEXT NOT NULL,
      model TEXT NOT NULL,
      year INTEGER,
      odometer INTEGER NOT NULL DEFAULT 0,
      odometer_unit TEXT NOT NULL DEFAULT 'km',
      driver_id INTEGER,
      created_at TEXT NOT NULL DEFAULT (datetime('now'))
    );
    CREATE TABLE expenses (
      id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
      vehicle_id INTEGER NOT NULL,
      date TEXT NOT NULL DEFAULT (date('now')),
      time TEXT,
      title TEXT,
      category TEXT NOT NULL,
      description TEXT,
      amount REAL NOT NULL,
      discount REAL NOT NULL DEFAULT 0,
      odometer INTEGER,
      location_id INTEGER,
      driver_id INTEGER,
      payment_method TEXT,
      notes TEXT,
      attachments TEXT,
      created_at TEXT NOT NULL DEFAULT (datetime('now'))
    );
    CREATE TABLE expense_items (
      id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
      expense_id INTEGER NOT NULL REFERENCES expenses (id) ON DELETE CASCADE,
      category TEXT NOT NULL,
      amount REAL NOT NULL DEFAULT 0,
      UNIQUE (expense_id, category)
    );
  `);
  return db;
}

export type VehicleSeed = {
  id?: number;
  name?: string;
  make?: string;
  model?: string;
  fuelType?: string;
  odometer?: number;
  odometerUnit?: string;
};

export async function seedVehicle(
  db: TestDatabase,
  seed: VehicleSeed = {},
): Promise<number> {
  // Two shapes exist in the suite: a migrated DB (full vehicles table) and a
  // bare DB (minimal columns). Probe rather than assume.
  const cols = await db.getAllAsync<{ name: string }>(
    'PRAGMA table_info(vehicles)',
  );
  const has = (n: string) => cols.some((c) => c.name === n);
  if (has('fuel_type') && has('odometer_unit')) {
    const res = await db.runAsync(
      `INSERT INTO vehicles (name, make, model, fuel_type, odometer, odometer_unit)
       VALUES (?, ?, ?, ?, ?, ?)`,
      seed.name ?? 'Test Car',
      seed.make ?? 'Toyota',
      seed.model ?? 'Corolla',
      seed.fuelType ?? 'Gasoline',
      seed.odometer ?? 0,
      seed.odometerUnit ?? 'km',
    );
    return seed.id ?? res.lastInsertRowId;
  }
  const res = await db.runAsync(
    'INSERT INTO vehicles (name, make, model, odometer, odometer_unit) VALUES (?, ?, ?, ?, ?)',
    seed.name ?? 'Test Car',
    seed.make ?? 'Toyota',
    seed.model ?? 'Corolla',
    seed.odometer ?? 0,
    seed.odometerUnit ?? 'km',
  );
  return seed.id ?? res.lastInsertRowId;
}

export type ExpenseSeed = {
  vehicleId?: number;
  category?: string;
  amount: number;
  discount?: number;
};

/** Insert an expense and return its id. Mirrors `createExpense`'s parent write. */
export async function seedExpense(
  db: TestDatabase,
  seed: ExpenseSeed,
): Promise<number> {
  const vehicleId = seed.vehicleId ?? (await seedVehicle(db));
  const res = await db.runAsync(
    `INSERT INTO expenses (vehicle_id, date, category, amount, discount)
     VALUES (?, ?, ?, ?, ?)`,
    vehicleId,
    '2026-09-30',
    seed.category ?? 'Fuel',
    seed.amount,
    seed.discount ?? 0,
  );
  return res.lastInsertRowId;
}

/**
 * Insert expense items in array order.
 *
 * ORDER MATTERS: `writeExpenseItems` in `src/db/expenses.ts` does
 * `DELETE` then `INSERT` in array order, so the FIRST element becomes
 * `MIN(id)` — the row the buggy migration targets. Tests must be able to
 * control that explicitly.
 */
export async function seedExpenseItems(
  db: TestDatabase,
  expenseId: number,
  items: { category: string; amount: number }[],
): Promise<void> {
  for (const item of items) {
    await db.runAsync(
      `INSERT INTO expense_items (expense_id, category, amount) VALUES (?, ?, ?)`,
      expenseId,
      item.category,
      item.amount,
    );
  }
}

/** Sum of an expense's item amounts — the invariant the migration violates. */
export async function expenseItemSum(
  db: TestDatabase,
  expenseId: number,
): Promise<number> {
  const row = await db.getFirstAsync<{ s: number | null }>(
    'SELECT COALESCE(SUM(amount), 0) AS s FROM expense_items WHERE expense_id = ?',
    expenseId,
  );
  return row?.s ?? 0;
}

export async function expenseItemRows(
  db: TestDatabase,
  expenseId: number,
): Promise<{ id: number; category: string; amount: number }[]> {
  return db.getAllAsync(
    'SELECT id, category, amount FROM expense_items WHERE expense_id = ? ORDER BY id',
    expenseId,
  );
}

export type UserSeed = {
  id?: number;
  name?: string;
  role?: string;
  pin?: string | null;
  isActive?: boolean;
};

export async function seedUser(
  db: TestDatabase,
  seed: UserSeed = {},
): Promise<number> {
  const res = await db.runAsync(
    'INSERT INTO users (name, role, pin, is_active) VALUES (?, ?, ?, ?)',
    seed.name ?? 'Test User',
    seed.role ?? 'viewer',
    seed.pin ?? null,
    seed.isActive === false ? 0 : 1,
  );
  return seed.id ?? res.lastInsertRowId;
}

export async function setAppSetting(
  db: TestDatabase,
  key: string,
  value: string,
): Promise<void> {
  await db.runAsync(
    `INSERT OR REPLACE INTO app_settings (key, value, updated_at)
     VALUES (?, ?, datetime('now'))`,
    key,
    value,
  );
}

export async function getAppSetting(
  db: TestDatabase,
  key: string,
): Promise<string | null> {
  const row = await db.getFirstAsync<{ value: string }>(
    'SELECT value FROM app_settings WHERE key = ?',
    key,
  );
  return row?.value ?? null;
}
