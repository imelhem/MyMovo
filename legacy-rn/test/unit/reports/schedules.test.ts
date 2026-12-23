/**
 * Maintenance Schedule report unit tests.
 *
 * A schedule is a standing PLAN, so the traps here are not arithmetic ones:
 *
 *   - the status that matters is the DERIVED one, never the `status` column
 *     cached on the row (every fixture stores a stale 'normal' on purpose);
 *   - `upcomingServices` counts due-soon PLUS overdue, and reading it as
 *     "soon only" would under-report the actionable work by exactly the number
 *     that matters most;
 *   - an empty schedule list is a real `0` for the two counts -- nothing is due
 *     -- but `null` for the average interval, because the average of no plans
 *     is unknown, not zero;
 *   - `distanceInterval` lives in the owning vehicle's unit, so a km vehicle and
 *     a miles vehicle must produce two rows rather than one blended figure.
 *
 * Fixtures are literals. `evaluateSchedule` is used instead of a hand-written
 * `effectiveStatus` where the test is ABOUT a trigger (an overdue date, an
 * overdue distance), because that is the pure function that derives the status
 * and it needs no database and no clock.
 *
 * Pure functions, literal fixtures: no database, no React.
 */
import { evaluateSchedule } from '@/db/maintenanceScheduleEngine';
import type {
  EvaluatedSchedule,
  MaintenanceSchedule,
} from '@/db/maintenanceSchedules';
import { buildScheduleReport } from '@/reports/schedules';
import type { ReportDataset, Widget } from '@/reports/types';

// --------------------------------------------------------------- fixtures ----

const VEHICLE = { id: 1, name: 'Vito', odometerUnit: 'km' } as const;
const MILES_VEHICLE = { id: 2, name: 'Imported', odometerUnit: 'mi' } as const;

/** The fields a test does not care about, kept in one place. */
function scheduleRow(
  overrides: Partial<MaintenanceSchedule> & { id: number },
): MaintenanceSchedule {
  return {
    vehicleId: 1,
    name: 'Oil Change',
    category: 'Engine',
    distanceInterval: 10000,
    timeIntervalDays: null,
    lastDistance: null,
    lastServiceDate: null,
    nextDueDistance: null,
    nextDueDate: null,
    // Always stale: the report must read `effectiveStatus`, never this column.
    status: 'normal',
    notes: null,
    createdAt: '2026-01-01 08:00:00',
    updatedAt: '2026-01-01 08:00:00',
    ...overrides,
  };
}

/** A row with its status derived the way the loader derives it. */
function schedule(
  overrides: Partial<MaintenanceSchedule> & { id: number },
  odometer = 100000,
  today = '2026-06-01',
): EvaluatedSchedule {
  return evaluateSchedule(scheduleRow(overrides), odometer, today);
}

function dataset(overrides: Partial<ReportDataset> = {}): ReportDataset {
  return {
    bounds: { from: '2026-01-01', to: '2026-03-31' },
    scope: { kind: 'vehicle', id: 1 },
    vehicles: [{ ...VEHICLE }],
    fuelLogs: [],
    expenses: [],
    services: [],
    incomes: [],
    routes: [],
    readings: [],
    drivers: [],
    schedules: [],
    ...overrides,
  };
}

const widgetByKey = (widgets: Widget[], key: string): Widget => {
  const found = widgets.find((widget) => widget.key === key);
  if (!found) {
    throw new Error(`no widget named "${key}"`);
  }
  return found;
};

// -------------------------------------------------------------------- tests ----

describe('buildScheduleReport — no schedules', () => {
  const result = buildScheduleReport(dataset());

  it('reports zero services due, not null', () => {
    // "Nothing is due" is a real, useful answer to "what is due". Null here
    // would say "we do not know", which is a different and far less useful
    // statement on a fleet the user has simply not scheduled anything for yet.
    expect(widgetByKey(result.widgets, 'upcomingServices').value).toBe(0);
    expect(widgetByKey(result.widgets, 'overdueServices').value).toBe(0);
  });

  it('reports a null average interval', () => {
    // The average of no distance-based plans is unknown. A 0 would claim the
    // average plan is "service every 0 km", which is nonsense.
    expect(
      widgetByKey(result.widgets, 'averageMaintenanceInterval').value,
    ).toBe(null);
  });

  it('emits the three documented widgets in the documented order', () => {
    expect(result.widgets.map((widget) => widget.key)).toEqual([
      'upcomingServices',
      'overdueServices',
      'averageMaintenanceInterval',
    ]);
  });

  it('uses the documented metric kinds', () => {
    expect(widgetByKey(result.widgets, 'upcomingServices').kind).toBe('count');
    expect(widgetByKey(result.widgets, 'overdueServices').kind).toBe('count');
    // A distance, so it inherits the per-unit grouping rule.
    expect(widgetByKey(result.widgets, 'averageMaintenanceInterval').kind).toBe(
      'distance',
    );
  });

  it('emits no charts', () => {
    // The spec asked for widgets only. The Reports Center renders an empty
    // chart list, and inventing a bar chart of counts would duplicate the tiles.
    expect(result.charts).toEqual([]);
  });
});

