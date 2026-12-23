/**
 * Smart maintenance schedule tests.
 *
 * Split by layer, because the layers fail differently:
 *
 *  1. ENGINE (pure)  -- the hybrid arithmetic. No DB, no clock. This is where a
 *     bug means a service silently never comes due, so the boundary cases are
 *     exhaustive: exactly-at-threshold, one day either side, mixed units.
 *  2. REPOSITORY (real SQLite) -- the schema, the trigger validation and the
 *     roll-forward on completion.
 *  3. NOTIFICATIONS (real SQLite) -- that one schedule maps to exactly ONE
 *     reminder, forever. Duplicate notifications are the failure mode that
 *     matters, and only a real database proves the reconciliation converges.
 */
import {
  addDays,
  averageInterval,
  computeNextDue,
  daysBetween,
  daysUntilDue,
  effectiveScheduleStatus,
  scheduleTrigger,
  SCHEDULE_TEMPLATES,
  estimateKmPerDay,
} from '@/db/maintenanceScheduleEngine';
import {
  completeMaintenanceSchedule,
  createMaintenanceSchedule,
  deleteMaintenanceSchedule,
  evaluateSchedules,
  getMaintenanceSchedules,
  summarizeMaintenanceSchedules,
  updateMaintenanceSchedule,
  type MaintenanceScheduleInput,
} from '@/db/maintenanceSchedules';
import {
  desiredScheduleReminders,
  reminderScheduleId,
  syncScheduleReminders,
} from '@/db/maintenanceScheduleNotifications';
import { getReminders, type Reminder } from '@/db/reminders';
import {
  closeTestDatabase,
  type TestDatabase,
} from '../../support/expo-sqlite-shim';
import { migratedDatabase, seedVehicle } from '../../support/factory';

const TODAY = '2026-06-01';

// ------------------------------------------------------------- 1. ENGINE ----

describe('scheduleTrigger', () => {
  it('classifies each combination of intervals', () => {
    expect(
      scheduleTrigger({ distanceInterval: 10000, timeIntervalDays: null }),
    ).toBe('distance');
    expect(
      scheduleTrigger({ distanceInterval: null, timeIntervalDays: 180 }),
    ).toBe('date');
    expect(
      scheduleTrigger({ distanceInterval: 10000, timeIntervalDays: 180 }),
    ).toBe('hybrid');
  });

  it('treats zero and negative intervals as not configured', () => {
    // A 0 km interval would otherwise be a service that is overdue forever.
    expect(scheduleTrigger({ distanceInterval: 0, timeIntervalDays: 0 })).toBe(
      'none',
    );
    expect(
      scheduleTrigger({ distanceInterval: -5, timeIntervalDays: null }),
    ).toBe('none');
  });
});

describe('date helpers', () => {
  it('adds days and crosses month and year boundaries', () => {
    expect(addDays('2026-06-01', 30)).toBe('2026-07-01');
    expect(addDays('2026-12-15', 30)).toBe('2027-01-14');
    expect(addDays('2026-03-01', -1)).toBe('2026-02-28');
    expect(addDays('2028-03-01', -1)).toBe('2028-02-29'); // leap year
  });

  it('counts whole days in both directions', () => {
    expect(daysBetween('2026-06-01', '2026-06-11')).toBe(10);
    expect(daysBetween('2026-06-11', '2026-06-01')).toBe(-10);
    expect(daysBetween('2026-06-01', '2026-06-01')).toBe(0);
    expect(daysBetween('nonsense', '2026-06-01')).toBeNull();
  });
});

