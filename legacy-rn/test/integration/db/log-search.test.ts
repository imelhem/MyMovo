import { beforeEach, afterEach, it, expect } from '@jest/globals';
import { migratedDatabase, seedVehicle } from '../../support/factory';
import {
  closeTestDatabase,
  type TestDatabase,
} from '../../support/expo-sqlite-shim';
import { createFuelLog } from '@/db/fuelLogs';
import { createDriver } from '@/db/drivers';
import { createExpense } from '@/db/expenses';
import { createRoute } from '@/db/routes';
import { loadActivity } from '@/db/activity';
import { matchesTimelineItem } from '@/utils/record-filter';
let db: TestDatabase;
let vehicleId: number;
beforeEach(async () => {
  db = await migratedDatabase();
  vehicleId = await seedVehicle(db);
});
afterEach(async () => closeTestDatabase(db));
it('matches gas station, charging station, network and numeric details without unrelated results', async () => {
  await createFuelLog(db, {
    vehicleId,
    date: '2026-10-27',
    odometer: 15000,
    liters: 40,
    cost: 80,
    pricePerLiter: 2,
    fullTank: true,
    station: 'Shell Central',
  });
  await createFuelLog(db, {
    vehicleId,
    date: '2026-10-28',
    odometer: 15100,
    liters: 0,
    cost: 20,
    pricePerLiter: null,
    fullTank: false,
    station: null,
    chargingStation: 'North Plaza',
    chargingNetwork: 'Volt Network',
    chargingKwh: 25,
    fuelType: 'Electric',
  });
  const items = await loadActivity(db, vehicleId);
  expect(
    items.filter((i) => matchesTimelineItem(i, 'shell central ٤٠')),
  ).toHaveLength(1);
  expect(
    items.filter((i) => matchesTimelineItem(i, 'north plaza volt')),
  ).toHaveLength(1);
  expect(items.filter((i) => matchesTimelineItem(i, '15,000'))).toHaveLength(1);
  expect(
    items.filter((i) => matchesTimelineItem(i, 'nonexistent station')),
  ).toHaveLength(0);
});
it('resolves driver and place names for expenses and trips, and searches line items', async () => {
  const driver = await createDriver(db, { name: 'Rami Driver' });
  const place = await db.runAsync(
    "INSERT INTO data_lists(category,name) VALUES ('place', 'Café West')",
  );
  await createExpense(db, {
    vehicleId,
    date: '2026-10-27',
    category: 'Parking',
    categories: ['Parking'],
    items: [{ category: 'Parking', amount: 15 }],
    amount: 15,
    description: null,
    driverId: driver!.id,
    locationId: place.lastInsertRowId,
    paymentMethod: 'Visa',
  });
  await createRoute(db, {
    vehicleId,
    startDate: '2026-10-27',
    endDate: '2026-10-27',
    originPlaceId: place.lastInsertRowId,
    driverId: driver!.id,
    routeType: 'freight',
    contractor: 'Acme Logistics',
    weight: 350,
    reason: 'Delivery',
  });
  const items = await loadActivity(db, vehicleId);
  expect(items.filter((i) => matchesTimelineItem(i, 'rami cafe'))).toHaveLength(
    2,
  );
  expect(
    items.filter((i) => matchesTimelineItem(i, 'Visa Parking 15')),
  ).toHaveLength(1);
  expect(
    items.filter((i) => matchesTimelineItem(i, 'acme 350 delivery')),
  ).toHaveLength(1);
});
