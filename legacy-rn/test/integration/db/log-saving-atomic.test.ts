import { withLogTransaction } from '@/db/logTransaction';
import { saveAuthorizedLog } from '@/db/logSave';
import { beforeEach, afterEach, expect, it } from '@jest/globals';
import { migratedDatabase, seedVehicle } from '../../support/factory';
import {
  closeTestDatabase,
  type TestDatabase,
} from '../../support/sqlite-adapter';
import { createExpense, updateExpense } from '@/db/expenses';
import { createMaintenance } from '@/db/maintenance';
import { createFuelLog, updateFuelLog } from '@/db/fuelLogs';
import { createReminder } from '@/db/reminders';
import { createLogAndCompleteReminder } from '@/db/reminderLogging';
let db: TestDatabase;
let vehicleId: number;
beforeEach(async () => {
  db = await migratedDatabase();
  vehicleId = await seedVehicle(db);
});
afterEach(async () => closeTestDatabase(db));
const expense = () => ({
  vehicleId,
  date: '2026-11-02',
  category: 'Parking',
  amount: 5,
  description: null,
});
async function count(table: string) {
  return (await db.getFirstAsync<{ n: number }>(
    `SELECT COUNT(*) AS n FROM ${table}`,
  ))!.n;
}
// Inject failures after the parent write to verify the entire operation rolls back.
it('ordinary expense rolls back its parent row when item insertion fails', async () => {
  await db.execAsync(
    "CREATE TRIGGER fail_item BEFORE INSERT ON expense_items BEGIN SELECT RAISE(ABORT, 'simulated item failure'); END",
  );
  await expect(
    createLogAndCompleteReminder(
      db,
      { reminderId: null, vehicleId, odometer: null },
      (tx) => createExpense(tx, expense()),
    ),
  ).rejects.toThrow();
  expect(await count('expenses')).toBe(0);
  expect(await count('expense_items')).toBe(0);
});
it('ordinary service rolls back its parent row when item insertion fails', async () => {
  await db.execAsync(
    "CREATE TRIGGER fail_item BEFORE INSERT ON maintenance_items BEGIN SELECT RAISE(ABORT, 'simulated item failure'); END",
  );
  await expect(
    createMaintenance(db, {
      vehicleId,
      date: '2026-11-02',
      serviceType: 'Oil',
      cost: 5,
      description: null,
    }),
  ).rejects.toThrow();
  expect(await count('maintenance_records')).toBe(0);
  expect(await count('maintenance_items')).toBe(0);
});
it('fuel row rolls back after a failed vehicle odometer update', async () => {
  await db.execAsync(
    "CREATE TRIGGER fail_meter BEFORE UPDATE ON vehicles BEGIN SELECT RAISE(ABORT, 'simulated meter failure'); END",
  );
  await expect(
    createFuelLog(db, {
      vehicleId,
      date: '2026-11-02',
      odometer: 100,
      liters: 10,
      cost: 20,
      pricePerLiter: 2,
      fullTank: true,
      station: null,
    }),
  ).rejects.toThrow();
  expect(await count('fuel_logs')).toBe(0);
});
it('expense edit preserves the old items and parent after an item failure', async () => {
  const original = await createExpense(db, expense());
  await db.execAsync(
    "CREATE TRIGGER fail_item BEFORE INSERT ON expense_items BEGIN SELECT RAISE(ABORT, 'simulated item failure'); END",
  );
  await expect(
    updateExpense(db, original!.id, { ...expense(), amount: 99 }),
  ).rejects.toThrow();
  expect(await count('expense_items')).toBe(1);
  expect(
    (await db.getFirstAsync<{ amount: number }>(
      'SELECT amount FROM expenses WHERE id = ?',
      original!.id,
    ))!.amount,
  ).toBe(5);
});
it('reminder-linked expense correctly rolls back the same failure', async () => {
  const reminder = await createReminder(db, {
    vehicleId,
    title: 'Parking',
    kind: 'expense',
  });
  await db.execAsync(
    "CREATE TRIGGER fail_item BEFORE INSERT ON expense_items BEGIN SELECT RAISE(ABORT, 'simulated item failure'); END",
  );
  await expect(
    createLogAndCompleteReminder(
      db,
      { reminderId: reminder!.id, vehicleId, odometer: null },
      (tx) => createExpense(tx, expense()),
    ),
  ).rejects.toThrow();
  expect(await count('expenses')).toBe(0);
  expect(
    (await db.getFirstAsync<{ status: string }>(
      'SELECT status FROM reminders WHERE id = ?',
      reminder!.id,
    ))!.status,
  ).toBe('pending');
});

it('rejects a deleted fuel edit target without changing the meter', async () => {
  await expect(
    updateFuelLog(db, 9999, {
      vehicleId,
      date: '2026-11-02',
      odometer: 10000,
      liters: 10,
      cost: 20,
      pricePerLiter: 2,
      fullTank: true,
      station: null,
    }),
  ).rejects.toThrow('Log no longer exists');
});
it('rechecks authorization after a queued save and never executes unauthorized work', async () => {
  let release!: () => void;
  let started!: () => void;
  const ready = new Promise<void>((resolve) => {
    started = resolve;
  });
  const blocker = withLogTransaction(db, async () => {
    started();
    await new Promise<void>((resolve) => {
      release = resolve;
    });
  });
  await ready;
  let allowed = true;
  let called = false;
  const pending = saveAuthorizedLog(
    db,
    () => allowed,
    async () => {
      called = true;
    },
  );
  const rejected = expect(pending).rejects.toThrow('permission denied');
  allowed = false;
  release();
  await blocker;
  await rejected;
  expect(called).toBe(false);
});

it('rolls back a save if permission is revoked during its transaction', async () => {
  let allowed = true;
  await expect(
    saveAuthorizedLog(
      db,
      () => allowed,
      async (tx) => {
        await createExpense(tx, expense());
        allowed = false;
      },
    ),
  ).rejects.toThrow('permission denied');
  expect(await count('expenses')).toBe(0);
});
it('can retry an ordinary save after a failed item write without duplicating the parent', async () => {
  await db.execAsync(
    "CREATE TRIGGER fail_item BEFORE INSERT ON expense_items BEGIN SELECT RAISE(ABORT, 'simulated item failure'); END",
  );
  await expect(createExpense(db, expense())).rejects.toThrow();
  await db.execAsync('DROP TRIGGER fail_item');
  await createExpense(db, expense());
  expect(await count('expenses')).toBe(1);
  expect(await count('expense_items')).toBe(1);
});