describe('computeNextDue', () => {
  it('adds the distance interval to the last recorded distance', () => {
    const next = computeNextDue(
      {
        distanceInterval: 10000,
        timeIntervalDays: null,
        lastDistance: 120000,
        lastServiceDate: null,
      },
      125000,
      TODAY,
    );
    expect(next.nextDueDistance).toBe(130000);
    expect(next.nextDueDate).toBeNull();
  });

  it('falls back to the CURRENT odometer when no service has been logged', () => {
    // Otherwise a new schedule would be due at 10,000 km on a 200,000 km car.
    const next = computeNextDue(
      {
        distanceInterval: 10000,
        timeIntervalDays: null,
        lastDistance: null,
        lastServiceDate: null,
      },
      200000,
      TODAY,
    );
    expect(next.nextDueDistance).toBe(210000);
  });

  it('adds the day interval to the last service date', () => {
    const next = computeNextDue(
      {
        distanceInterval: null,
        timeIntervalDays: 180,
        lastDistance: null,
        lastServiceDate: '2026-01-01',
      },
      0,
      TODAY,
    );
    expect(next.nextDueDate).toBe('2026-06-30');
    expect(next.nextDueDistance).toBeNull();
  });

  it('computes both halves for a hybrid schedule', () => {
    const next = computeNextDue(
      {
        distanceInterval: 10000,
        timeIntervalDays: 180,
        lastDistance: 100000,
        lastServiceDate: '2026-01-01',
      },
      100000,
      TODAY,
    );
    expect(next.nextDueDistance).toBe(110000);
    expect(next.nextDueDate).toBe('2026-06-30');
  });
});

describe('effectiveScheduleStatus', () => {
  const base = { distanceInterval: 10000, timeIntervalDays: null };

  it('is NORMAL with plenty of runway on both clocks', () => {
    expect(
      effectiveScheduleStatus(
        { ...base, nextDueDistance: 130000, nextDueDate: null },
        100000,
        TODAY,
      ),
    ).toBe('normal');
  });

  it('is DUE_SOON by distance inside the ratio window', () => {
    // 5% of 10,000 = 500 km, so 500 km remaining is due soon.
    expect(
      effectiveScheduleStatus(
        { ...base, nextDueDistance: 100500, nextDueDate: null },
        100000,
        TODAY,
      ),
    ).toBe('due_soon');
    expect(
      effectiveScheduleStatus(
        { ...base, nextDueDistance: 100501, nextDueDate: null },
        100000,
        TODAY,
      ),
    ).toBe('normal');
  });

  it('is DUE_SOON by date inside the 30-day window', () => {
    const byDate = { distanceInterval: null, timeIntervalDays: 180 };
    expect(
      effectiveScheduleStatus(
        { ...byDate, nextDueDistance: null, nextDueDate: '2026-07-01' },
        0,
        TODAY,
      ),
    ).toBe('due_soon');
    expect(
      effectiveScheduleStatus(
        { ...byDate, nextDueDistance: null, nextDueDate: '2026-07-02' },
        0,
        TODAY,
      ),
    ).toBe('normal');
  });

  it('is OVERDUE past either clock', () => {
    expect(
      effectiveScheduleStatus(
        { ...base, nextDueDistance: 99999, nextDueDate: null },
        100000,
        TODAY,
      ),
    ).toBe('overdue');
    expect(
      effectiveScheduleStatus(
        {
          distanceInterval: null,
          timeIntervalDays: 180,
          nextDueDistance: null,
          nextDueDate: '2026-05-31',
        },
        0,
        TODAY,
      ),
    ).toBe('overdue');
  });

  it('is NORMAL for a schedule with no trigger, never OVERDUE', () => {
    // An unconfigured schedule must not nag.
    expect(
      effectiveScheduleStatus(
        {
          distanceInterval: null,
          timeIntervalDays: null,
          nextDueDistance: 1,
          nextDueDate: '2020-01-01',
        },
        999999,
        TODAY,
      ),
    ).toBe('normal');
  });
});

