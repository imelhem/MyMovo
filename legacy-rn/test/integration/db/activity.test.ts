import { afterEach, beforeEach, expect, it } from '@jest/globals';
import {
  ACTIVITY_KINDS,
  loadActivity,
  activityDateTime,
  activityEditRoute,
  activityViewRoute,
  activityId,
  deleteActivity,
  type TimelineItem,
} from '@/db/activity';
import { createFuelLog } from '@/db/fuelLogs';
import { createExpense } from '@/db/expenses';
import { createMaintenance } from '@/db/maintenance';
import { createReminder } from '@/db/reminders';
import { createReading } from '@/db/readings';
import { createRoute } from '@/db/routes';
import { createIncome } from '@/db/incomes';
import { createChecklistRun } from '@/db/checklists';
import { matchesTimelineItem } from '@/utils/record-filter';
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
  vehicleId = await seedVehicle(db, { name: 'Activity test' });
  await createFuelLog(db, {
    vehicleId,
    date,
    time: '10:01',
    odometer: 101,
    liters: 10,
    cost: 20,
    pricePerLiter: 2,
    fullTank: true,
    station: 'Test station',
  });
  await createExpense(db, {
    vehicleId,
    date,
    time: '10:02',
    category: 'Parking',
    amount: 5,
    description: 'Meter parking',
  });
  await createMaintenance(db, {
    vehicleId,
    date,
    time: '10:03',
    serviceType: 'Oil',
    cost: 10,
    description: null,
  });
  const reminder = await createReminder(db, {
    vehicleId,
    title: 'Tire check',
    dueDate: '2027-01-01',
  });
  await db.runAsync(
    'UPDATE reminders SET created_at = ? WHERE id = ?',
    new Date(2026, 9, 26, 10, 4, 0).toISOString(),
    reminder!.id,
  );
  await createReading(db, {
    vehicleId,
    date,
    time: '10:05',
    odometer: 105,
    notes: 'Monthly meter',
  });
  await createRoute(db, {
    vehicleId,
    routeType: 'trip',
    startDate: date,
    endDate: date,
    endTime: '10:06',
    distance: 10,
    reason: 'Client delivery',
  });
  await createChecklistRun(db, {
    vehicleId,
    date,
    time: '10:07',
    items: [{ label: 'Check tires', checked: false }],
  });
  await createIncome(db, {
    vehicleId,
    date,
    time: '10:08',
    source: 'Freight contract',
    amount: 50,
    paymentMethod: 'Cash',
  });
});
afterEach(async () => closeTestDatabase(db));
it('loads every logging type in one vehicle-scoped chronological feed', async () => {
  const other = await seedVehicle(db, { name: 'Other' });
  await createIncome(db, {
    vehicleId: other,
    date,
    source: 'Other vehicle',
    amount: 5,
  });
  const items = await loadActivity(db, vehicleId);
  expect(items.map((item) => item.kind)).toEqual([
    'income',
    'checklist',
    'route',
    'reading',
    'reminder',
    'service',
    'expense',
    'fuel',
  ]);
  expect(
    new Set(items.map((item) => `${item.kind}-${activityId(item)}`)).size,
  ).toBe(8);
  expect(await loadActivity(db, other)).toEqual([
    expect.objectContaining({ kind: 'income' }),
  ]);
});
it('keeps incomplete checklists and both open and completed reminders', async () => {
  await createReminder(db, {
    vehicleId,
    title: 'Done reminder',
    status: 'done',
  });
  const items = await loadActivity(db, vehicleId);
  const check = items.find((item) => item.kind === 'checklist');
  expect(check?.kind === 'checklist' && check.run.items[0].checked).toBe(false);
  expect(
    items
      .flatMap((item) =>
        item.kind === 'reminder' ? [item.reminder.status] : [],
      )
      .sort(),
  ).toEqual(['done', 'pending']);
});
it('dates reminder activity by its creation, not its future deadline', async () => {
  const item = (await loadActivity(db, vehicleId)).find(
    (item) => item.kind === 'reminder',
  )!;
  expect(activityDateTime(item)).toBe('2026-10-26 10:04:00');
});
it('routes every type to the correct details and edit screen', async () => {
  const expected = {
    fuel: '/fuel-log-form',
    expense: '/expense-form',
    service: '/maintenance-form',
    reminder: '/reminder-form',
    reading: '/reading-form',
    route: '/route-form',
    checklist: '/checklist-run',
    income: '/income-form',
  };
  for (const item of await loadActivity(db, vehicleId)) {
    expect(activityEditRoute(item).pathname).toBe(expected[item.kind]);
    expect(activityViewRoute(item)).toEqual(
      item.kind === 'reminder'
        ? {
            pathname: '/maintenance/reminders',
            params: {
              reminderId: String(item.reminder.id),
              vehicleId: String(vehicleId),
            },
          }
        : {
            pathname: '/log-view',
            params: { kind: item.kind, id: String(activityId(item)) },
          },
    );
  }
});
it('searches all newly added activity kinds without treating them as checklists', async () => {
  const items = await loadActivity(db, vehicleId);
  const find = (kind: TimelineItem['kind']) =>
    items.find((item) => item.kind === kind)!;
  expect(matchesTimelineItem(find('reminder'), 'tire check')).toBe(true);
  expect(matchesTimelineItem(find('reading'), 'monthly meter')).toBe(true);
  expect(matchesTimelineItem(find('route'), 'client delivery')).toBe(true);
  expect(matchesTimelineItem(find('income'), 'freight contract')).toBe(true);
  expect(matchesTimelineItem(find('income'), 'cash')).toBe(true);
  expect(matchesTimelineItem(find('income'), 'unmatched phrase')).toBe(false);
});
it.each(ACTIVITY_KINDS)('deletes only the selected %s record', async (kind) => {
  const before = await loadActivity(db, vehicleId);
  const item = before.find((item) => item.kind === kind)!;
  await deleteActivity(db, item);
  const after = await loadActivity(db, vehicleId);
  expect(after).toHaveLength(before.length - 1);
  expect(
    after.some(
      (entry) => entry.kind === kind && activityId(entry) === activityId(item),
    ),
  ).toBe(false);
});
