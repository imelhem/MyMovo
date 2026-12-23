import { afterEach, beforeEach, expect, it } from '@jest/globals';
import { syncSafetyChecks, configureSafetyCheck } from '@/db/safetyChecks';
import { createExpense, getExpenses } from '@/db/expenses';
import { createMaintenance, getMaintenanceRecords } from '@/db/maintenance';
import { createLogAndCompleteReminder } from '@/db/reminderLogging';
import {
  deleteReminder,
  getReminderById,
  getActiveReminders,
} from '@/db/reminders';
import {
  closeTestDatabase,
  type TestDatabase,
} from '../../support/expo-sqlite-shim';
import { migratedDatabase, seedVehicle } from '../../support/factory';
let db: TestDatabase;
let vehicleId: number;
const date = '2026-10-26';
beforeEach(async () => {
  db = await migratedDatabase();
  vehicleId = await seedVehicle(db, { name: 'Safety test' });
});
afterEach(async () => closeTestDatabase(db));
async function addLogs(count: number, vehicle = vehicleId) {
  for (let i = 0; i < count; i++)
    await createExpense(db, {
      vehicleId: vehicle,
      date,
      category: 'Parking',
      amount: 5,
      description: null,
    });
}
it('enrolls three checks once with 3/3/10 log defaults and 30/30/180 day limits', async () => {
  const [plans] = await Promise.all([
    syncSafetyChecks(db, vehicleId, date),
    syncSafetyChecks(db, vehicleId, date),
  ]);
  expect(plans.map((p) => [p.kind, p.logInterval, p.dayInterval])).toEqual([
    ['tires', 3, 30],
    ['washer', 3, 30],
    ['brakes', 10, 180],
  ]);
  expect(plans.every((p) => !p.due && p.logsSinceCheck === 0)).toBe(true);
  expect(await getActiveReminders(db, vehicleId)).toHaveLength(0);
  await syncSafetyChecks(db, vehicleId, date);
  expect(await getActiveReminders(db, vehicleId)).toHaveLength(0);
});
it('counts only logs saved after enrollment, scoped to this vehicle', async () => {
  await addLogs(5);
  await syncSafetyChecks(db, vehicleId, date);
  const other = await seedVehicle(db, { name: 'Other' });
  await addLogs(3, other);
  expect((await syncSafetyChecks(db, vehicleId, date))[0].logsSinceCheck).toBe(
    0,
  );
  await addLogs(3);
  const plans = await syncSafetyChecks(db, vehicleId, date);
  expect(plans.map((p) => p.due)).toEqual([true, true, false]);
  expect((await getReminderById(db, plans[0].reminderId!))?.dueDate).toBe(date);
});
it('uses a monthly time limit even when no logs are saved', async () => {
  await syncSafetyChecks(db, vehicleId, date);
  const plans = await syncSafetyChecks(db, vehicleId, '2026-11-25');
  expect(plans.map((p) => p.due)).toEqual([true, true, false]);
});
it('resets both counters only after a check log saves and permits a zero-cost inspection', async () => {
  const [tire] = await syncSafetyChecks(db, vehicleId, date);
  await addLogs(3);
  await syncSafetyChecks(db, vehicleId, date);
  await createLogAndCompleteReminder(
    db,
    { reminderId: tire.reminderId, vehicleId, odometer: 0, date },
    (tx) =>
      createMaintenance(tx, {
        vehicleId,
        date,
        serviceType: 'Tires',
        cost: 0,
        description: null,
      }),
  );
  const [next] = await syncSafetyChecks(db, vehicleId, date);
  expect(next.logsSinceCheck).toBe(0);
  expect(next.due).toBe(false);
  expect(next.reminderId).toBe(tire.reminderId);
  expect((await getReminderById(db, tire.reminderId!))?.completedCount).toBe(1);
  expect(await getMaintenanceRecords(db, vehicleId)).toHaveLength(1);
  await addLogs(3);
  expect((await syncSafetyChecks(db, vehicleId, date))[0].due).toBe(true);
});
it('rolls back log, reminder and counter changes on a reset failure', async () => {
  const [tire] = await syncSafetyChecks(db, vehicleId, date);
  await addLogs(3);
  await syncSafetyChecks(db, vehicleId, date);
  await db.execAsync(
    "CREATE TRIGGER reject_reset BEFORE UPDATE OF last_checked_at ON safety_check_plans BEGIN SELECT RAISE(ABORT, 'reset failed'); END;",
  );
  await expect(
    createLogAndCompleteReminder(
      db,
      { reminderId: tire.reminderId, vehicleId, odometer: 0, date },
      (tx) =>
        createMaintenance(tx, {
          vehicleId,
          date,
          serviceType: 'Tires',
          cost: 0,
          description: null,
        }),
    ),
  ).rejects.toThrow('reset failed');
  expect(await getMaintenanceRecords(db, vehicleId)).toHaveLength(0);
  expect((await getReminderById(db, tire.reminderId!))?.completedCount).toBe(0);
  expect((await syncSafetyChecks(db, vehicleId, date))[0].logsSinceCheck).toBe(
    3,
  );
});
it('does not recreate a deleted check reminder and can resume through interval settings', async () => {
  const [tire] = await syncSafetyChecks(db, vehicleId, date);
  await deleteReminder(db, tire.reminderId!);
  expect((await syncSafetyChecks(db, vehicleId, date))[0].enabled).toBe(false);
  expect(await getActiveReminders(db, vehicleId)).toHaveLength(0);
  await configureSafetyCheck(db, tire.id, 5, 20);
  const [resumed] = await syncSafetyChecks(db, vehicleId, date);
  expect(resumed.enabled).toBe(true);
  expect(resumed.logInterval).toBe(5);
  expect(await getActiveReminders(db, vehicleId)).toHaveLength(0);
});
it('rejects invalid intervals without changing a check', async () => {
  const [tire] = await syncSafetyChecks(db, vehicleId, date);
  await expect(configureSafetyCheck(db, tire.id, 0, 30)).rejects.toThrow();
  await expect(configureSafetyCheck(db, tire.id, 3, 1.5)).rejects.toThrow();
  expect((await syncSafetyChecks(db, vehicleId, date))[0].logInterval).toBe(3);
});
it('deleting older logs cannot consume the next check interval', async () => {
  await addLogs(2);
  const old = await getExpenses(db, vehicleId);
  await syncSafetyChecks(db, vehicleId, date);
  await db.runAsync('DELETE FROM expenses WHERE id = ?', old[0].id);
  await addLogs(3);
  expect((await syncSafetyChecks(db, vehicleId, date))[0].logsSinceCheck).toBe(
    3,
  );
});