describe('hybrid: whichever comes first', () => {
  const hybrid = { distanceInterval: 10000, timeIntervalDays: 180 };

  it('becomes due soon when EITHER clock is close', () => {
    // Distance is comfortable, date is 10 days out.
    expect(
      effectiveScheduleStatus(
        { ...hybrid, nextDueDistance: 130000, nextDueDate: '2026-06-11' },
        100000,
        TODAY,
      ),
    ).toBe('due_soon');
    // Date is comfortable, distance is 100 km out.
    expect(
      effectiveScheduleStatus(
        { ...hybrid, nextDueDistance: 100100, nextDueDate: '2027-01-01' },
        100000,
        TODAY,
      ),
    ).toBe('due_soon');
  });

  it('is NORMAL only while BOTH clocks have runway', () => {
    expect(
      effectiveScheduleStatus(
        { ...hybrid, nextDueDistance: 130000, nextDueDate: '2027-01-01' },
        100000,
        TODAY,
      ),
    ).toBe('normal');
  });

  it('is OVERDUE when EITHER clock has passed', () => {
    expect(
      effectiveScheduleStatus(
        { ...hybrid, nextDueDistance: 99000, nextDueDate: '2027-01-01' },
        100000,
        TODAY,
      ),
    ).toBe('overdue');
    expect(
      effectiveScheduleStatus(
        { ...hybrid, nextDueDistance: 130000, nextDueDate: '2026-01-01' },
        100000,
        TODAY,
      ),
    ).toBe('overdue');
  });

  it('reports the SMALLER runway, not whichever field comes first', () => {
    // 5,000 km of distance runway but only 5 days of calendar runway: the
    // calendar wins, and reporting "5,000 km" would hide the real deadline.
    const runway = daysUntilDue(
      {
        distanceInterval: 10000,
        nextDueDistance: 105000,
        nextDueDate: '2026-06-06',
        lastDistance: 10000,
        lastServiceDate: '2026-02-20',
      },
      100000,
      TODAY,
    );
    expect(runway).toBe(5);
  });
});

describe('daysUntilDue', () => {
  it('is zero once the distance target is reached, never negative', () => {
    expect(
      daysUntilDue(
        {
          distanceInterval: 10000,
          nextDueDistance: 99000,
          nextDueDate: null,
          lastDistance: null,
          lastServiceDate: null,
        },
        100000,
        TODAY,
      ),
    ).toBe(0);
  });

  it('is null when neither clock applies', () => {
    expect(
      daysUntilDue(
        {
          distanceInterval: null,
          nextDueDistance: null,
          nextDueDate: null,
          lastDistance: null,
          lastServiceDate: null,
        },
        0,
        TODAY,
      ),
    ).toBeNull();
  });

  it('refuses to invent a km-per-day rate without history', () => {
    // No last-service record means no honest conversion, so the date clock
    // must stand alone rather than a guessed average.
    expect(
      daysUntilDue(
        {
          distanceInterval: 10000,
          nextDueDistance: 120000,
          nextDueDate: '2026-06-11',
          lastDistance: null,
          lastServiceDate: null,
        },
        100000,
        TODAY,
      ),
    ).toBe(10);
    expect(
      estimateKmPerDay({ lastDistance: null, lastServiceDate: null }, TODAY),
    ).toBeNull();
  });

  it('derives km per day from the last service interval', () => {
    // 20,000 km over 100 days.
    expect(
      estimateKmPerDay(
        { lastDistance: 20000, lastServiceDate: '2026-02-20' },
        TODAY,
      ),
    ).toBeCloseTo(20000 / 101, 6);
  });
});

describe('averageInterval', () => {
  it('averages usable values and ignores nulls', () => {
    expect(averageInterval([10000, 20000, null])).toBe(15000);
    expect(averageInterval([null, null])).toBeNull();
    expect(averageInterval([])).toBeNull();
    expect(averageInterval([0, -5])).toBeNull();
  });
});

