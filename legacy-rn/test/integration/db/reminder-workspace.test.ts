import { beforeEach, afterEach, expect, it } from '@jest/globals';
import { migratedDatabase, seedVehicle } from '../../support/factory';
import {
  closeTestDatabase,
  type TestDatabase,
} from '../../support/sqlite-adapter';
import { createReminder } from '@/db/reminders';
import {
  createMaintenanceSchedule,
  getMaintenanceScheduleById,
} from '@/db/maintenanceSchedules';
import { loadAttentionWorkspace, markAttentionServiced } from '@/db/attention';
let db: TestDatabase;
let first: number;
let second: number;
beforeEach(async () => {
  db = await migratedDatabase();
  first = await seedVehicle(db);
  second = await seedVehicle(db);
});
afterEach(async () => closeTestDatabase(db));
it('filters one car or all cars without duplicating recurring tasks', async () => {
  await createReminder(db, {
    vehicleId: first,
    title: 'Insurance',
    dueDate: '2020-01-01',
  });
  await createReminder(db, {
    vehicleId: second,
    title: 'Tax',
    dueDate: '2099-01-01',
  });
  await createMaintenanceSchedule(db, {
    vehicleId: second,
    name: 'Oil',
    distanceInterval: 1000,
    lastDistance: 0,
  });
  expect(
    (await loadAttentionWorkspace(db, first)).items.map((item) => item.title),
  ).toEqual(['Insurance']);
  const all = await loadAttentionWorkspace(db, null);
  expect(all.items).toHaveLength(3);
  expect(all.vehicleCount).toBe(2);
  expect(new Set(all.items.map((item) => item.key)).size).toBe(3);
});
it('only counts actual service completion, advances both triggers, and preserves the log-free completion', async () => {
  const today = '2026-10-28';
  const result = await createMaintenanceSchedule(
    db,
    {
      vehicleId: first,
      name: 'Oil',
      distanceInterval: 1000,
      timeIntervalDays: 30,
      lastDistance: 0,
      lastServiceDate: today,
    },
    today,
  );
  if (!result.ok) throw new Error('Fixture');
  expect(
    (await loadAttentionWorkspace(db, first, today)).completedThisMonth,
  ).toBe(0);
  const item = (await loadAttentionWorkspace(db, first, today)).items.find(
    (item) => item.schedule?.id === result.schedule.id,
  )!;
  await markAttentionServiced(db, item, today);
  const schedule = await getMaintenanceScheduleById(db, result.schedule.id);
  expect(schedule?.nextDueDate).toBe('2026-11-27');
  expect(
    (await loadAttentionWorkspace(db, first, today)).completedThisMonth,
  ).toBe(1);
  expect(
    (await loadAttentionWorkspace(db, second, today)).completedThisMonth,
  ).toBe(0);
  expect(
    await db.getFirstAsync('SELECT COUNT(*) AS c FROM maintenance_records'),
  ).toEqual({ c: 0 });
});
