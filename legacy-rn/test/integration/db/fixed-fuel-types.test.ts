import { beforeEach, afterEach, it, expect } from '@jest/globals';
import { migratedDatabase, seedVehicle } from '../../support/factory';
import {
  closeTestDatabase,
  type TestDatabase,
} from '../../support/sqlite-adapter';
import { addListItem, renameListItem, deleteListItem } from '@/db/lists';
import { createFuelLog, getFuelLogs } from '@/db/fuelLogs';
let db: TestDatabase;
let fuelId: number;
beforeEach(async () => {
  db = await migratedDatabase();
  fuelId = (await db.getFirstAsync<{ id: number }>(
    "SELECT id FROM data_lists WHERE category='fuel_type' AND name='Diesel'",
  ))!.id;
});
afterEach(async () => closeTestDatabase(db));
it('rejects adding fuel types', async () => {
  await expect(addListItem(db, 'fuel_type', 'Custom fuel')).rejects.toThrow(
    'predefined',
  );
  expect(
    await db.getFirstAsync(
      "SELECT id FROM data_lists WHERE name = 'Custom fuel'",
    ),
  ).toBeNull();
});
it('rejects renaming or deleting a fuel type, even without a category argument', async () => {
  await expect(
    renameListItem(db, fuelId, 'Renamed', 'fuel_type'),
  ).rejects.toThrow('predefined');
  await expect(renameListItem(db, fuelId, 'Renamed')).rejects.toThrow(
    'predefined',
  );
  await expect(deleteListItem(db, fuelId)).rejects.toThrow('predefined');
  expect(
    await db.getFirstAsync('SELECT name FROM data_lists WHERE id = ?', fuelId),
  ).toEqual({ name: 'Diesel' });
});
it('keeps other application assets editable', async () => {
  const place = await addListItem(db, 'place', 'West station');
  expect(
    (await renameListItem(db, place!.id, 'East station', 'place'))?.name,
  ).toBe('East station');
  await deleteListItem(db, place!.id, 'place');
  expect(
    await db.getFirstAsync('SELECT id FROM data_lists WHERE id = ?', place!.id),
  ).toBeNull();
});
it('does not alter historical fuel records', async () => {
  const vehicleId = await seedVehicle(db);
  await createFuelLog(db, {
    vehicleId,
    date: '2026-10-27',
    odometer: 100,
    liters: 10,
    cost: 20,
    pricePerLiter: 2,
    station: null,
    fullTank: true,
    fuelType: 'Diesel',
  });
  await expect(deleteListItem(db, fuelId, 'fuel_type')).rejects.toThrow(
    'predefined',
  );
  expect((await getFuelLogs(db, vehicleId))[0].fuelType).toBe('Diesel');
});
