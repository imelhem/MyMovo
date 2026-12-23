import { withLogTransaction, LogNotFoundError } from '@/db/logTransaction';
import { ITEM_QUERY_BATCH_SIZE } from '@/db/query-options';
import type { QueryDateBounds } from '@/db/query-options';
import type { SQLiteDatabase } from 'expo-sqlite';

import { syncVehicleOdometer } from '@/db/vehicles';

export type ExpenseItem = {
  category: string;
  amount: number;
};

export type Expense = {
  id: number;
  vehicleId: number;
  date: string;
  time: string | null;
  title: string | null;
  category: string;
  categories: string[];
  items: ExpenseItem[];
  description: string | null;
  amount: number;
  discount: number;
  odometer: number | null;
  locationId: number | null;
  driverId: number | null;
  paymentMethod: string | null;
  notes: string | null;
  attachments: string | null;
  createdAt: string;
};

export type ExpenseInput = {
  vehicleId: number;
  date: string;
  time?: string | null;
  title?: string | null;
  category: string;
  categories?: string[];
  items?: ExpenseItem[];
  description: string | null;
  amount: number;
  discount?: number | null;
  odometer?: number | null;
  locationId?: number | null;
  driverId?: number | null;
  paymentMethod?: string | null;
  notes?: string | null;
  attachments?: string | null;
};

type ExpenseRow = {
  id: number;
  vehicle_id: number;
  date: string;
  time: string | null;
  title: string | null;
  category: string;
  description: string | null;
  amount: number;
  discount: number | null;
  odometer: number | null;
  location_id: number | null;
  driver_id: number | null;
  payment_method: string | null;
  notes: string | null;
  attachments: string | null;
  created_at: string;
};

function cleanCategoryName(name: string): string {
  return name.trim().replace(/\s+/g, ' ');
}

function normalizeItems(
  category: string,
  categories?: string[],
  items?: ExpenseItem[],
): ExpenseItem[] {
  const seen = new Set<string>();
  const out: ExpenseItem[] = [];
  const push = (name: string, amount: number) => {
    const clean = cleanCategoryName(name);
    if (clean === '') {
      return;
    }
    const key = clean.toLowerCase();
    if (seen.has(key)) {
      return;
    }
    seen.add(key);
    out.push({
      category: clean,
      amount: Number.isFinite(amount) && amount > 0 ? amount : 0,
    });
  };
  if (items) {
    for (const item of items) {
      push(item.category, item.amount);
    }
  }
  for (const name of categories ?? []) {
    push(name, 0);
  }
  push(category, 0);
  return out;
}

async function getItemsFor(
  db: SQLiteDatabase,
  expenseIds: number[],
): Promise<Map<number, ExpenseItem[]>> {
  const map = new Map<number, ExpenseItem[]>();
  if (expenseIds.length === 0) {
    return map;
  }
  for (
    let offset = 0;
    offset < expenseIds.length;
    offset += ITEM_QUERY_BATCH_SIZE
  ) {
    const batch = expenseIds.slice(offset, offset + ITEM_QUERY_BATCH_SIZE);
    const placeholders = batch.map(() => '?').join(', ');
    const rows = await db.getAllAsync<{
      expense_id: number;
      category: string;
      amount: number | null;
    }>(
      `SELECT expense_id, category, amount FROM expense_items
     WHERE expense_id IN (${placeholders})
     ORDER BY category COLLATE NOCASE ASC`,
      ...batch,
    );
    for (const row of rows) {
      const list = map.get(row.expense_id) ?? [];
      list.push({ category: row.category, amount: row.amount ?? 0 });
      map.set(row.expense_id, list);
    }
  }
  return map;
}

