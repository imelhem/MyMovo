import { beforeEach, afterEach, expect, it, jest } from '@jest/globals';
import { migratedDatabase } from '../../support/factory';
import {
  closeTestDatabase,
  type TestDatabase,
} from '../../support/sqlite-adapter';
import { getExpenses } from '@/db/expenses';
import { getMaintenanceRecords } from '@/db/maintenance';
import { getFuelLogs } from '@/db/fuelLogs';
import { getIncomes } from '@/db/incomes';
import { getReadings } from '@/db/readings';
import { getRoutes } from '@/db/routes';
let db: TestDatabase;
const bounds = { from: '2026-10-01', to: '2026-10-31' };
beforeEach(async () => {
  db = await migratedDatabase();
  await db.runAsync(
    "INSERT INTO vehicles (make,model) VALUES ('A','1'),('B','2')",
  );
});
afterEach(() => closeTestDatabase(db));
it('filters every dated report domain in SQL and preserves vehicle scope', async () => {
  for (const vehicle of [1, 2])
    for (const date of [
      '2026-09-30',
      '2026-10-01',
      '2026-10-31',
      '2026-11-01',
    ]) {
      await db.runAsync(
        'INSERT INTO fuel_logs (vehicle_id,date,liters,cost) VALUES (?,?,1,1)',
        vehicle,
        date,
      );
      await db.runAsync(
        "INSERT INTO expenses (vehicle_id,date,category,amount) VALUES (?,?,'Fee',1)",
        vehicle,
        date,
      );
      await db.runAsync(
        'INSERT INTO maintenance_records (vehicle_id,date,cost) VALUES (?,?,1)',
        vehicle,
        date,
      );
      await db.runAsync(
        'INSERT INTO incomes (vehicle_id,date,amount) VALUES (?,?,1)',
        vehicle,
        date,
      );
      await db.runAsync(
        'INSERT INTO readings (vehicle_id,date,odometer) VALUES (?,?,1)',
        vehicle,
        date,
      );
    }
  for (const loader of [
    getExpenses,
    getMaintenanceRecords,
    getFuelLogs,
    getIncomes,
    getReadings,
  ]) {
    expect(await loader(db, 1, bounds)).toHaveLength(2);
    expect(await loader(db, null, bounds)).toHaveLength(4);
    expect(await loader(db, 1)).toHaveLength(4);
  }
});
it('keeps route start/end/creation date semantics, including same-day timestamps', async () => {
  await db.runAsync(
    "INSERT INTO routes (vehicle_id,start_date,end_date,created_at) VALUES (1,'2026-09-01','2026-10-01','2026-09-01 12:00:00'),(1,NULL,NULL,'2026-10-31 23:59:59'),(1,'2026-09-01',NULL,'2026-09-01 12:00:00')",
  );
  expect(await getRoutes(db, 1, bounds)).toHaveLength(2);
  expect(await getRoutes(db, 1)).toHaveLength(3);
});
it('loads large expense and service item sets without exceeding 500 bound IDs per query', async () => {
  for (let i = 0; i < 1101; i++) {
    await db.runAsync(
      "INSERT INTO expenses (vehicle_id,category,amount) VALUES (1,'Fee',1)",
    );
    await db.runAsync(
      "INSERT INTO expense_items (expense_id,category,amount) VALUES (?,'Fee',1)",
      i + 1,
    );
    await db.runAsync(
      "INSERT INTO maintenance_records (vehicle_id,service_type,cost) VALUES (1,'Oil',1)",
    );
    await db.runAsync(
      "INSERT INTO maintenance_items (maintenance_id,service_type,amount) VALUES (?,'Oil',1)",
      i + 1,
    );
  }
  const read = db.getAllAsync.bind(db);
  const spy = jest
    .spyOn(db, 'getAllAsync')
    .mockImplementation(async (sql, ...params) => {
      if (sql.includes(' IN (')) expect(params.length).toBeLessThanOrEqual(500);
      return read(sql, ...params);
    });
  expect(
    (await getExpenses(db, 1)).every((row) => row.items.length === 1),
  ).toBe(true);
  expect(await getMaintenanceRecords(db, 1)).toHaveLength(1101);
  expect(spy.mock.calls.filter(([sql]) => sql.includes(' IN ('))).toHaveLength(
    6,
  );
});
