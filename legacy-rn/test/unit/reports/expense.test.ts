/**
 * Expense report unit tests.
 *
 * The contract being pinned here is as much about what the report REFUSES to say
 * as what it computes. A report that answers "you spent 0, that is 0 per km" for
 * an empty database is worse than one that answers "no data": the user cannot
 * tell a real zero from a missing number, and every average built on top of it
 * is wrong.
 *
 * Hence the recurring assertions that a widget `value` is `null` rather than 0,
 * that an unbounded range refuses to produce a per-day figure, and that a fleet
 * spanning kilometres and hours produces a `byUnit` breakdown with a null
 * headline instead of a blended rate.
 *
 * Pure functions, literal fixtures: no database, no `fake-indexeddb`, no React.
 */
import type { Expense } from '@/db/expenses';
import type { FuelLog } from '@/db/fuelLogs';
import type { MaintenanceRecord } from '@/db/maintenance';
import type { Reading } from '@/db/readings';
import { buildExpenseReport } from '@/reports/expense';
import type { ChartSpec, ReportDataset, Widget } from '@/reports/types';

// --------------------------------------------------------------- fixtures ----

const VEHICLE = { id: 1, name: 'Vito', odometerUnit: 'km' } as const;

function expense(overrides: Partial<Expense> & { id: number }): Expense {
  return {
    vehicleId: 1,
    date: '2026-01-06',
    time: null,
    title: null,
    category: 'Insurance',
    categories: ['Insurance'],
    items: [],
    description: null,
    amount: 100,
    discount: 0,
    odometer: null,
    locationId: null,
    driverId: null,
    paymentMethod: null,
    notes: null,
    attachments: null,
    createdAt: '2026-01-06 08:00:00',
    ...overrides,
  };
}

function reading(overrides: Partial<Reading> & { id: number }): Reading {
  return {
    vehicleId: 1,
    date: '2026-01-01',
    time: null,
    odometer: 1000,
    driverId: null,
    notes: null,
    attachments: null,
    createdAt: '2026-01-01 08:00:00',
    ...overrides,
  };
}

function fuelLog(overrides: Partial<FuelLog> & { id: number }): FuelLog {
  return {
    vehicleId: 1,
    date: '2026-01-05',
    time: null,
    odometer: null,
    fuelType: 'Gasoline',
    liters: 40,
    cost: 70,
    pricePerLiter: 1.75,
    fullTank: true,
    station: 'Shell',
    notes: null,
    createdAt: '2026-01-05 08:00:00',
    chargingKwh: null,
    chargingSpeedKw: null,
    chargingDurationMin: null,
    chargingType: null,
    chargingStation: null,
    chargingNetwork: null,
    chargingCostPerKwh: null,
    chargingLocation: null,
    batteryCapacityKwh: null,
    ...overrides,
  };
}

