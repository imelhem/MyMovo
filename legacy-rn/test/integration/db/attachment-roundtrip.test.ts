import { afterEach, beforeEach, expect, it } from '@jest/globals';
import { createFuelLog, updateFuelLog, getFuelLogById } from '@/db/fuelLogs';
import { createExpense, updateExpense, getExpenseById } from '@/db/expenses';
import {
  createMaintenance,
  updateMaintenance,
  getMaintenanceById,
} from '@/db/maintenance';
import { createReading, updateReading, getReadingById } from '@/db/readings';
import { createRoute, updateRoute, getRouteById } from '@/db/routes';
import { createIncome, updateIncome, getIncomeById } from '@/db/incomes';
import {
  createReminder,
  updateReminder,
  getReminderById,
} from '@/db/reminders';
import { createChecklistRun, getChecklistRunById } from '@/db/checklists';
import { initializeDatabase } from '@/db/database';
import { BACKUP_TABLES } from '@/backup/tables';
import {
  closeTestDatabase,
  type TestDatabase,
} from '../../support/expo-sqlite-shim';
import { migratedDatabase, seedVehicle } from '../../support/factory';

let db: TestDatabase;
let vehicleId: number;
const original = JSON.stringify(['data:image/png;base64,dGVzdA==']);
const replacement = JSON.stringify(['file:///attachments/replacement.jpg']);
beforeEach(async () => {
  db = await migratedDatabase();
  vehicleId = await seedVehicle(db, { name: 'Attachment test' });
});
afterEach(async () => closeTestDatabase(db));

it('creates, reloads, updates and clears photos for all editable logging record types', async () => {
  const date = '2026-10-26';
  const fuel = {
    vehicleId,
    date,
    odometer: 100,
    liters: 10,
    cost: 20,
    pricePerLiter: 2,
    fullTank: true,
    station: null,
    attachments: original,
  };
  const expense = {
    vehicleId,
    date,
    category: 'Parking',
    amount: 10,
    description: null,
    attachments: original,
  };
  const service = {
    vehicleId,
    date,
    serviceType: 'Oil',
    cost: 30,
    description: null,
    attachments: original,
  };
  const reading = { vehicleId, date, odometer: 110, attachments: original };
  const route = {
    vehicleId,
    routeType: 'trip' as const,
    attachments: original,
  };
  const income = {
    vehicleId,
    date,
    source: 'Trip',
    amount: 50,
    attachments: original,
  };
  const reminder = {
    vehicleId,
    title: 'Service',
    dueDate: date,
    attachments: original,
  };
  const cases = [
    {
      record: await createFuelLog(db, fuel),
      reload: getFuelLogById,
      change: (id: number, attachments: string | null) =>
        updateFuelLog(db, id, { ...fuel, attachments }),
    },
    {
      record: await createExpense(db, expense),
      reload: getExpenseById,
      change: (id: number, attachments: string | null) =>
        updateExpense(db, id, { ...expense, attachments }),
    },
    {
      record: await createMaintenance(db, service),
      reload: getMaintenanceById,
      change: (id: number, attachments: string | null) =>
        updateMaintenance(db, id, { ...service, attachments }),
    },
    {
      record: await createReading(db, reading),
      reload: getReadingById,
      change: (id: number, attachments: string | null) =>
        updateReading(db, id, { ...reading, attachments }),
    },
    {
      record: await createRoute(db, route),
      reload: getRouteById,
      change: (id: number, attachments: string | null) =>
        updateRoute(db, id, { ...route, attachments }),
    },
    {
      record: await createIncome(db, income),
      reload: getIncomeById,
      change: (id: number, attachments: string | null) =>
        updateIncome(db, id, { ...income, attachments }),
    },
    {
      record: await createReminder(db, reminder),
      reload: getReminderById,
      change: (id: number, attachments: string | null) =>
        updateReminder(db, id, { attachments }),
    },
  ];
  for (const { record, reload, change } of cases) {
    expect((await reload(db, record!.id))?.attachments).toBe(original);
    await change(record!.id, replacement);
    expect((await reload(db, record!.id))?.attachments).toBe(replacement);
    await change(record!.id, null);
    expect((await reload(db, record!.id))?.attachments).toBeNull();
  }
});
it('persists checklist attachments and preserves reminder photos during status-only updates', async () => {
  const run = await createChecklistRun(db, {
    vehicleId,
    date: '2026-10-26',
    attachments: original,
    items: [{ label: 'Tires', checked: true }],
  });
  expect((await getChecklistRunById(db, run!.id))?.attachments).toBe(original);
  const reminder = await createReminder(db, {
    vehicleId,
    title: 'Oil',
    attachments: original,
  });
  await updateReminder(db, reminder!.id, { status: 'done' });
  expect((await getReminderById(db, reminder!.id))?.attachments).toBe(original);
});
it('migrates old installations safely and includes attachment columns in backup metadata', async () => {
  for (const table of ['fuel_logs', 'incomes', 'reminders', 'checklist_runs']) {
    await db.execAsync(`ALTER TABLE ${table} DROP COLUMN attachments`);
  }
  await initializeDatabase(db);
  await initializeDatabase(db);
  for (const table of ['fuel_logs', 'incomes', 'reminders', 'checklist_runs']) {
    const columns = await db.getAllAsync<{ name: string }>(
      `PRAGMA table_info(${table})`,
    );
    expect(
      columns.filter((column) => column.name === 'attachments'),
    ).toHaveLength(1);
    expect(
      BACKUP_TABLES.find((spec) => spec.name === table)?.columns,
    ).toContain('attachments');
  }
});
