import { beforeEach, afterEach, expect, it } from '@jest/globals';
import { migratedDatabase, seedVehicle } from '../../support/factory';
import {
  closeTestDatabase,
  type TestDatabase,
} from '../../support/sqlite-adapter';
import {
  createReminder,
  completeReminder,
  getReminderById,
} from '@/db/reminders';
import {
  createMaintenanceSchedule,
  deleteMaintenanceSchedule,
} from '@/db/maintenanceSchedules';
import { syncScheduleReminders } from '@/db/maintenanceScheduleNotifications';
import { loadAttention, attentionLogRoute } from '@/db/attention';
import { loadActivity } from '@/db/activity';
import { findTaskDuplicate } from '@/db/taskDuplicates';
let db: TestDatabase;
let vehicle: number;
beforeEach(async () => {
  db = await migratedDatabase();
  vehicle = await seedVehicle(db);
});
afterEach(async () => closeTestDatabase(db));
it('finds a similarly named task across both forms, scoped to the selected car', async () => {
  const result = await createMaintenanceSchedule(db, {
    vehicleId: vehicle,
    name: 'Oil Change',
    timeIntervalDays: 365,
    lastServiceDate: '2026-10-01',
  });
  expect(result.ok).toBe(true);
  const duplicate = await findTaskDuplicate(db, vehicle, ' oil-change ');
  expect(duplicate?.pathname).toBe('/maintenance-schedule-form');
  const other = await seedVehicle(db);
  expect(await findTaskDuplicate(db, other, 'Oil Change')).toBeNull();
});
it('ignores completed tasks when looking for duplicates', async () => {
  const reminder = (await createReminder(db, {
    vehicleId: vehicle,
    title: 'Insurance',
  }))!;
  expect((await findTaskDuplicate(db, vehicle, 'Insurance'))?.pathname).toBe(
    '/reminder-form',
  );
  await completeReminder(db, reminder.id);
  expect((await getReminderById(db, reminder.id))?.status).toBe('done');
  expect(await findTaskDuplicate(db, vehicle, 'Insurance')).toBeNull();
});
it('shows a recurring plan once and keeps generated notification links out of history', async () => {
  const result = await createMaintenanceSchedule(db, {
    vehicleId: vehicle,
    name: 'Oil',
    timeIntervalDays: 10,
    lastServiceDate: '2026-01-01',
  });
  if (!result.ok) throw new Error('Fixture');
  await syncScheduleReminders(db, vehicle);
  const items = await loadAttention(db, vehicle);
  expect(
    items.filter((item) => item.schedule?.id === result.schedule.id),
  ).toHaveLength(1);
  expect(items.filter((item) => item.kind === 'reminder')).toHaveLength(0);
  const item = items.find((item) => item.schedule?.id === result.schedule.id)!;
  await attentionLogRoute(db, item);
  expect(
    (await loadActivity(db, vehicle)).filter(
      (item) => item.kind === 'reminder',
    ),
  ).toHaveLength(0);
  await deleteMaintenanceSchedule(db, result.schedule.id);
  await syncScheduleReminders(db, vehicle);
  expect(await loadAttention(db, vehicle)).toHaveLength(0);
});
it('supports a single one-time task triggered by either date or odometer', async () => {
  const reminder = (await createReminder(db, {
    vehicleId: vehicle,
    title: 'Inspection',
    dueDate: '2099-01-01',
    dueOdometer: 0,
  }))!;
  const items = await loadAttention(db, vehicle);
  expect(
    items.filter((item) => item.reminder?.id === reminder.id),
  ).toHaveLength(1);
  expect(items.find((item) => item.reminder?.id === reminder.id)?.status).toBe(
    'overdue',
  );
  await completeReminder(db, reminder.id);
  expect(
    (await loadAttention(db, vehicle)).find(
      (item) => item.reminder?.id === reminder.id,
    ),
  ).toBeUndefined();
});
