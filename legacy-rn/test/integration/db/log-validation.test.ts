import { createMaintenance, getMaintenanceById } from '@/db/maintenance';
import { afterEach, beforeEach, expect, it } from '@jest/globals';
import { migratedDatabase, seedVehicle } from '../../support/factory';
import {
  closeTestDatabase,
  type TestDatabase,
} from '../../support/expo-sqlite-shim';
import { createFuelLog } from '@/db/fuelLogs';
import { loadValidationHistory } from '@/db/logValidation';
import { checkLog } from '@/utils/log-validation';
let db: TestDatabase;
let vehicleId: number;
beforeEach(async () => {
  db = await migratedDatabase();
  vehicleId = await seedVehicle(db);
});
afterEach(async () => {
  await closeTestDatabase(db);
});
it('checks persisted fuel with comparable unit prices and quantities', async () => {
  for (let i = 0; i < 5; i++)
    await createFuelLog(db, {
      vehicleId,
      date: `2026-10-${10 + i}`,
      odometer: 100 + i,
      liters: 40,
      cost: 80,
      pricePerLiter: 2,
      fullTank: true,
      station: null,
      fuelType: 'Gasoline',
    });
  const history = await loadValidationHistory(db, vehicleId);
  const issues = checkLog(
    {
      kind: 'fuel',
      vehicleId,
      date: '2026-10-27',
      category: 'Gasoline',
      quantity: 120,
      unitPrice: 5,
      amount: 600,
      odometer: 200,
    },
    history,
    '2026-10-27',
  );
  expect(
    issues.filter((i) => i.code === 'unusualValue').map((i) => i.field),
  ).toEqual(['amount', 'quantity', 'unitPrice']);
});
it('creates acknowledgement storage idempotently and removes it with the vehicle', async () => {
  await db.runAsync(
    'INSERT INTO log_validation_acknowledgements (vehicle_id,kind,draft_json,warnings_json) VALUES (?,?,?,?)',
    vehicleId,
    'fuel',
    '{}',
    '[]',
  );
  expect(
    await db.getFirstAsync(
      'SELECT count(*) AS n FROM log_validation_acknowledgements',
    ),
  ).toEqual({ n: 1 });
  await db.runAsync('DELETE FROM vehicles WHERE id = ?', vehicleId);
  expect(
    await db.getFirstAsync(
      'SELECT count(*) AS n FROM log_validation_acknowledgements',
    ),
  ).toEqual({ n: 0 });
});

it('preserves an explicit zero service total despite retained parts and labor costs', async () => {
  const record = await createMaintenance(db, {
    vehicleId,
    date: '2026-10-29',
    type: 'preventive',
    serviceType: 'Oil',
    description: null,
    cost: 0,
    totalCost: 0,
    partsCost: 60,
    laborCost: 40,
    discount: 100,
  });
  const saved = await getMaintenanceById(db, record!.id);
  expect(saved?.totalCost).toBe(0);
  expect(saved?.discount).toBe(100);
});
