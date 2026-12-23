import { afterEach, beforeEach, expect, it } from '@jest/globals';
import { migratedDatabase, seedVehicle } from '../../support/factory';
import {
  closeTestDatabase,
  type TestDatabase,
} from '../../support/sqlite-adapter';
import { createDriver, deleteDriver, getDriverUsage } from '@/db/drivers';
let db: TestDatabase;
beforeEach(async () => {
  db = await migratedDatabase();
});
afterEach(async () => closeTestDatabase(db));
it('preserves every linked log and its driver name, including income, while unlinking the deleted driver', async () => {
  const vehicle = await seedVehicle(db);
  const driver = (await createDriver(db, { name: 'Alex' }))!;
  await db.runAsync(
    'UPDATE vehicles SET driver_id = ? WHERE id = ?',
    driver.id,
    vehicle,
  );
  await db.runAsync(
    'INSERT INTO vehicle_drivers (vehicle_id,driver_id) VALUES (?,?)',
    vehicle,
    driver.id,
  );
  await db.runAsync(
    "INSERT INTO expenses (vehicle_id,category,amount,driver_id,notes) VALUES (?,'Parking',25,?,'Original note')",
    vehicle,
    driver.id,
  );
  for (const table of ['routes', 'maintenance_records', 'incomes']) {
    await db.runAsync(
      `INSERT INTO ${table} (vehicle_id,driver_id) VALUES (?,?)`,
      vehicle,
      driver.id,
    );
  }
  await db.runAsync(
    'INSERT INTO readings (vehicle_id,driver_id,odometer) VALUES (?,?,100)',
    vehicle,
    driver.id,
  );
  expect(await getDriverUsage(db, driver.id)).toMatchObject({
    routes: 1,
    expenses: 1,
    services: 1,
    readings: 1,
    incomes: 1,
    vehicles: 1,
  });
  await deleteDriver(db, driver.id);
  for (const table of [
    'routes',
    'expenses',
    'maintenance_records',
    'readings',
    'incomes',
  ]) {
    const row = await db.getFirstAsync<{
      driver_id: number | null;
      notes: string;
    }>(`SELECT driver_id,notes FROM ${table}`);
    expect(row?.driver_id).toBeNull();
    expect(row?.notes).toContain('Driver: Alex');
  }
  expect(
    await db.getFirstAsync('SELECT * FROM drivers WHERE id = ?', driver.id),
  ).toBeNull();
  expect(await db.getFirstAsync('SELECT * FROM vehicle_drivers')).toBeNull();
  expect(
    await db.getFirstAsync(
      'SELECT driver_id FROM vehicles WHERE id = ?',
      vehicle,
    ),
  ).toEqual({ driver_id: null });
  expect(await db.getFirstAsync('SELECT amount,notes FROM expenses')).toEqual({
    amount: 25,
    notes: 'Original note\nDriver: Alex',
  });
});
it('rolls back unlinking if driver deletion fails', async () => {
  const vehicle = await seedVehicle(db);
  const driver = (await createDriver(db, { name: 'Alex' }))!;
  await db.runAsync(
    'INSERT INTO incomes (vehicle_id,driver_id,amount) VALUES (?,?,50)',
    vehicle,
    driver.id,
  );
  await db.execAsync(
    "CREATE TRIGGER reject_driver_delete BEFORE DELETE ON drivers BEGIN SELECT RAISE(ABORT, 'test failure'); END;",
  );
  await expect(deleteDriver(db, driver.id)).rejects.toThrow();
  expect(
    await db.getFirstAsync('SELECT driver_id,notes,amount FROM incomes'),
  ).toEqual({ driver_id: driver.id, notes: null, amount: 50 });
});