describe('SCHEDULE_TEMPLATES', () => {
  it('covers all 13 service types plus Custom', () => {
    expect(SCHEDULE_TEMPLATES).toHaveLength(14);
    for (const key of [
      'oil_change',
      'air_filter',
      'fuel_filter',
      'cabin_filter',
      'brake_pads',
      'brake_fluid',
      'coolant',
      'transmission_oil',
      'timing_belt',
      'spark_plugs',
      'battery',
      'tire_rotation',
      'tire_replacement',
      'custom',
    ]) {
      expect(SCHEDULE_TEMPLATES.some((t) => t.key === key)).toBe(true);
    }
  });

  it('gives Custom no interval, so it must be configured by hand', () => {
    const custom = SCHEDULE_TEMPLATES.find((t) => t.key === 'custom');
    expect(custom?.distanceKm).toBeNull();
    expect(custom?.days).toBeNull();
  });

  it('makes oil a hybrid and cabin filter distance-only', () => {
    const oil = SCHEDULE_TEMPLATES.find((t) => t.key === 'oil_change');
    expect(
      scheduleTrigger({
        distanceInterval: oil!.distanceKm,
        timeIntervalDays: oil!.days,
      }),
    ).toBe('hybrid');
    const cabin = SCHEDULE_TEMPLATES.find((t) => t.key === 'cabin_filter');
    expect(
      scheduleTrigger({
        distanceInterval: cabin!.distanceKm,
        timeIntervalDays: cabin!.days,
      }),
    ).toBe('distance');
  });
});

// --------------------------------------------------------- 2. REPOSITORY ----

let db: TestDatabase;
let car: number;

const schedule = (
  overrides: Partial<MaintenanceScheduleInput> = {},
): MaintenanceScheduleInput => ({
  vehicleId: car,
  name: 'Oil Change',
  category: 'Engine',
  distanceInterval: 10000,
  lastServiceDate: '2026-01-01',
  ...overrides,
});

beforeEach(async () => {
  db = await migratedDatabase();
  car = await seedVehicle(db, { name: 'Car', odometer: 100000 });
});

afterEach(async () => {
  await closeTestDatabase(db);
});

describe('schedule repository', () => {
  it('creates the table with the expected columns', async () => {
    const cols = await db.getAllAsync<{ name: string }>(
      'PRAGMA table_info(maintenance_schedules)',
    );
    const names = cols.map((c) => c.name);
    for (const expected of [
      'vehicle_id',
      'name',
      'category',
      'distance_interval',
      'time_interval_days',
      'last_distance',
      'last_service_date',
      'next_due_distance',
      'next_due_date',
      'status',
    ]) {
      expect(names).toContain(expected);
    }
  });

  it('stores the computed next due and status', async () => {
    const result = await createMaintenanceSchedule(db, schedule(), TODAY);
    expect(result.ok).toBe(true);
    if (!result.ok) return;
    expect(result.schedule.nextDueDistance).toBe(110000);
    expect(result.schedule.nextDueDate).toBeNull();
    expect(result.schedule.status).toBe('normal');
  });

  it('rejects a schedule with neither trigger', async () => {
    const result = await createMaintenanceSchedule(
      db,
      schedule({ distanceInterval: null }),
      TODAY,
    );
    expect(result).toEqual({ ok: false, reason: 'no_trigger' });
    expect(await getMaintenanceSchedules(db)).toHaveLength(0);
  });

  it('accepts a date-only schedule', async () => {
    const result = await createMaintenanceSchedule(
      db,
      schedule({ distanceInterval: null, timeIntervalDays: 180 }),
      TODAY,
    );
    expect(result.ok).toBe(true);
    if (!result.ok) return;
    expect(result.schedule.nextDueDistance).toBeNull();
    expect(result.schedule.nextDueDate).toBe('2026-06-30');
  });

  it('treats a zero interval as unconfigured rather than always-due', async () => {
    const result = await createMaintenanceSchedule(
      db,
      schedule({ distanceInterval: 0, timeIntervalDays: 180 }),
      TODAY,
    );
    expect(result.ok).toBe(true);
    if (!result.ok) return;
    expect(result.schedule.distanceInterval).toBeNull();
    expect(result.schedule.status).not.toBe('overdue');
  });

  it('scopes by vehicle, and null means the fleet', async () => {
    const van = await seedVehicle(db, { name: 'Van' });
    await createMaintenanceSchedule(db, schedule(), TODAY);
    await createMaintenanceSchedule(
      db,
      schedule({ vehicleId: van, name: 'Filters' }),
      TODAY,
    );

    expect(await getMaintenanceSchedules(db, car)).toHaveLength(1);
    expect(await getMaintenanceSchedules(db, van)).toHaveLength(1);
    expect(await getMaintenanceSchedules(db)).toHaveLength(2);
  });

  it('cascades when the vehicle is deleted', async () => {
    await createMaintenanceSchedule(db, schedule(), TODAY);
    await db.runAsync('DELETE FROM vehicles WHERE id = ?', car);
    expect(await getMaintenanceSchedules(db)).toHaveLength(0);
  });

  it('updates an existing schedule', async () => {
    const created = await createMaintenanceSchedule(db, schedule(), TODAY);
    expect(created.ok).toBe(true);
    if (!created.ok) return;

    const updated = await updateMaintenanceSchedule(
      db,
      created.schedule.id,
      schedule({ name: 'Full Synthetic', distanceInterval: 15000 }),
      TODAY,
    );
    expect(updated.ok).toBe(true);
    if (!updated.ok) return;
    expect(updated.schedule.name).toBe('Full Synthetic');
    expect(updated.schedule.nextDueDistance).toBe(115000);
  });

  it('deletes and reports whether the row existed', async () => {
    const created = await createMaintenanceSchedule(db, schedule(), TODAY);
    expect(created.ok).toBe(true);
    if (!created.ok) return;
    expect(await deleteMaintenanceSchedule(db, created.schedule.id)).toBe(true);
    expect(await deleteMaintenanceSchedule(db, created.schedule.id)).toBe(
      false,
    );
  });
});

