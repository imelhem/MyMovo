import type { SQLiteDatabase } from 'expo-sqlite';

import { syncVehicleOdometer } from '@/db/vehicles';

export type Expense = {
  id: number;
  vehicleId: number;
  date: string;
  category: string;
  description: string | null;
  amount: number;
  odometer: number | null;
  paymentMethod: string | null;
  notes: string | null;
  createdAt: string;
};

export type ExpenseInput = {
  vehicleId: number;
  date: string;
  category: string;
  description: string | null;
  amount: number;
  odometer?: number | null;
  paymentMethod?: string | null;
  notes?: string | null;
};

type ExpenseRow = {
  id: number;
  vehicle_id: number;
  date: string;
  category: string;
  description: string | null;
  amount: number;
  odometer: number | null;
  payment_method: string | null;
  notes: string | null;
  created_at: string;
};

function mapExpense(row: ExpenseRow): Expense {
  return {
    id: row.id,
    vehicleId: row.vehicle_id,
    date: row.date,
    category: row.category,
    description: row.description,
    amount: row.amount,
    odometer: row.odometer,
    paymentMethod: row.payment_method,
    notes: row.notes,
    createdAt: row.created_at,
  };
}

export async function getExpenses(
  db: SQLiteDatabase,
  vehicleId: number,
): Promise<Expense[]> {
  const rows = await db.getAllAsync<ExpenseRow>(
    `SELECT * FROM expenses
     WHERE vehicle_id = ?
     ORDER BY date DESC, id DESC`,
    vehicleId,
  );
  return rows.map(mapExpense);
}

export async function getExpenseById(
  db: SQLiteDatabase,
  id: number,
): Promise<Expense | null> {
  const row = await db.getFirstAsync<ExpenseRow>(
    'SELECT * FROM expenses WHERE id = ?',
    id,
  );
  return row ? mapExpense(row) : null;
}

export async function getExpensesByCategory(
  db: SQLiteDatabase,
  category: string,
  fromDate?: string | null,
): Promise<Expense[]> {
  const rows = await db.getAllAsync<ExpenseRow>(
    `SELECT * FROM expenses
     WHERE category = ?${fromDate ? ' AND date >= ?' : ''}
     ORDER BY date DESC, id DESC`,
    fromDate ? [category, fromDate] : [category],
  );
  return rows.map(mapExpense);
}

export async function createExpense(
  db: SQLiteDatabase,
  input: ExpenseInput,
): Promise<Expense | null> {
  const result = await db.runAsync(
    `INSERT INTO expenses
       (vehicle_id, date, category, description, amount, odometer, payment_method, notes)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
    input.vehicleId,
    input.date,
    input.category,
    input.description,
    input.amount,
    input.odometer ?? null,
    input.paymentMethod ?? null,
    input.notes ?? null,
  );
  await syncVehicleOdometer(db, input.vehicleId);
  return getExpenseById(db, result.lastInsertRowId);
}

export async function updateExpense(
  db: SQLiteDatabase,
  id: number,
  input: ExpenseInput,
): Promise<Expense | null> {
  await db.runAsync(
    `UPDATE expenses
     SET date = ?, category = ?, description = ?, amount = ?, odometer = ?,
         payment_method = COALESCE(?, payment_method), notes = ?
     WHERE id = ?`,
    input.date,
    input.category,
    input.description,
    input.amount,
    input.odometer ?? null,
    input.paymentMethod ?? null,
    input.notes ?? null,
    id,
  );
  await syncVehicleOdometer(db, input.vehicleId);
  return getExpenseById(db, id);
}

export async function deleteExpense(
  db: SQLiteDatabase,
  id: number,
): Promise<void> {
  const expense = await getExpenseById(db, id);
  await db.runAsync('DELETE FROM expenses WHERE id = ?', id);
  if (expense) {
    await syncVehicleOdometer(db, expense.vehicleId);
  }
}