describe('buildScheduleReport — counts by status', () => {
  /**
   * Four plans on one km vehicle: one due soon, one overdue by date, one
   * overdue by distance, one comfortably normal.
   */
  const result = buildScheduleReport(
    dataset({
      schedules: [
        schedule({
          id: 1,
          name: 'Oil Change',
          distanceInterval: 10000,
          lastDistance: 90000,
          lastServiceDate: '2026-03-01',
        }),
        schedule({
          id: 2,
          name: 'Brake Fluid',
          distanceInterval: null,
          timeIntervalDays: 180,
          lastServiceDate: '2025-11-01',
        }),
        schedule({
          id: 3,
          name: 'Air Filter',
          distanceInterval: 15000,
          lastDistance: 80000,
        }),
        schedule({
          id: 4,
          name: 'Timing Belt',
          distanceInterval: 100000,
          lastDistance: 20000,
        }),
      ],
    }),
  );

  it('splits the counts across due soon, overdue and normal', () => {
    // Due soon: oil (its target is 500 km away, inside the due-soon floor).
    // Overdue: brake fluid by DATE, air filter by DISTANCE. Normal: timing belt
    // is still ~90,000 km from due.
    expect(widgetByKey(result.widgets, 'upcomingServices').value).toBe(3);
    expect(widgetByKey(result.widgets, 'overdueServices').value).toBe(2);
  });

  it('counts an overdue-by-date and an overdue-by-distance plan together', () => {
    const statuses = ['due_soon', 'overdue', 'overdue', 'normal'] as const;
    expect(
      dataset({
        schedules: [
          schedule({ id: 1, distanceInterval: 10000, lastDistance: 90000 }),
          schedule({
            id: 2,
            distanceInterval: null,
            timeIntervalDays: 180,
            lastServiceDate: '2025-11-01',
          }),
          schedule({
            id: 3,
            distanceInterval: 15000,
            lastDistance: 80000,
          }),
          schedule({
            id: 4,
            distanceInterval: 100000,
            lastDistance: 20000,
          }),
        ],
      }).schedules.map((row) => row.effectiveStatus),
    ).toEqual(statuses);
  });

  it('counts a stale stored status as overdue', () => {
    // The row's own `status` column says 'normal' while the derived status says
    // 'overdue'. The report reads the derived one, which is the whole point of
    // `evaluateSchedules` existing as the read path.
    const row = schedule({
      id: 3,
      status: 'normal',
      distanceInterval: 15000,
      lastDistance: 80000,
    });
    expect(row.status).toBe('normal');
    expect(row.effectiveStatus).toBe('overdue');

    const stale = buildScheduleReport(dataset({ schedules: [row] }));
    expect(widgetByKey(stale.widgets, 'overdueServices').value).toBe(1);
    expect(widgetByKey(stale.widgets, 'upcomingServices').value).toBe(1);
  });

  it('averages the distance intervals of the schedules that have one', () => {
    // Oil 10,000 + air filter 15,000 + timing belt 100,000 over the three plans
    // that carry a distance interval. Brake fluid is date-only: `averageInterval`
    // drops its null rather than counting it as a 0.
    expect(
      widgetByKey(result.widgets, 'averageMaintenanceInterval').value,
    ).toBe(41667);
  });

  it('omits byUnit for a single-vehicle scope', () => {
    // One group collapses into a plain number; breakdown rows would be noise.
    expect(
      widgetByKey(result.widgets, 'averageMaintenanceInterval').byUnit,
    ).toBeUndefined();
  });
});