describe('completion rolls both clocks forward', () => {
  it('rebases distance and date from the completion moment', async () => {
    const created = await createMaintenanceSchedule(
      db,
      schedule({ timeIntervalDays: 180 }),
      TODAY,
    );
    expect(created.ok).toBe(true);
    if (!created.ok) return;

    const done = await completeMaintenanceSchedule(
      db,
      created.schedule.id,
      105000,
      TODAY,
    );

    // Anchored on the completion, NOT the stale 2026-01-01 service.
    expect(done?.lastDistance).toBe(105000);
    expect(done?.lastServiceDate).toBe(TODAY);
    expect(done?.nextDueDistance).toBe(115000);
    expect(done?.nextDueDate).toBe('2026-11-28');
    expect(done?.status).toBe('normal');
  });

  it('returns null for a missing schedule', async () => {
    expect(await completeMaintenanceSchedule(db, 9999, 1, TODAY)).toBeNull();
  });
});

describe('derived status wins over the stored column', () => {
  it('reports overdue even when the stored status still says normal', async () => {
    const created = await createMaintenanceSchedule(
      db,
      schedule({
        distanceInterval: null,
        timeIntervalDays: 180,
        lastServiceDate: '2026-01-01',
      }),
      TODAY,
    );
    expect(created.ok).toBe(true);
    if (!created.ok) return;

    // Force the stored column back to 'normal', as a stale write would.
    await db.runAsync(
      "UPDATE maintenance_schedules SET status = 'normal' WHERE id = ?",
      created.schedule.id,
    );

    // A 180-day interval from 2026-01-01 lapses long before 2027-01-01.
    const [evaluated] = await evaluateSchedules(db, null, '2027-01-01');
    expect(evaluated?.status).toBe('normal');
    expect(evaluated?.effectiveStatus).toBe('overdue');
  });
});

