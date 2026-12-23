/**
 * Vehicle scope tests for the list getters.
 *
 * The Reports Center needs an "All vehicles" scope. Every getter therefore
 * accepts `vehicleId: number | null`, where null means "no vehicle filter".
 * The SQL is `WHERE (? IS NULL OR vehicle_id = ?)`, so the behaviour worth
 * pinning is:
 *
 *   - a number behaves EXACTLY as it did before (no regression for the many
 *     existing callers, including every form screen);
 *   - null returns rows for every vehicle;
 *   - rows for a third, unselected vehicle are never leaked into a filtered
 *     result.
 *
 * Asserted against real SQLite rather than a mocked query builder, because the
 * whole point is how SQLite evaluates the placeholder.
 */
import { getExpenses, type Expense } from '@/db/expenses';
import { getFuelLogs, type FuelLog } from '@/db/fuelLogs';
import { getIncomes } from '@/db/incomes';
import { getMaintenanceRecords } from '@/db/maintenance';
import { getReadings } from '@/db/readings';
import { getRoutes } from '@/db/routes';
import {
  closeTestDatabase,
  type TestDatabase,
} from '../../support/expo-sqlite-shim';
import { migratedDatabase, seedVehicle } from '../../support/factory';

let db: TestDatabase;
let van: number;
let car: number;
let truck: number;

beforeEach(async () => {
  db = await migratedDatabase();
  van = await seedVehicle(db, { name: 'Van' });
  car = await seedVehicle(db, { name: 'Car' });
  truck = await seedVehicle(db, { name: 'Truck' });

  for (const [vehicleId, tag] of [
    [van, 'v'],
    [car, 'c'],
    [truck, 't'],
  ] as const) {
    await db.runAsync(
      `INSERT INTO fuel_logs (vehicle_id, date, odometer, liters, cost, price_per_liter, full_tank, station)
       VALUES (?, '2026-09-01', ?, ?, ?, ?, 1, ?)`,
      vehicleId,
      1000,
      10,
      50,
      5,
      tag,
    );
    await db.runAsync(
      `INSERT INTO expenses (vehicle_id, date, category, amount, discount)
       VALUES (?, '2026-09-01', ?, ?, 0)`,
      vehicleId,
      `cat-${tag}`,
      20,
    );
    await db.runAsync(
      `INSERT INTO maintenance_records (vehicle_id, date, title, type, total_cost)
       VALUES (?, '2026-09-01', ?, 'preventive', ?)`,
      vehicleId,
      `svc-${tag}`,
      30,
    );
    await db.runAsync(
      `INSERT INTO incomes (vehicle_id, date, source, amount)
       VALUES (?, '2026-09-01', ?, ?)`,
      vehicleId,
      `src-${tag}`,
      40,
    );
    await db.runAsync(
      `INSERT INTO routes (vehicle_id, route_type, start_date, end_date, distance, income, driver_pay)
       VALUES (?, 'trip', '2026-09-01', '2026-09-01', ?, ?, 0)`,
      vehicleId,
      100,
      60,
    );
    await db.runAsync(
      `INSERT INTO readings (vehicle_id, date, odometer) VALUES (?, '2026-09-01', ?)`,
      vehicleId,
      1000,
    );
  }
});

afterEach(async () => {
  await closeTestDatabase(db);
});

/** Station tag per row, which identifies the vehicle it belongs to. */
const fuelStations = (logs: FuelLog[]) => logs.map((log) => log.station).sort();

describe('getFuelLogs', () => {
  it('returns every vehicle when the scope is null', async () => {
    expect(await getFuelLogs(db, null)).toHaveLength(3);
  });

  it('returns only the selected vehicle when given an id', async () => {
    expect(await getFuelLogs(db, van)).toHaveLength(1);
    expect(fuelStations(await getFuelLogs(db, van))).toEqual(['v']);
  });

  it('does not change behaviour for an existing caller', async () => {
    // Same rows as before the widening: exactly one vehicle's worth.
    const forVan = await getFuelLogs(db, van);
    expect(forVan.every((log) => log.vehicleId === van)).toBe(true);
  });
});

describe('the other scoped getters', () => {
  it('getExpenses honours both scopes', async () => {
    const all = await getExpenses(db, null);
    expect(all).toHaveLength(3);
    const mine = await getExpenses(db, car);
    expect(mine).toHaveLength(1);
    expect(mine.every((e: Expense) => e.vehicleId === car)).toBe(true);
  });

  it('getMaintenanceRecords honours both scopes', async () => {
    expect(await getMaintenanceRecords(db, null)).toHaveLength(3);
    const mine = await getMaintenanceRecords(db, truck);
    expect(mine).toHaveLength(1);
    expect(mine.every((r) => r.vehicleId === truck)).toBe(true);
  });

  it('getIncomes honours both scopes', async () => {
    expect(await getIncomes(db, null)).toHaveLength(3);
    expect(await getIncomes(db, van)).toHaveLength(1);
  });

  it('getRoutes honours both scopes', async () => {
    expect(await getRoutes(db, null)).toHaveLength(3);
    expect(await getRoutes(db, car)).toHaveLength(1);
  });

  it('getReadings honours both scopes', async () => {
    expect(await getReadings(db, null)).toHaveLength(3);
    expect(await getReadings(db, car)).toHaveLength(1);
  });
});