describe('buildScheduleReport — all vehicles across units', () => {
  /**
   * A km van and a miles truck. The truck's 3,000 is miles: averaging it with
   * the van's 10,000 km would produce a figure that describes no vehicle.
   */
  const result = buildScheduleReport(
    dataset({
      scope: { kind: 'all' },
      vehicles: [{ ...VEHICLE }, { ...MILES_VEHICLE }],
      schedules: [
        schedule({ id: 1, vehicleId: 1, distanceInterval: 10000 }),
        schedule({ id: 2, vehicleId: 1, distanceInterval: 20000 }),
        schedule({ id: 3, vehicleId: 2, distanceInterval: 3000 }),
      ],
    }),
  );

  it('reports no blended average across km and miles', () => {
    const widget = widgetByKey(result.widgets, 'averageMaintenanceInterval');
    expect(widget.value).toBeNull();
    expect(widget.byUnit).toEqual([
      { unit: 'km', value: 15000, vehicleCount: 1 },
      { unit: 'mi', value: 3000, vehicleCount: 1 },
    ]);
  });

  it('still counts statuses across the whole fleet', () => {
    // Counts are unit-free, so they stay single figures under any scope.
    expect(widgetByKey(result.widgets, 'upcomingServices').value).toBe(0);
    expect(widgetByKey(result.widgets, 'overdueServices').value).toBe(0);
  });

  it('leaves a unit group with no distance-based plans null', () => {
    // The miles truck is serviced on a calendar only. "No miles intervals" is an
    // em dash, not a 0 that would drag the km row's meaning into it.
    const result = buildScheduleReport(
      dataset({
        scope: { kind: 'all' },
        vehicles: [{ ...VEHICLE }, { ...MILES_VEHICLE }],
        schedules: [
          schedule({ id: 1, vehicleId: 1, distanceInterval: 10000 }),
          schedule({
            id: 2,
            vehicleId: 2,
            distanceInterval: null,
            timeIntervalDays: 365,
            lastServiceDate: '2026-05-01',
          }),
        ],
      }),
    );
    expect(
      widgetByKey(result.widgets, 'averageMaintenanceInterval').byUnit,
    ).toEqual([
      { unit: 'km', value: 10000, vehicleCount: 1 },
      { unit: 'mi', value: null, vehicleCount: 1 },
    ]);
  });
});

describe('buildScheduleReport — boundary cases', () => {
  it('ignores the selected date range entirely', () => {
    // A schedule has no date of its own, so a narrow "this week" selection must
    // not be able to make an overdue service vanish. The bounds are pinned here
    // to a window that contains none of the plans' service dates on purpose.
    const overdue = schedule({
      id: 1,
      distanceInterval: 10000,
      lastDistance: 80000,
    });
    const outsideRange = buildScheduleReport(
      dataset({ bounds: { from: '2020-01-01', to: '2020-01-02' } }),
    );
    expect(widgetByKey(outsideRange.widgets, 'overdueServices').value).toBe(0);

    const inScope = buildScheduleReport(
      dataset({
        bounds: { from: '2020-01-01', to: '2020-01-02' },
        schedules: [overdue],
      }),
    );
    expect(widgetByKey(inScope.widgets, 'overdueServices').value).toBe(1);
  });

  it('does not let an unconfigured plan nag', () => {
    // A schedule with neither trigger can never come due, so it is neither
    // overdue nor due soon and must not inflate the actionable count.
    const result = buildScheduleReport(
      dataset({
        schedules: [
          schedule({
            id: 1,
            distanceInterval: null,
            timeIntervalDays: null,
          }),
        ],
      }),
    );
    expect(widgetByKey(result.widgets, 'upcomingServices').value).toBe(0);
    expect(widgetByKey(result.widgets, 'overdueServices').value).toBe(0);
    // And it contributes no distance interval to the average.
    expect(
      widgetByKey(result.widgets, 'averageMaintenanceInterval').value,
    ).toBe(null);
  });

  it('treats a recorded interval of zero as no interval', () => {
    // `averageInterval` ignores non-positive values. Counting a 0 would pull the
    // mean down and produce a plausible-looking number that means nothing.
    const result = buildScheduleReport(
      dataset({
        schedules: [
          schedule({ id: 1, distanceInterval: 10000 }),
          schedule({ id: 2, distanceInterval: 0 }),
        ],
      }),
    );
    expect(
      widgetByKey(result.widgets, 'averageMaintenanceInterval').value,
    ).toBe(10000);
  });

  it('omits a schedule whose vehicle is not in the dataset', () => {
    // The unit of a schedule comes from its vehicle, so an unknown vehicle means
    // an unknown unit. Dropping it from every group is the honest choice;
    // guessing a unit would put a distance into the wrong row.
    const result = buildScheduleReport(
      dataset({
        scope: { kind: 'all' },
        vehicles: [{ ...VEHICLE }, { ...MILES_VEHICLE }],
        schedules: [
          schedule({ id: 1, vehicleId: 1, distanceInterval: 10000 }),
          schedule({ id: 2, vehicleId: 99, distanceInterval: 5000 }),
        ],
      }),
    );
    const widget = widgetByKey(result.widgets, 'averageMaintenanceInterval');
    expect(widget.value).toBeNull();
    expect(widget.byUnit).toEqual([
      { unit: 'km', value: 10000, vehicleCount: 1 },
      { unit: 'mi', value: null, vehicleCount: 1 },
    ]);
  });
});
