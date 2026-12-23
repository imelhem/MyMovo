import { afterEach, beforeEach, expect, it, jest } from '@jest/globals';
import {
  createLogAndCompleteReminder,
  reminderLogRoute,
} from '@/db/reminderLogging';
import {
  createReminder,
  getReminderById,
  getActiveReminders,
} from '@/db/reminders';
import { createExpense, getExpenses } from '@/db/expenses';
import { createMaintenance, getMaintenanceRecords } from '@/db/maintenance';
import {
  createMaintenanceSchedule,
  getMaintenanceScheduleById,
} from '@/db/maintenanceSchedules';
import {
  closeTestDatabase,
  type TestDatabase,
} from '../../support/expo-sqlite-shim';
import { migratedDatabase, seedVehicle } from '../../support/factory';
let db: TestDatabase;
let vehicleId: number;
beforeEach(async () => {
  db = await migratedDatabase();
  vehicleId = await seedVehicle(db, { name: 'Reminder test' });
});
afterEach(async () => closeTestDatabase(db));
const date = '2026-10-26';
it('routes Log it to new logs using reminderId, never the reminder edit id', () => {
  expect(reminderLogRoute({ id: 3, vehicleId: 8, kind: 'expense' })).toEqual({
    pathname: '/expense-form',
    params: { reminderId: '3', vehicleId: '8' },
  });
  expect(
    reminderLogRoute({ id: 4, vehicleId: 8, kind: 'maintenance' }).pathname,
  ).toBe('/maintenance-form');
  expect(reminderLogRoute({ id: 4, vehicleId: 8, kind: null }).pathname).toBe(
    '/maintenance-form',
  );
});
it.each(['expense', 'maintenance'] as const)(
  'saving a %s log completes its one-time reminder',
  async (kind) => {
    const reminder = await createReminder(db, {
      vehicleId,
      title: 'Service',
      kind,
    });
    const link = { reminderId: reminder!.id, vehicleId, odometer: 110, date };
    if (kind === 'expense')
      await createLogAndCompleteReminder(db, link, (tx) =>
        createExpense(tx, {
          vehicleId,
          date,
          category: 'Parking',
          amount: 5,
          description: null,
        }),
      );
    else
      await createLogAndCompleteReminder(db, link, (tx) =>
        createMaintenance(tx, {
          vehicleId,
          date,
          serviceType: 'Oil',
          cost: 10,
          description: null,
        }),
      );
    expect(await getActiveReminders(db, vehicleId)).toHaveLength(0);
    expect((await getReminderById(db, reminder!.id))?.status).toBe('done');
    expect((await getReminderById(db, reminder!.id))?.completedCount).toBe(1);
    expect(
      kind === 'expense'
        ? await getExpenses(db, vehicleId)
        : await getMaintenanceRecords(db, vehicleId),
    ).toHaveLength(1);
  },
);
it('opening a logging route leaves the reminder open until a log is saved', async () => {
  const reminder = await createReminder(db, { vehicleId, title: 'Oil' });
  reminderLogRoute(reminder!);
  expect((await getReminderById(db, reminder!.id))?.status).toBe('pending');
  expect(await getMaintenanceRecords(db, vehicleId)).toHaveLength(0);
});
it('a failed record write leaves the reminder open', async () => {
  const reminder = await createReminder(db, { vehicleId, title: 'Oil' });
  await expect(
    createLogAndCompleteReminder(
      db,
      { reminderId: reminder!.id, vehicleId, odometer: null },
      async () => {
        throw new Error('Storage failed');
      },
    ),
  ).rejects.toThrow('Storage failed');
  expect((await getReminderById(db, reminder!.id))?.status).toBe('pending');
});
it('a failure marking done rolls back the new log as well', async () => {
  const reminder = await createReminder(db, { vehicleId, title: 'Oil' });
  await db.execAsync(
    "CREATE TRIGGER reject_reminder_completion BEFORE UPDATE OF status ON reminders BEGIN SELECT RAISE(ABORT, 'completion failed'); END;",
  );
  await expect(
    createLogAndCompleteReminder(
      db,
      { reminderId: reminder!.id, vehicleId, odometer: null },
      (tx) =>
        createExpense(tx, {
          vehicleId,
          date,
          category: 'Parking',
          amount: 5,
          description: null,
        }),
    ),
  ).rejects.toThrow('completion failed');
  expect(await getExpenses(db, vehicleId)).toHaveLength(0);
  expect((await getReminderById(db, reminder!.id))?.status).toBe('pending');
});
it('rejects a stale reminder or a mismatched vehicle before creating a record', async () => {
  const reminder = await createReminder(db, {
    vehicleId,
    title: 'Oil',
    status: 'done',
  });
  const create = jest.fn<() => Promise<null>>();
  await expect(
    createLogAndCompleteReminder(
      db,
      { reminderId: reminder!.id, vehicleId, odometer: null },
      create,
    ),
  ).rejects.toThrow();
  const open = await createReminder(db, { vehicleId, title: 'Oil' });
  await expect(
    createLogAndCompleteReminder(
      db,
      { reminderId: open!.id, vehicleId: vehicleId + 100, odometer: null },
      create,
    ),
  ).rejects.toThrow();
  expect(create).not.toHaveBeenCalled();
});
it('advances recurring reminders only after the record saves', async () => {
  const reminder = await createReminder(db, {
    vehicleId,
    title: 'Oil',
    dueOdometer: 100,
    frequencyType: 'km',
    frequencyValue: 1000,
  });
  await createLogAndCompleteReminder(
    db,
    { reminderId: reminder!.id, vehicleId, odometer: 110, date },
    (tx) =>
      createMaintenance(tx, {
        vehicleId,
        date,
        serviceType: 'Oil',
        cost: 10,
        description: null,
      }),
  );
  expect(await getReminderById(db, reminder!.id)).toEqual(
    expect.objectContaining({
      status: 'pending',
      completedCount: 1,
      dueOdometer: 1100,
    }),
  );
});
it('resets the service schedule so a logged generated reminder cannot immediately reappear', async () => {
  const result = await createMaintenanceSchedule(
    db,
    { vehicleId, name: 'Oil', distanceInterval: 1000, lastDistance: 0 },
    date,
  );
  if (!result.ok) throw new Error('schedule setup');
  const reminder = await createReminder(db, {
    vehicleId,
    title: 'Oil',
    description: `[schedule:${result.schedule.id}]`,
    dueOdometer: 1000,
    frequencyType: 'km',
    frequencyValue: 1000,
  });
  await createLogAndCompleteReminder(
    db,
    { reminderId: reminder!.id, vehicleId, odometer: 1100, date },
    (tx) =>
      createMaintenance(tx, {
        vehicleId,
        date,
        serviceType: 'Oil',
        cost: 10,
        description: null,
        odometer: 1100,
      }),
  );
  expect((await getReminderById(db, reminder!.id))?.status).toBe('done');
  expect(await getMaintenanceScheduleById(db, result.schedule.id)).toEqual(
    expect.objectContaining({
      lastDistance: 1100,
      lastServiceDate: date,
      nextDueDistance: 2100,
    }),
  );
});