function service(overrides: Partial<MaintenanceRecord> & { id: number }) {
  return {
    vehicleId: 1,
    date: '2026-01-07',
    time: null,
    title: null,
    type: 'preventive',
    serviceType: 'Oil change',
    serviceTypes: ['Oil change'],
    items: [],
    description: null,
    cost: 0,
    partsCost: 30,
    laborCost: 20,
    totalCost: 50,
    discount: 0,
    odometer: null,
    locationId: null,
    driverId: null,
    paymentMethod: null,
    notes: null,
    attachments: null,
    createdAt: '2026-01-07 08:00:00',
    ...overrides,
  } satisfies MaintenanceRecord;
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

const chartByKey = (charts: ChartSpec[], key: string): ChartSpec => {
  const found = charts.find((chart) => chart.key === key);
  if (!found) {
    throw new Error(`no chart named "${key}"`);
  }
  return found;
};

// -------------------------------------------------------------------- tests ----

describe('buildExpenseReport — empty dataset', () => {
  // Unbounded on purpose: with a bounded range the month buckets are padded so
  // gaps show as real zero-height bars, which is correct for a range the user
  // picked but would mean "three empty months" rather than "no data yet".
  const result = buildExpenseReport(dataset({ bounds: null }));

  it('reports no data rather than zero for every widget', () => {
    // "You spent 0 and that is 0 per km" is a lie the user cannot detect. null
    // renders as an em dash, which is honest.
    for (const widget of result.widgets) {
      expect(widget.value).toBeNull();
    }
  });

  it('emits the three documented widgets in the documented order', () => {
    expect(result.widgets.map((widget) => widget.key)).toEqual([
      'expenseTotal',
      'expensePerDay',
      'expensePerKm',
    ]);
  });

  it('emits the three documented charts in the documented order', () => {
    expect(result.charts.map((chart) => chart.key)).toEqual([
      'monthlyExpenseTrend',
      'expenseByCategory',
      'topExpenseCategories',
    ]);
  });

  it('leaves every chart empty', () => {
    const trend = chartByKey(result.charts, 'monthlyExpenseTrend');
    if (trend.kind !== 'bar') {
      throw new Error('monthlyExpenseTrend should be a bar chart');
    }
    expect(trend.series.every((s) => s.points.length === 0)).toBe(true);

    const byCategory = chartByKey(result.charts, 'expenseByCategory');
    if (byCategory.kind !== 'donut') {
      throw new Error('expenseByCategory should be a donut');
    }
    // A donut of zero slices is a grey ring; an empty one is a prompt.
    expect(byCategory.slices).toEqual([]);

    const top = chartByKey(result.charts, 'topExpenseCategories');
    if (top.kind !== 'bar') {
      throw new Error('topExpenseCategories should be a bar chart');
    }
    expect(top.series.every((s) => s.points.length === 0)).toBe(true);
  });
});

describe('buildExpenseReport — mixed dataset', () => {
  /**
   * One km vehicle: 150 of insurance in January and 100 of repairs in February,
   * over 450 km covered by odometer readings 1000 -> 1450. The bounded range
   * 2026-01-01..2026-03-31 is 90 days inclusive.
   */
  const result = buildExpenseReport(
    dataset({
      expenses: [
        expense({
          id: 1,
          category: 'Insurance',
          categories: ['Insurance'],
          amount: 150,
        }),
        expense({
          id: 2,
          date: '2026-02-14',
          category: 'Repair',
          categories: ['Repair'],
          amount: 100,
        }),
      ],
      readings: [
        reading({ id: 1, date: '2026-01-01', odometer: 1000 }),
        reading({ id: 2, date: '2026-02-01', odometer: 1450 }),
      ],
    }),
  );

  it('sums expenses into the total', () => {
    expect(widgetByKey(result.widgets, 'expenseTotal').value).toBe(250);
    expect(widgetByKey(result.widgets, 'expenseTotal').kind).toBe('money');
  });

  it('divides the total by the inclusive day count of the range', () => {
    // 250 / 90. A 3-month range is 90 days, not 3.
    expect(widgetByKey(result.widgets, 'expensePerDay').value).toBeCloseTo(
      250 / 90,
      10,
    );
  });

  it('derives the per-km rate from consecutive odometer readings', () => {
    // 250 / 450, not 250 / 1450: summing an absolute odometer would report the
    // whole life of the vehicle as if it were this quarter's distance.
    const widget = widgetByKey(result.widgets, 'expensePerKm');
    expect(widget.value).toBeCloseTo(250 / 450, 10);
    expect(widget.kind).toBe('pricePerDistance');
  });

  it('omits byUnit for a single-vehicle scope', () => {
    // One group collapses into a plain number; the breakdown rows would be noise.
    expect(widgetByKey(result.widgets, 'expensePerKm').byUnit).toBeUndefined();
  });

  it('plots the monthly trend across padded month buckets', () => {
    const chart = chartByKey(result.charts, 'monthlyExpenseTrend');
    if (chart.kind !== 'bar') {
      throw new Error('monthlyExpenseTrend should be a bar chart');
    }
    // The bounded range 2026-01..2026-03 is padded so gaps show as real bars.
    expect(chart.series[0].points).toEqual([
      { label: '2026-01', value: 150 },
      { label: '2026-02', value: 100 },
      { label: '2026-03', value: 0 },
    ]);
  });

  it('splits the donut by category, largest first', () => {
    const chart = chartByKey(result.charts, 'expenseByCategory');
    if (chart.kind !== 'donut') {
      throw new Error('expenseByCategory should be a donut');
    }
    expect(chart.slices).toEqual([
      { label: 'Insurance', value: 150 },
      { label: 'Repair', value: 100 },
    ]);
  });

  it('ranks the top categories the same way', () => {
    const chart = chartByKey(result.charts, 'topExpenseCategories');
    if (chart.kind !== 'bar') {
      throw new Error('topExpenseCategories should be a bar chart');
    }
    expect(chart.series[0].points).toEqual([
      { label: 'Insurance', value: 150 },
      { label: 'Repair', value: 100 },
    ]);
  });

  it('keeps fuel and service out of the expense total', () => {
    // The three buckets are disjoint tables with separate write paths, so a
    // total that included fuel 70 and service 50 here would double count against
    // the refueling and service tabs.
    const result = buildExpenseReport(
      dataset({
        expenses: [expense({ id: 1 })],
        fuelLogs: [fuelLog({ id: 1, cost: 70 })],
        services: [service({ id: 1, totalCost: 50 })],
      }),
    );
    expect(widgetByKey(result.widgets, 'expenseTotal').value).toBe(100);
  });
});

describe('buildExpenseReport — unbounded bounds', () => {
  it('refuses to produce a per-day average', () => {
    // An all-time total has no defensible day count to divide by: 250 / (days
    // since 1970) would render as a confident, meaningless "0.00/day".
    const result = buildExpenseReport(
      dataset({
        bounds: null,
        expenses: [expense({ id: 1, amount: 250 })],
      }),
    );
    expect(widgetByKey(result.widgets, 'expenseTotal').value).toBe(250);
    expect(widgetByKey(result.widgets, 'expensePerDay').value).toBeNull();
    // Distance is unit-free of the range, so the per-km rate survives.
    expect(widgetByKey(result.widgets, 'expensePerKm').value).toBeNull();
  });

  it('buckets months from the data itself rather than from a padded range', () => {
    const result = buildExpenseReport(
      dataset({
        bounds: null,
        expenses: [
          expense({ id: 1, date: '2026-01-06' }),
          expense({ id: 2, date: '2026-02-14' }),
        ],
      }),
    );
    const chart = chartByKey(result.charts, 'monthlyExpenseTrend');
    if (chart.kind !== 'bar') {
      throw new Error('monthlyExpenseTrend should be a bar chart');
    }
    // Only observed months, in chronological order: no invented "current month".
    expect(chart.series[0].points).toEqual([
      { label: '2026-01', value: 100 },
      { label: '2026-02', value: 100 },
    ]);
  });
});

describe('buildExpenseReport — all vehicles across units', () => {
  /**
   * A km car and an hour-meter generator. The generator's "distance" is engine
   * hours, which is a usage meter, not a distance: dividing one expense total by
   * 450 km + 40 hours would produce a figure with no interpretation at all.
   */
  const result = buildExpenseReport(
    dataset({
      scope: { kind: 'all' },
      vehicles: [
        { id: 1, name: 'Vito', odometerUnit: 'km' },
        { id: 2, name: 'Generator', odometerUnit: 'hours' },
      ],
      expenses: [
        expense({ id: 1, vehicleId: 1, amount: 100 }),
        expense({ id: 2, vehicleId: 2, amount: 40 }),
      ],
      readings: [
        reading({ id: 1, vehicleId: 1, date: '2026-01-01', odometer: 1000 }),
        reading({ id: 2, vehicleId: 1, date: '2026-02-01', odometer: 1450 }),
        reading({ id: 3, vehicleId: 2, date: '2026-01-01', odometer: 10 }),
        reading({ id: 4, vehicleId: 2, date: '2026-02-01', odometer: 50 }),
      ],
    }),
  );

  it('reports no blended per-km rate across km and hours', () => {
    const widget = widgetByKey(result.widgets, 'expensePerKm');
    expect(widget.value).toBeNull();
    expect(widget.byUnit).toEqual([
      { unit: 'km', value: 140 / 450, vehicleCount: 1 },
      { unit: 'hours', value: 140 / 40, vehicleCount: 1 },
    ]);
  });

  it('still reports one fleet-wide money total', () => {
    // Money is unit-free: kilometres never enter an expense total.
    expect(widgetByKey(result.widgets, 'expenseTotal').value).toBe(140);
    expect(widgetByKey(result.widgets, 'expensePerDay').value).toBeCloseTo(
      140 / 90,
      10,
    );
  });
});

describe('buildExpenseReport — category attribution', () => {
  it('charges the amount to the primary category only', () => {
    // The receipt covered tyres AND alignment, but the row has no per-item
    // amounts, so splitting would be invented arithmetic and the donut would no
    // longer add up to expenseTotal.
    const result = buildExpenseReport(
      dataset({
        expenses: [
          expense({
            id: 1,
            category: 'Tyres',
            categories: ['Tyres', 'Alignment'],
            amount: 400,
          }),
        ],
      }),
    );
    const chart = chartByKey(result.charts, 'expenseByCategory');
    if (chart.kind !== 'donut') {
      throw new Error('expenseByCategory should be a donut');
    }
    expect(chart.slices).toEqual([{ label: 'Tyres', value: 400 }]);
    expect(widgetByKey(result.widgets, 'expenseTotal').value).toBe(400);
  });

  it('falls back to the first entry of categories when the primary is blank', () => {
    const result = buildExpenseReport(
      dataset({
        expenses: [
          expense({
            id: 1,
            category: '   ',
            categories: ['Wash', 'Wax'],
            amount: 60,
          }),
        ],
      }),
    );
    const chart = chartByKey(result.charts, 'expenseByCategory');
    if (chart.kind !== 'donut') {
      throw new Error('expenseByCategory should be a donut');
    }
    // 60, not 30 + 30: the first usable entry carries the whole amount.
    expect(chart.slices).toEqual([{ label: 'Wash', value: 60 }]);
  });

  it('skips a row with neither a primary nor a listed category', () => {
    // The money is still in expenseTotal; only the donut cannot place it. An
    // unattributable row is a data-entry gap, and a made-up "Other" label would
    // hide that.
    const result = buildExpenseReport(
      dataset({
        expenses: [
          expense({ id: 1, category: '', categories: [], amount: 75 }),
          expense({ id: 2, category: 'Tolls', amount: 25 }),
        ],
      }),
    );
    const chart = chartByKey(result.charts, 'expenseByCategory');
    if (chart.kind !== 'donut') {
      throw new Error('expenseByCategory should be a donut');
    }
    expect(chart.slices).toEqual([{ label: 'Tolls', value: 25 }]);
    expect(widgetByKey(result.widgets, 'expenseTotal').value).toBe(100);
  });
});

describe('buildExpenseReport — boundary cases', () => {
  it('treats a recorded zero as a real zero, not as missing data', () => {
    // An expense row for 0 is something the user logged. Null would claim we do
    // not know what it cost, which is a different and less useful statement.
    const result = buildExpenseReport(
      dataset({ expenses: [expense({ id: 1, amount: 0 })] }),
    );
    expect(widgetByKey(result.widgets, 'expenseTotal').value).toBe(0);
    expect(widgetByKey(result.widgets, 'expensePerDay').value).toBe(0);
  });

  it('reports a null per-km rate when nothing moved', () => {
    // divide() yields null on a zero denominator instead of Infinity.
    const result = buildExpenseReport(
      dataset({
        expenses: [expense({ id: 1 })],
        readings: [reading({ id: 1 })],
      }),
    );
    expect(widgetByKey(result.widgets, 'expensePerKm').value).toBeNull();
  });

  it('ignores an odometer that moved backwards', () => {
    // An odometer correction (1450 -> 1200 -> 1250) must not contribute a
    // negative or absurd distance. Only the 1250 - 1200 = 50 gap counts.
    const result = buildExpenseReport(
      dataset({
        expenses: [expense({ id: 1, amount: 100 })],
        readings: [
          reading({ id: 1, date: '2026-01-01', odometer: 1000 }),
          reading({ id: 2, date: '2026-01-10', odometer: 1450 }),
          reading({ id: 3, date: '2026-02-01', odometer: 1200 }),
          reading({ id: 4, date: '2026-02-10', odometer: 1250 }),
        ],
      }),
    );
    expect(widgetByKey(result.widgets, 'expensePerKm').value).toBeCloseTo(
      100 / 500,
      10,
    );
  });

  it('caps the ranked category chart at six entries', () => {
    const expenses = Array.from({ length: 8 }, (_unused, index) =>
      expense({
        id: index + 1,
        category: `Category ${index + 1}`,
        amount: (index + 1) * 10,
      }),
    );
    const result = buildExpenseReport(dataset({ expenses }));
    const chart = chartByKey(result.charts, 'topExpenseCategories');
    if (chart.kind !== 'bar') {
      throw new Error('topExpenseCategories should be a bar chart');
    }
    // The donut still carries all eight: the cap only applies to the ranking.
    expect(chart.series[0].points).toHaveLength(6);
    expect(chart.series[0].points[0]).toEqual({
      label: 'Category 8',
      value: 80,
    });

    const byCategory = chartByKey(result.charts, 'expenseByCategory');
    if (byCategory.kind !== 'donut') {
      throw new Error('expenseByCategory should be a donut');
    }
    expect(byCategory.slices).toHaveLength(8);
  });
});