describe('summary for the dashboard', () => {
  it('counts due soon, overdue and completed this month', async () => {
    // Overdue by distance (100,000 km vehicle, target 90,000).
    await createMaintenanceSchedule(
      db,
      schedule({
        name: 'Overdue',
        distanceInterval: 40000,
        lastDistance: 50000,
      }),
      TODAY,
    );
    // Due soon: 300 km of runway, inside the 515 km window.
    await createMaintenanceSchedule(
      db,
      schedule({ name: 'Soon', distanceInterval: 300, lastDistance: 100000 }),
      TODAY,
    );
    // Normal.
    await createMaintenanceSchedule(
      db,
      schedule({
        name: 'Later',
        distanceInterval: 100000,
        lastDistance: 100000,
        // Serviced this month, so it counts towards the widget.
        lastServiceDate: TODAY,
      }),
      TODAY,
    );

    const summary = await summarizeMaintenanceSchedules(db, null, TODAY);
    expect(summary.totalCount).toBe(3);
    expect(summary.overdueCount).toBe(1);
    expect(summary.dueSoonCount).toBe(1);
    expect(summary.completedThisMonthCount).toBe(1);
  });

  it('is all zeroes for a vehicle with no schedules', async () => {
    const summary = await summarizeMaintenanceSchedules(db, car, TODAY);
    expect(summary).toEqual({
      totalCount: 0,
      dueSoonCount: 0,
      overdueCount: 0,
      completedThisMonthCount: 0,
    });
  });
});

// ------------------------------------------------------- 3. NOTIFICATIONS ----

describe('reminderScheduleId', () => {
  it('reads the schedule id back out of a description', () => {
    expect(
      reminderScheduleId({ description: '[schedule:7]' } as Reminder),
    ).toBe(7);
  });

  it('returns null for a reminder that is not ours', () => {
    expect(
      reminderScheduleId({ description: 'oil change' } as Reminder),
    ).toBeNull();
    expect(reminderScheduleId({ description: null } as Reminder)).toBeNull();
    expect(
      reminderScheduleId({ description: '[schedule:x]' } as Reminder),
    ).toBeNull();
  });
});

describe('desiredScheduleReminders', () => {
  const evaluated = (
    id: number,
    status: 'normal' | 'due_soon' | 'overdue',
    nextDueDistance: number | null = 100500,
  ) =>
    ({
      id,
      vehicleId: 1,
      name: `Service ${id}`,
      category: 'Engine',
      distanceInterval: 10000,
      timeIntervalDays: null,
      lastDistance: 100000,
      lastServiceDate: '2026-01-01',
      nextDueDistance,
      nextDueDate: null,
      status: 'normal',
      notes: null,
      createdAt: '',
      updatedAt: '',
      effectiveStatus: status,
      daysUntilDue: null,
    }) as never;

  it('creates nothing for a NORMAL schedule', () => {
    const plan = desiredScheduleReminders(
      [evaluated(1, 'normal')],
      [],
      new Map(),
    );
    expect(plan.create).toHaveLength(0);
    expect(plan.update).toHaveLength(0);
    expect(plan.deleteReminderIds).toHaveLength(0);
  });

  it('creates one reminder for a DUE_SOON schedule', () => {
    const plan = desiredScheduleReminders(
      [evaluated(1, 'due_soon')],
      [],
      new Map(),
    );
    expect(plan.create).toHaveLength(1);
    expect(plan.create[0].dueOdometer).toBe(100500);
    expect(plan.create[0].frequencyType).toBe('km');
  });

  it('updates in place instead of duplicating when a row already exists', () => {
    // The whole point: syncing on every launch must not pile up duplicates.
    const existing = [
      {
        id: 55,
        description: '[schedule:1]',
        dueOdometer: 90000,
        dueDate: null,
        title: 'Service 1',
        vehicleId: 1,
        status: 'pending',
      },
    ] as unknown as Reminder[];

    const plan = desiredScheduleReminders(
      [evaluated(1, 'due_soon')],
      existing,
      new Map(),
    );

    expect(plan.create).toHaveLength(0);
    expect(plan.update).toHaveLength(1);
    expect(plan.update[0].reminderId).toBe(55);
    expect(plan.update[0].patch.dueOdometer).toBe(100500);
  });

  it('leaves an already-correct row untouched', () => {
    const existing = [
      {
        id: 55,
        description: '[schedule:1]',
        dueOdometer: 100500,
        dueDate: null,
        title: 'Service 1',
        vehicleId: 1,
        status: 'pending',
      },
    ] as unknown as Reminder[];

    const plan = desiredScheduleReminders(
      [evaluated(1, 'due_soon')],
      existing,
      new Map(),
    );
    expect(plan.update).toHaveLength(0);
    expect(plan.create).toHaveLength(0);
  });

  it('deletes schedule reminders whose schedule went back to NORMAL', () => {
    // Otherwise a serviced car keeps getting notified about the old target.
    const existing = [
      {
        id: 55,
        description: '[schedule:1]',
        dueOdometer: 100500,
        dueDate: null,
        title: 'Service 1',
        vehicleId: 1,
        status: 'pending',
      },
    ] as unknown as Reminder[];

    const plan = desiredScheduleReminders(
      [evaluated(1, 'normal')],
      existing,
      new Map(),
    );
    expect(plan.deleteReminderIds).toEqual([55]);
  });

  it('never touches a reminder it did not create', () => {
    const existing = [
      {
        id: 99,
        description: 'Service booked at the garage',
        dueOdometer: 1,
        dueDate: null,
        title: 'Garage',
        vehicleId: 1,
        status: 'pending',
      },
    ] as unknown as Reminder[];

    const plan = desiredScheduleReminders(
      [evaluated(1, 'normal')],
      existing,
      new Map(),
    );
    expect(plan.deleteReminderIds).toHaveLength(0);
    expect(plan.update).toHaveLength(0);
  });
});

