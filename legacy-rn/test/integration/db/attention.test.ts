import { afterEach, beforeEach, expect, it } from '@jest/globals';
import { migratedDatabase, seedVehicle } from '../../support/factory';
import {
  closeTestDatabase,
  type TestDatabase,
} from '../../support/expo-sqlite-shim';
import {
  createMaintenanceSchedule as createRaw,
  getMaintenanceScheduleById,
} from '@/db/maintenanceSchedules';
import { createReminder, getReminderById } from '@/db/reminders';
import {
  loadAttention,
  attentionCounts,
  attentionLogRoute,
} from '@/db/attention';
import { syncScheduleReminders } from '@/db/maintenanceScheduleNotifications';
import { createLogAndCompleteReminder } from '@/db/reminderLogging';
import { createMaintenance } from '@/db/maintenance';
async function createMaintenanceSchedule(
  ...args: Parameters<typeof createRaw>
) {
  const result = await createRaw(...args);
  if (!result.ok) throw new Error('Invalid fixture');
  return result.schedule;
}
let db: TestDatabase;
let vehicleId: number;
const today = '2026-10-27';
beforeEach(async () => {
  db = await migratedDatabase();
  vehicleId = await seedVehicle(db, { odometer: 10000 });
});
afterEach(async () => closeTestDatabase(db));
it('combines all three sources, excludes generated duplicates and sorts urgency', async () => {
  const due = await createMaintenanceSchedule(
    db,
    {
      vehicleId,
      name: 'Due oil',
      category: 'Oil',
      timeIntervalDays: 30,
      lastServiceDate: '2026-09-01',
    },
    today,
  );
  await createMaintenanceSchedule(
    db,
    {
      vehicleId,
      name: 'Upcoming filter',
      category: 'Filter',
      timeIntervalDays: 180,
      lastServiceDate: today,
    },
    today,
  );
  await createReminder(db, {
    vehicleId,
    title: 'Parking',
    dueDate: '2026-10-28',
  });
  await syncScheduleReminders(db, vehicleId);
  const items = await loadAttention(db, vehicleId, today);
  expect(items.filter((i) => i.schedule?.id === due!.id)).toHaveLength(1);
  expect(items.filter((i) => i.kind === 'service')).toHaveLength(2);
  expect(items.filter((i) => i.kind === 'safety')).toHaveLength(0);
  expect(items.filter((i) => i.kind === 'reminder')).toHaveLength(1);
  expect(items[0].title).toBe('Due oil');
  expect(items.at(-1)?.title).toBe('Upcoming filter');
  expect(attentionCounts(items)).toEqual({ overdue: 1, soon: 1, upcoming: 1 });
});
it('preparing a service log leaves the schedule unchanged until the log is saved', async () => {
  const schedule = await createMaintenanceSchedule(
    db,
    {
      vehicleId,
      name: 'Oil',
      category: 'Oil',
      timeIntervalDays: 180,
      lastServiceDate: today,
    },
    today,
  );
  const item = (await loadAttention(db, vehicleId, today)).find(
    (i) => i.schedule?.id === schedule!.id,
  )!;
  const route = await attentionLogRoute(db, item);
  const reminderId = Number(route.params.reminderId);
  expect(
    (await getMaintenanceScheduleById(db, schedule!.id))?.lastServiceDate,
  ).toBe(today);
  expect((await getReminderById(db, reminderId))?.status).toBe('pending');
  const second = await attentionLogRoute(db, item);
  expect(second.params.reminderId).toBe(route.params.reminderId);
  await createLogAndCompleteReminder(
    db,
    { reminderId, vehicleId, date: '2026-10-28', odometer: 10001 },
    (tx) =>
      createMaintenance(tx, {
        vehicleId,
        date: '2026-10-28',
        serviceType: 'Oil',
        cost: 10,
        odometer: 10001,
        description: null,
      }),
  );
  expect(
    (await getMaintenanceScheduleById(db, schedule!.id))?.lastServiceDate,
  ).toBe('2026-10-28');
  expect((await getReminderById(db, reminderId))?.status).toBe('done');
});
it('failed service writes leave both the reminder and schedule open', async () => {
  const schedule = await createMaintenanceSchedule(
    db,
    {
      vehicleId,
      name: 'Oil',
      category: 'Oil',
      timeIntervalDays: 30,
      lastServiceDate: '2026-09-01',
    },
    today,
  );
  const item = (await loadAttention(db, vehicleId, today)).find(
    (i) => i.schedule?.id === schedule!.id,
  )!;
  const route = await attentionLogRoute(db, item);
  const reminderId = Number(route.params.reminderId);
  await expect(
    createLogAndCompleteReminder(
      db,
      { reminderId, vehicleId, date: today, odometer: 10000 },
      async () => {
        throw new Error('save failed');
      },
    ),
  ).rejects.toThrow('save failed');
  expect(
    (await getMaintenanceScheduleById(db, schedule!.id))?.lastServiceDate,
  ).toBe('2026-09-01');
  expect((await getReminderById(db, reminderId))?.status).toBe('pending');
});
