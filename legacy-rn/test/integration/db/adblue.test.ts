import { afterEach, beforeEach, expect, it } from '@jest/globals';
import { migratedDatabase, seedVehicle } from '../../support/factory';
import {
  closeTestDatabase,
  type TestDatabase,
} from '../../support/expo-sqlite-shim';
import { createVehicle, updateVehicle, getVehicleById } from '@/db/vehicles';
import { syncSafetyChecks, configureSafetyCheck } from '@/db/safetyChecks';
import { getReminderById } from '@/db/reminders';
import { createExpense } from '@/db/expenses';
import { createMaintenance } from '@/db/maintenance';
import { createLogAndCompleteReminder } from '@/db/reminderLogging';
let db: TestDatabase;
const today = '2026-10-27';
beforeEach(async () => {
  db = await migratedDatabase();
});
afterEach(async () => closeTestDatabase(db));
it.each(['Diesel', 'Hybrid Diesel'])(
  'persists AdBlue and enrolls one check for %s',
  async (fuelType) => {
    const vehicle = await createVehicle(db, {
      make: 'Test',
      model: 'Diesel',
      fuelType,
      hasAdblue: true,
    });
    expect(vehicle?.hasAdblue).toBe(true);
    const plans = await syncSafetyChecks(db, vehicle!.id, today);
    expect(plans).toHaveLength(4);
    const plan = plans.find((p) => p.kind === 'adblue')!;
    expect(plan).toMatchObject({
      logInterval: 3,
      dayInterval: 30,
      enabled: true,
    });
    expect(await getReminderById(db, plan.reminderId!)).toMatchObject({
      title: 'AdBlue level check',
      dueDate: '2026-11-26',
      category: 'AdBlue',
    });
    await syncSafetyChecks(db, vehicle!.id, today);
    expect(
      await db.getFirstAsync(
        "SELECT COUNT(*) AS n FROM safety_check_plans WHERE kind = 'adblue'",
      ),
    ).toEqual({ n: 1 });
  },
);
it('does not enroll unconfirmed diesel or non-diesel vehicles', async () => {
  for (const fuelType of ['Diesel', 'Gasoline', 'Electric']) {
    const vehicle = await createVehicle(db, {
      make: 'Test',
      model: 'Test',
      fuelType,
      hasAdblue: fuelType !== 'Diesel',
    });
    expect(vehicle?.hasAdblue).toBe(false);
    expect(
      (await syncSafetyChecks(db, vehicle!.id, today)).map((p) => p.kind),
    ).not.toContain('adblue');
  }
});
it('removes the built-in reminder when disabled and can re-enable it', async () => {
  const id = await seedVehicle(db);
  await updateVehicle(db, id, {
    make: 'Test',
    model: 'Diesel',
    fuelType: 'Diesel',
    hasAdblue: true,
  });
  const first = (await syncSafetyChecks(db, id, today)).find(
    (p) => p.kind === 'adblue',
  )!;
  await updateVehicle(db, id, {
    make: 'Test',
    model: 'Diesel',
    hasAdblue: false,
  });
  expect(
    (await syncSafetyChecks(db, id, today)).map((p) => p.kind),
  ).not.toContain('adblue');
  expect(await getReminderById(db, first.reminderId!)).toBeNull();
  await updateVehicle(db, id, {
    make: 'Test',
    model: 'Diesel',
    hasAdblue: true,
  });
  expect((await syncSafetyChecks(db, id, today)).map((p) => p.kind)).toContain(
    'adblue',
  );
  await updateVehicle(db, id, {
    make: 'Test',
    model: 'Diesel',
    fuelType: 'Gasoline',
  });
  expect((await getVehicleById(db, id))?.hasAdblue).toBe(false);
  expect(
    (await syncSafetyChecks(db, id, today)).map((p) => p.kind),
  ).not.toContain('adblue');
});
it('becomes due after logs and resets only with a saved check', async () => {
  const id = await seedVehicle(db);
  await updateVehicle(db, id, {
    make: 'Test',
    model: 'Diesel',
    fuelType: 'Diesel',
    hasAdblue: true,
  });
  const first = (await syncSafetyChecks(db, id, today)).find(
    (p) => p.kind === 'adblue',
  )!;
  for (let i = 0; i < 3; i++)
    await createExpense(db, {
      vehicleId: id,
      date: today,
      category: 'Parking',
      amount: 2,
      description: null,
    });
  expect(
    (await syncSafetyChecks(db, id, today)).find((p) => p.kind === 'adblue')
      ?.due,
  ).toBe(true);
  await createLogAndCompleteReminder(
    db,
    {
      reminderId: first.reminderId,
      vehicleId: id,
      date: today,
      odometer: null,
    },
    (tx) =>
      createMaintenance(tx, {
        vehicleId: id,
        date: today,
        serviceType: 'AdBlue',
        cost: 0,
        description: null,
      }),
  );
  expect(
    (await syncSafetyChecks(db, id, today)).find((p) => p.kind === 'adblue'),
  ).toMatchObject({ logsSinceCheck: 0, due: false });
  await configureSafetyCheck(db, first.id, 5, 20);
  expect(
    (await syncSafetyChecks(db, id, today)).find((p) => p.kind === 'adblue'),
  ).toMatchObject({ logInterval: 5, dayInterval: 20 });
});