describe('syncScheduleReminders against a real database', () => {
  it('generates a reminder for a due-soon schedule', async () => {
    await createMaintenanceSchedule(
      db,
      schedule({
        name: 'Oil Change',
        distanceInterval: 300,
        lastDistance: 100000,
      }),
      TODAY,
    );

    const result = await syncScheduleReminders(db, car);
    expect(result.created).toBe(1);

    const reminders = await getReminders(db, car);
    expect(reminders).toHaveLength(1);
    expect(reminders[0].title).toBe('Oil Change');
    expect(reminders[0].dueOdometer).toBe(100300);
    expect(reminderScheduleId(reminders[0])).toBeGreaterThan(0);
  });

  it('is idempotent across repeated syncs', async () => {
    await createMaintenanceSchedule(
      db,
      schedule({ distanceInterval: 300, lastDistance: 100000 }),
      TODAY,
    );

    await syncScheduleReminders(db, car);
    const second = await syncScheduleReminders(db, car);
    const third = await syncScheduleReminders(db, car);

    expect(second.created).toBe(0);
    expect(third.created).toBe(0);
    expect(await getReminders(db, car)).toHaveLength(1);
  });

  it('removes the reminder once the schedule is serviced', async () => {
    const created = await createMaintenanceSchedule(
      db,
      schedule({ distanceInterval: 300, lastDistance: 100000 }),
      TODAY,
    );
    expect(created.ok).toBe(true);
    if (!created.ok) return;

    await syncScheduleReminders(db, car);
    expect(await getReminders(db, car)).toHaveLength(1);

    // Serviced far beyond the old target: the schedule is NORMAL again.
    await completeMaintenanceSchedule(db, created.schedule.id, 200000, TODAY);
    const after = await syncScheduleReminders(db, car);

    expect(after.deleted).toBe(1);
    expect(await getReminders(db, car)).toHaveLength(0);
  });

  it('creates nothing for a normal schedule', async () => {
    await createMaintenanceSchedule(db, schedule(), TODAY);
    const result = await syncScheduleReminders(db, car);
    expect(result.created).toBe(0);
    expect(await getReminders(db, car)).toHaveLength(0);
  });

  it('leaves a hand-made reminder alone', async () => {
    await db.runAsync(
      `INSERT INTO reminders (vehicle_id, title, description, kind, status)
       VALUES (?, 'Garage visit', 'booked by hand', 'maintenance', 'pending')`,
      car,
    );
    await createMaintenanceSchedule(
      db,
      schedule({ distanceInterval: 300, lastDistance: 100000 }),
      TODAY,
    );

    await syncScheduleReminders(db, car);
    const reminders = await getReminders(db, car);
    expect(reminders).toHaveLength(2);
    expect(reminders.some((r) => r.title === 'Garage visit')).toBe(true);
  });
});
