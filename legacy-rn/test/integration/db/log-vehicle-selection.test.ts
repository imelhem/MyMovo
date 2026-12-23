import { beforeEach, afterEach, it, expect } from '@jest/globals';
import { createFuelLog, updateFuelLog, getFuelLogs } from '@/db/fuelLogs';
import { createExpense, updateExpense, getExpenses } from '@/db/expenses';
import {
  createMaintenance,
  updateMaintenance,
  getMaintenanceRecords,
} from '@/db/maintenance';
import { createReading, updateReading, getReadings } from '@/db/readings';
import { createRoute, updateRoute, getRoutes } from '@/db/routes';
import { createIncome, updateIncome, getIncomes } from '@/db/incomes';
import {
  createReminder,
  updateReminder,
  getReminderById,
} from '@/db/reminders';
import { createChecklistRun, getChecklistRuns } from '@/db/checklists';
import { getVehicleById } from '@/db/vehicles';
import {
  closeTestDatabase,
  type TestDatabase,
} from '../../support/expo-sqlite-shim';
import { migratedDatabase, seedVehicle } from '../../support/factory';

let db: TestDatabase;
let first: number;
let selected: number;
beforeEach(async () => {
  db = await migratedDatabase();
  first = await seedVehicle(db, { name: 'First' });
  selected = await seedVehicle(db, { name: 'Selected' });
});
afterEach(async () => closeTestDatabase(db));
const date = '2026-10-26';

it('creates every log type under the selected vehicle', async () => {
  await createFuelLog(db, {
    vehicleId: selected,
    date,
    odometer: 200,
    liters: 10,
    cost: 20,
    pricePerLiter: 2,
    fullTank: true,
    station: null,
  });
  await createExpense(db, {
    vehicleId: selected,
    date,
    category: 'Parking',
    amount: 10,
    description: null,
  });
  await createMaintenance(db, {
    vehicleId: selected,
    date,
    serviceType: 'Oil',
    cost: 30,
    description: null,
  });
  await createReading(db, { vehicleId: selected, date, odometer: 210 });
  await createRoute(db, { vehicleId: selected, routeType: 'trip' });
  await createIncome(db, {
    vehicleId: selected,
    date,
    source: 'Trip',
    amount: 50,
  });
  const reminder = await createReminder(db, {
    vehicleId: selected,
    title: 'Service',
    dueDate: date,
  });
  await createChecklistRun(db, {
    vehicleId: selected,
    date,
    items: [{ label: 'Tires', checked: true }],
  });
  for (const getter of [
    getFuelLogs,
    getExpenses,
    getMaintenanceRecords,
    getReadings,
    getRoutes,
    getIncomes,
    getChecklistRuns,
  ]) {
    expect(await getter(db, first)).toHaveLength(0);
    expect(await getter(db, selected)).toEqual([
      expect.objectContaining({ vehicleId: selected }),
    ]);
  }
  expect(reminder?.vehicleId).toBe(selected);
});

it('persists a changed vehicle when editing each supported record', async () => {
  const fuel = {
    vehicleId: first,
    date,
    odometer: 200,
    liters: 10,
    cost: 20,
    pricePerLiter: 2,
    fullTank: true,
    station: null,
  };
  const expense = {
    vehicleId: first,
    date,
    category: 'Parking',
    amount: 10,
    description: null,
  };
  const maintenance = {
    vehicleId: first,
    date,
    serviceType: 'Oil',
    cost: 30,
    description: null,
  };
  const reading = { vehicleId: first, date, odometer: 210 };
  const route = { vehicleId: first, routeType: 'trip' as const };
  const income = { vehicleId: first, date, source: 'Trip', amount: 50 };
  const fuelRecord = await createFuelLog(db, fuel);
  const expenseRecord = await createExpense(db, expense);
  const maintenanceRecord = await createMaintenance(db, maintenance);
  const readingRecord = await createReading(db, reading);
  const routeRecord = await createRoute(db, route);
  const incomeRecord = await createIncome(db, income);
  const reminderRecord = await createReminder(db, {
    vehicleId: first,
    title: 'Service',
    dueDate: date,
  });
  expect(
    (await updateFuelLog(db, fuelRecord!.id, { ...fuel, vehicleId: selected }))
      ?.vehicleId,
  ).toBe(selected);
  expect(
    (
      await updateExpense(db, expenseRecord!.id, {
        ...expense,
        vehicleId: selected,
      })
    )?.vehicleId,
  ).toBe(selected);
  expect(
    (
      await updateMaintenance(db, maintenanceRecord!.id, {
        ...maintenance,
        vehicleId: selected,
      })
    )?.vehicleId,
  ).toBe(selected);
  expect(
    (
      await updateReading(db, readingRecord!.id, {
        ...reading,
        vehicleId: selected,
      })
    )?.vehicleId,
  ).toBe(selected);
  expect(
    (await updateRoute(db, routeRecord!.id, { ...route, vehicleId: selected }))
      ?.vehicleId,
  ).toBe(selected);
  expect(
    (
      await updateIncome(db, incomeRecord!.id, {
        ...income,
        vehicleId: selected,
      })
    )?.vehicleId,
  ).toBe(selected);
  await updateReminder(db, reminderRecord!.id, { vehicleId: selected });
  expect((await getReminderById(db, reminderRecord!.id))?.vehicleId).toBe(
    selected,
  );
  for (const getter of [
    getFuelLogs,
    getExpenses,
    getMaintenanceRecords,
    getReadings,
    getRoutes,
    getIncomes,
  ]) {
    expect(await getter(db, first)).toHaveLength(0);
    expect(await getter(db, selected)).toHaveLength(1);
  }
  expect((await getVehicleById(db, selected))?.odometer).toBeGreaterThanOrEqual(
    210,
  );
});
