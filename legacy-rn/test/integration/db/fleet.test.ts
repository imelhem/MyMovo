import { beforeEach, afterEach, expect, it } from '@jest/globals';
import { getFleetSummary } from '@/db/fleet';
import { migratedDatabase } from '../../support/factory';
import {
  closeTestDatabase,
  type TestDatabase,
} from '../../support/sqlite-adapter';
let db: TestDatabase;
beforeEach(async () => {
  db = await migratedDatabase();
  await db.runAsync(
    "INSERT INTO vehicles (make, model) VALUES ('Toyota', 'Corolla')",
  );
  for (const date of ['2026-09-01', '2026-10-10']) {
    await db.runAsync(
      'INSERT INTO fuel_logs (vehicle_id, date, liters, cost) VALUES (1, ?, 20, 30)',
      date,
    );
    await db.runAsync(
      "INSERT INTO expenses (vehicle_id, date, category, amount) VALUES (1, ?, 'Other', 40)",
      date,
    );
    await db.runAsync(
      'INSERT INTO maintenance_records (vehicle_id, date, total_cost) VALUES (1, ?, 50)',
      date,
    );
    await db.runAsync(
      'INSERT INTO incomes (vehicle_id, date, amount) VALUES (1, ?, 200)',
      date,
    );
  }
});
afterEach(() => closeTestDatabase(db));
it('binds every period filter and excludes older records from each Garage metric', async () => {
  const result = await getFleetSummary(db, '2026-10-01');
  expect(result.rows[0]).toEqual(
    expect.objectContaining({
      periodFuel: 30,
      periodExpense: 40,
      periodService: 50,
      periodSpend: 120,
      periodIncome: 200,
      totalSpend: 240,
      totalIncome: 400,
    }),
  );
  expect(result.totals.net).toBe(80);
});
it('supports all-time summaries without dropping records', async () => {
  const result = await getFleetSummary(db, null);
  expect(result.rows[0]).toEqual(
    expect.objectContaining({
      periodFuel: 60,
      periodExpense: 80,
      periodService: 100,
      periodSpend: 240,
      periodIncome: 400,
    }),
  );
});