it.each(['expense', 'maintenance'] as const)(
  'attaches a %s log after the reminder was already marked done without completing it again',
  async (kind) => {
    const reminder = await createReminder(db, {
      vehicleId,
      title: 'Tax',
      kind,
      status: 'done',
    });
    const link = {
      reminderId: reminder!.id,
      vehicleId,
      odometer: 110,
      date,
      allowCompleted: true,
      completionCount: 0,
    };
    const create = async (tx: import('expo-sqlite').SQLiteDatabase) =>
      kind === 'expense'
        ? createExpense(tx, {
            vehicleId,
            date,
            category: 'Tax',
            amount: 49,
            description: null,
          })
        : createMaintenance(tx, {
            vehicleId,
            date,
            serviceType: 'Tax',
            cost: 49,
            description: null,
          });
    await createLogAndCompleteReminder(db, link, create);
    await createLogAndCompleteReminder(db, link, create);
    expect((await getReminderById(db, reminder!.id))?.completedCount).toBe(0);
    expect((await getReminderById(db, reminder!.id))?.status).toBe('done');
    expect(
      kind === 'expense'
        ? await getExpenses(db, vehicleId)
        : await getMaintenanceRecords(db, vehicleId),
    ).toHaveLength(1);
  },
);
it('retrying the same recurring-reminder form never creates the next occurrence', async () => {
  const reminder = await createReminder(db, {
    vehicleId,
    title: 'Tax',
    kind: 'expense',
    frequencyType: 'km',
    frequencyValue: 1000,
    dueOdometer: 100,
  });
  const link = {
    reminderId: reminder!.id,
    vehicleId,
    odometer: 110,
    date,
    allowCompleted: true,
    completionCount: 1,
  };
  const create = (tx: import('expo-sqlite').SQLiteDatabase) =>
    createExpense(tx, {
      vehicleId,
      date,
      category: 'Tax',
      amount: 49,
      description: null,
    });
  await createLogAndCompleteReminder(db, link, create);
  await createLogAndCompleteReminder(db, link, create);
  expect(await getExpenses(db, vehicleId)).toHaveLength(1);
  expect((await getReminderById(db, reminder!.id))?.completedCount).toBe(1);
});