function mapExpense(row: ExpenseRow, items: ExpenseItem[]): Expense {
  const primary = row.category;
  const rest = items.filter(
    (item) => item.category.toLowerCase() !== primary.toLowerCase(),
  );
  const ordered = items.some(
    (item) => item.category.toLowerCase() === primary.toLowerCase(),
  )
    ? [
        items.find(
          (item) => item.category.toLowerCase() === primary.toLowerCase(),
        )!,
        ...rest,
      ]
    : [{ category: primary, amount: 0 }, ...items];
  return {
    id: row.id,
    vehicleId: row.vehicle_id,
    date: row.date,
    time: row.time,
    title: row.title,
    category: primary,
    categories: ordered.map((item) => item.category),
    items: ordered,
    description: row.description,
    amount: row.amount,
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

async function writeExpenseItems(
  db: SQLiteDatabase,
  expenseId: number,
  items: ExpenseItem[],
): Promise<void> {
  await db.runAsync(
    'DELETE FROM expense_items WHERE expense_id = ?',
    expenseId,
  );
  for (const item of items) {
    await db.runAsync(
      'INSERT OR IGNORE INTO expense_items (expense_id, category, amount) VALUES (?, ?, ?)',
      expenseId,
      item.category,
      item.amount,
    );
  }
}

export async function getExpenses(
  db: SQLiteDatabase,
  vehicleId: number | null,
  bounds: QueryDateBounds | null = null,
): Promise<Expense[]> {
  const rows = await db.getAllAsync<ExpenseRow>(
    `SELECT * FROM expenses
     WHERE (? IS NULL OR vehicle_id = ?) AND (? IS NULL OR date BETWEEN ? AND ?)
     ORDER BY date DESC, id DESC`,
    vehicleId,
    vehicleId,
    bounds?.from ?? null,
    bounds?.from ?? null,
    bounds?.to ?? null,
  );
  const byId = await getItemsFor(
    db,
    rows.map((r) => r.id),
  );
  return rows.map((row) => mapExpense(row, byId.get(row.id) ?? []));
}

export async function getExpenseById(
  db: SQLiteDatabase,
  id: number,
): Promise<Expense | null> {
  const row = await db.getFirstAsync<ExpenseRow>(
    'SELECT * FROM expenses WHERE id = ?',
    id,
  );
  if (!row) {
    return null;
  }
  const byId = await getItemsFor(db, [row.id]);
  return mapExpense(row, byId.get(row.id) ?? []);
}

export async function getExpensesByCategory(
  db: SQLiteDatabase,
  category: string,
  fromDate?: string | null,
): Promise<Expense[]> {
  const rows = await db.getAllAsync<ExpenseRow>(
    `SELECT DISTINCT e.* FROM expenses e
     LEFT JOIN expense_items ei ON ei.expense_id = e.id
     WHERE (e.category = ? OR ei.category = ?)${fromDate ? ' AND e.date >= ?' : ''}
     ORDER BY e.date DESC, e.id DESC`,
    fromDate ? [category, category, fromDate] : [category, category],
  );
  const byId = await getItemsFor(
    db,
    rows.map((r) => r.id),
  );
  return rows.map((row) => mapExpense(row, byId.get(row.id) ?? []));
}

async function createExpenseInTransaction(
  db: SQLiteDatabase,
  input: ExpenseInput,
): Promise<Expense | null> {
  const items = normalizeItems(input.category, input.categories, input.items);
  const primary = items[0]?.category ?? cleanCategoryName(input.category);
  const result = await db.runAsync(
    `INSERT INTO expenses
       (vehicle_id, date, time, title, category, description, amount, discount, odometer, location_id, driver_id, payment_method, notes, attachments)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    input.vehicleId,
    input.date,
    input.time ?? null,
    input.title ?? null,
    primary,
    input.description,
    input.amount,
    input.discount ?? 0,
    input.odometer ?? null,
    input.locationId ?? null,
    input.driverId ?? null,
    input.paymentMethod ?? null,
    input.notes ?? null,
    input.attachments ?? null,
  );
  const id = result.lastInsertRowId;
  await writeExpenseItems(db, id, items);
  await syncVehicleOdometer(db, input.vehicleId);
  const saved = await getExpenseById(db, id);
  if (!saved) throw new Error('Log could not be read after saving');
  return saved;
}

async function updateExpenseInTransaction(
  db: SQLiteDatabase,
  id: number,
  input: ExpenseInput,
): Promise<Expense | null> {
  const items = normalizeItems(input.category, input.categories, input.items);
  const primary = items[0]?.category ?? cleanCategoryName(input.category);
  const updated = await db.runAsync(
    `UPDATE expenses
     SET vehicle_id = ?, date = ?, time = ?, title = ?, category = ?, description = ?, amount = ?, discount = ?, odometer = ?,
         location_id = ?, driver_id = ?, payment_method = COALESCE(?, payment_method), notes = ?, attachments = ?
     WHERE id = ?`,
    input.vehicleId,
    input.date,
    input.time ?? null,
    input.title ?? null,
    primary,
    input.description,
    input.amount,
    input.discount ?? 0,
    input.odometer ?? null,
    input.locationId ?? null,
    input.driverId ?? null,
    input.paymentMethod ?? null,
    input.notes ?? null,
    input.attachments ?? null,
    id,
  );
  if (updated.changes !== 1) throw new LogNotFoundError();
  await writeExpenseItems(db, id, items);
  await syncVehicleOdometer(db, input.vehicleId);
  const saved = await getExpenseById(db, id);
  if (!saved) throw new Error('Log could not be read after saving');
  return saved;
}

export async function deleteExpense(
  db: SQLiteDatabase,
  id: number,
): Promise<void> {
  const expense = await getExpenseById(db, id);
  await db.runAsync('DELETE FROM expense_items WHERE expense_id = ?', id);
  await db.runAsync('DELETE FROM expenses WHERE id = ?', id);
  if (expense) {
    await syncVehicleOdometer(db, expense.vehicleId);
  }
}

export function createExpense(
  db: SQLiteDatabase,
  input: ExpenseInput,
): Promise<Expense | null> {
  return withLogTransaction(db, (tx) => createExpenseInTransaction(tx, input));
}

export function updateExpense(
  db: SQLiteDatabase,
  id: number,
  input: ExpenseInput,
): Promise<Expense | null> {
  return withLogTransaction(db, (tx) =>
    updateExpenseInTransaction(tx, id, input),
  );
}
