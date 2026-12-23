/* global beforeEach, afterEach, it, expect */
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { migratedDatabase, seedVehicle } from '../../support/factory';
import {
  closeTestDatabase,
  type TestDatabase,
} from '../../support/sqlite-adapter';
const query = (name: string) =>
  readFileSync(
    join(
      process.cwd(),
      `native/vehicle-widget/assets/vehicle_widget_${name}.sql`,
    ),
    'utf8',
  );
let db: TestDatabase;
let first: number;
let second: number;
beforeEach(async () => {
  db = await migratedDatabase();
  first = await seedVehicle(db, { name: 'First', odometer: 1000 });
  second = await seedVehicle(db, { name: 'Second', odometer: 2000 });
});
afterEach(() => closeTestDatabase(db));
const next = (id: number, odometer: number) =>
  db.getFirstAsync<{ title: string }>(
    query('reminder'),
    odometer,
    id,
    odometer,
    id,
  );
it('lists active cars only, retaining each car id and plate for widget setup', async () => {
  await db.runAsync(
    'UPDATE vehicles SET license_plate = ? WHERE id = ?',
    'ABC-123',
    first,
  );
  await db.runAsync('UPDATE vehicles SET is_active = 0 WHERE id = ?', second);
  expect(await db.getAllAsync(query('vehicles'))).toEqual([
    expect.objectContaining({
      id: first,
      label: 'First',
      license_plate: 'ABC-123',
    }),
  ]);
});
it('scopes each widget reminder to its own selected car', async () => {
  await db.runAsync(
    "INSERT INTO reminders(vehicle_id,title,status,due_date) VALUES (?,?,'pending','2099-01-01')",
    first,
    'First task',
  );
  await db.runAsync(
    "INSERT INTO reminders(vehicle_id,title,status,due_date) VALUES (?,?,'pending','2000-01-01')",
    second,
    'Second task',
  );
  expect((await next(first, 1000))?.title).toBe('First task');
  expect((await next(second, 2000))?.title).toBe('Second task');
});
it('prioritizes overdue tasks and excludes completed reminders', async () => {
  for (const [name, status, date] of [
    ['Done', 'done', '1999-01-01'],
    ['Future', 'pending', '2099-01-01'],
    ['Overdue', 'pending', '2000-01-01'],
  ])
    await db.runAsync(
      'INSERT INTO reminders(vehicle_id,title,status,due_date) VALUES (?,?,?,?)',
      first,
      name,
      status,
      date,
    );
  expect((await next(first, 1000))?.title).toBe('Overdue');
});
it('includes recurring service schedules without duplicating their generated reminders', async () => {
  await db.runAsync(
    "INSERT INTO maintenance_schedules(vehicle_id,name,next_due_distance,distance_interval) VALUES (?, 'Oil service',900,1000)",
    first,
  );
  await db.runAsync(
    "INSERT INTO reminders(vehicle_id,title,status,description,due_odometer) VALUES (?, 'Duplicate bridge', 'pending', '[schedule:1]', 800)",
    first,
  );
  expect((await next(first, 1000))?.title).toBe('Oil service');
});
it('handles empty and deleted vehicle data without choosing a different car', async () => {
  expect(await next(first, 1000)).toBeNull();
  await db.runAsync('DELETE FROM vehicles WHERE id = ?', first);
  const list = await db.getAllAsync<{ id: number }>(query('vehicles'));
  expect(list.map((v) => v.id)).toEqual([second]);
  expect(await next(first, 1000)).toBeNull();
});

it('bounds the reminders widget list and excludes another car', async () => {
  for (let i = 0; i < 5; i++)
    await db.runAsync(
      "INSERT INTO reminders(vehicle_id,title,status,due_date) VALUES (?,?,'pending','2099-01-01')",
      first,
      `Task ${i}`,
    );
  await db.runAsync(
    "INSERT INTO reminders(vehicle_id,title,status,due_date) VALUES (?,?,'pending','1999-01-01')",
    second,
    'Other car',
  );
  const sql = readFileSync(
    join(process.cwd(), 'native/vehicle-widget/assets/widget_reminders.sql'),
    'utf8',
  );
  const result = await db.getAllAsync<{ title: string }>(
    sql,
    1000,
    first,
    1000,
    first,
  );
  expect(result).toHaveLength(2);
  expect(result.map((row) => row.title)).toEqual(['Task 0', 'Task 1']);
});
