/**
 * Income report unit tests.
 *
 * Income is the easiest ledger to lie about: the totals are plain sums, so the
 * only things worth pinning are the boundaries. What is asserted here is when the
 * report says "no data" (an empty ledger, an unbounded range, a row it cannot
 * attribute) and when it says a real number.
 *
 * Pure functions, literal fixtures: no database, no `fake-indexeddb`, no React.
 */
import type { Driver } from '@/db/drivers';
import type { Expense } from '@/db/expenses';
import type { FuelLog } from '@/db/fuelLogs';
import type { Income } from '@/db/incomes';
import type { MaintenanceRecord } from '@/db/maintenance';
import type { Route } from '@/db/routes';
import { buildIncomeReport } from '@/reports/income';
import type { ChartSpec, ReportDataset, Widget } from '@/reports/types';

// --------------------------------------------------------------- fixtures ----

const VEHICLE = { id: 1, name: 'Vito', odometerUnit: 'km' } as const;

function income(overrides: Partial<Income> & { id: number }): Income {
  return {
    vehicleId: 1,
    date: '2026-01-10',
    time: null,
    source: 'Courier',
    description: null,
    amount: 300,
    routeId: null,
    driverId: null,
    odometer: null,
    paymentMethod: null,
    notes: null,
    createdAt: '2026-01-10 08:00:00',
    ...overrides,
  };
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

function driver(id: number, name: string): Driver {
  return {
    id,
    name,
    phone: null,
    email: null,
    licenseNumber: null,
    licenseClass: null,
    licenseExpiry: null,
    notes: null,
    isActive: true,
    createdAt: '2026-01-01 00:00:00',
  };
}

/** A route with only the fields the income report reads. */
function route(overrides: Partial<Route> & { id: number }): Route {
  return {
    vehicleId: 1,
    routeType: 'trip',
    originPlaceId: null,
    startDate: '2026-01-05',
    startTime: null,
    startOdometer: null,
    destPlaceId: null,
    endDate: null,
    endTime: null,
    endOdometer: null,
    distance: 0,
    total: 0,
    cargoType: null,
    contractor: null,
    unit: null,
    amount: 0,
    weight: null,
    volume: null,
    freightValue: 0,
    installments: null,
    driverId: null,
    income: 0,
    driverPay: 0,
    reason: null,
    notes: null,
    attachments: null,
    createdAt: '2026-01-05 08:00:00',
    ...overrides,
  };
}

/** A fuel log with only the `cost` the income report reads. */
function fuel(cost: number, id = 1): FuelLog {
  return { id, cost } as FuelLog;
}

/** An expense with only the `amount` the income report reads. */
function expense(amount: number, id = 1): Expense {
  return { id, amount } as Expense;
}

/** A service record with only the `totalCost` the income report reads. */
function serviceRecord(totalCost: number, id = 1): MaintenanceRecord {
  return { id, totalCost } as MaintenanceRecord;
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

describe('buildIncomeReport — empty dataset', () => {
  // Unbounded on purpose: with a bounded range the month buckets are padded so
  // gaps show as real zero-height bars, which is correct for a range the user
  // picked but would mean "three empty months" rather than "no data yet".
  const result = buildIncomeReport(dataset({ bounds: null }));

  it('reports no data rather than zero for every widget', () => {
    // "You earned 0, that is 0 per day" is a lie the user cannot detect. null
    // renders as an em dash, which is honest.
    for (const widget of result.widgets) {
      expect(widget.value).toBeNull();
    }
  });

  it('emits the four documented widgets in the documented order', () => {
    expect(result.widgets.map((widget) => widget.key)).toEqual([
      'incomeTotal',
      'incomePerDay',
      'incomePerTrip',
      'netAfterCosts',
    ]);
  });

  it('emits the four documented charts in the documented order', () => {
    expect(result.charts.map((chart) => chart.key)).toEqual([
      'monthlyIncomeTrend',
      'incomeByCategory',
      'driverIncome',
      'tripEconomics',
    ]);
  });

  it('leaves every chart empty', () => {
    const trend = chartByKey(result.charts, 'monthlyIncomeTrend');
    if (trend.kind !== 'bar') {
      throw new Error('monthlyIncomeTrend should be a bar chart');
    }
    expect(trend.series.every((s) => s.points.length === 0)).toBe(true);

    const byCategory = chartByKey(result.charts, 'incomeByCategory');
    if (byCategory.kind !== 'donut') {
      throw new Error('incomeByCategory should be a donut');
    }
    expect(byCategory.slices).toEqual([]);
  });

  it('leaves the driver bars and the trip-economics bars empty', () => {
    for (const key of ['driverIncome', 'tripEconomics']) {
      const chart = chartByKey(result.charts, key);
      if (chart.kind !== 'bar') {
        throw new Error(`${key} should be a bar chart`);
      }
      expect(chart.series.every((s) => s.points.length === 0)).toBe(true);
    }
  });
});

describe('buildIncomeReport — mixed dataset', () => {
  /**
   * Courier 400 in January and 200 + charter 500 in February, over the bounded
   * range 2026-01-01..2026-03-31 (90 days inclusive).
   */
  const result = buildIncomeReport(
    dataset({
      incomes: [
        income({ id: 1, source: 'Courier', amount: 400 }),
        income({
          id: 2,
          date: '2026-02-10',
          source: 'Courier',
          amount: 200,
        }),
        income({
          id: 3,
          date: '2026-02-20',
          source: 'Charter',
          amount: 500,
        }),
      ],
    }),
  );

  it('sums the earnings into the total', () => {
    expect(widgetByKey(result.widgets, 'incomeTotal').value).toBe(1100);
    expect(widgetByKey(result.widgets, 'incomeTotal').kind).toBe('money');
  });

  it('divides the total by the inclusive day count of the range', () => {
    // 1100 / 90. A 3-month range is 90 days, not 3.
    expect(widgetByKey(result.widgets, 'incomePerDay').value).toBeCloseTo(
      1100 / 90,
      10,
    );
  });

  it('plots the monthly trend across padded month buckets', () => {
    const chart = chartByKey(result.charts, 'monthlyIncomeTrend');
    if (chart.kind !== 'bar') {
      throw new Error('monthlyIncomeTrend should be a bar chart');
    }
    expect(chart.series[0].points).toEqual([
      { label: '2026-01', value: 400 },
      { label: '2026-02', value: 700 },
      { label: '2026-03', value: 0 },
    ]);
  });

  it('splits the donut by source, largest first', () => {
    const chart = chartByKey(result.charts, 'incomeByCategory');
    if (chart.kind !== 'donut') {
      throw new Error('incomeByCategory should be a donut');
    }
    // Courier is 400 + 200 across two rows, so the donut aggregates rows.
    expect(chart.slices).toEqual([
      { label: 'Courier', value: 600 },
      { label: 'Charter', value: 500 },
    ]);
    expect(chart.slices.reduce((total, slice) => total + slice.value, 0)).toBe(
      1100,
    );
  });
});

describe('buildIncomeReport — unbounded bounds', () => {
  it('refuses to produce a per-day average', () => {
    // An all-time total has no defensible day count to divide by: 1100 / (days
    // since 1970) would render as a confident, meaningless "0.00/day".
    const result = buildIncomeReport(
      dataset({ bounds: null, incomes: [income({ id: 1, amount: 1100 })] }),
    );
    expect(widgetByKey(result.widgets, 'incomeTotal').value).toBe(1100);
    expect(widgetByKey(result.widgets, 'incomePerDay').value).toBeNull();
  });

  it('buckets months from the data itself rather than from a padded range', () => {
    const result = buildIncomeReport(
      dataset({
        bounds: null,
        incomes: [
          income({ id: 1, date: '2026-01-10' }),
          income({ id: 2, date: '2026-02-20', source: 'Charter' }),
        ],
      }),
    );
    const chart = chartByKey(result.charts, 'monthlyIncomeTrend');
    if (chart.kind !== 'bar') {
      throw new Error('monthlyIncomeTrend should be a bar chart');
    }
    // Only observed months, in chronological order: no invented "current month".
    expect(chart.series[0].points).toEqual([
      { label: '2026-01', value: 300 },
      { label: '2026-02', value: 300 },
    ]);
  });
});

describe('buildIncomeReport — boundary cases', () => {
  it('treats a recorded zero as a real zero, not as missing data', () => {
    // An earning row for 0 is something the user logged. Null would claim we do
    // not know what it earned, which is a different and less useful statement.
    const result = buildIncomeReport(
      dataset({ incomes: [income({ id: 1, amount: 0 })] }),
    );
    expect(widgetByKey(result.widgets, 'incomeTotal').value).toBe(0);
    expect(widgetByKey(result.widgets, 'incomePerDay').value).toBe(0);

    // A zero slice is dropped: a donut needs a whole, and a legend entry reading
    // "Courier - 0" tells the user nothing they cannot already see.
    const chart = chartByKey(result.charts, 'incomeByCategory');
    if (chart.kind !== 'donut') {
      throw new Error('incomeByCategory should be a donut');
    }
    expect(chart.slices).toEqual([]);
  });

  it('skips a row whose source cannot be attributed', () => {
    // The schema defaults `source` to "Other" on read, so a blank is an
    // unattributable row rather than a missing category. The money is still in
    // incomeTotal; a made-up label would hide the data-entry gap.
    const result = buildIncomeReport(
      dataset({
        incomes: [
          income({ id: 1, source: '  ', amount: 75 }),
          income({ id: 2, source: 'Courier', amount: 25 }),
        ],
      }),
    );
    const chart = chartByKey(result.charts, 'incomeByCategory');
    if (chart.kind !== 'donut') {
      throw new Error('incomeByCategory should be a donut');
    }
    expect(chart.slices).toEqual([{ label: 'Courier', value: 25 }]);
    expect(widgetByKey(result.widgets, 'incomeTotal').value).toBe(100);
  });

  it('divides ALL income by the count of trip-attached earnings', () => {
    // The legacy definition, reproduced exactly: the numerator is the whole
    // income total and only the DENOMINATOR is narrowed to rows with a routeId.
    // The 500 charter row below has no route, so it widens the per-trip figure
    // rather than being left out of it.
    const result = buildIncomeReport(
      dataset({
        incomes: [
          income({ id: 1, amount: 400, routeId: 7, driverId: 1 }),
          income({ id: 2, date: '2026-02-10', amount: 200, routeId: 8 }),
          income({
            id: 3,
            date: '2026-02-20',
            source: 'Charter',
            amount: 500,
          }),
        ],
      }),
    );
    expect(widgetByKey(result.widgets, 'incomePerTrip').value).toBe(550);
    expect(widgetByKey(result.widgets, 'incomePerTrip').kind).toBe('money');
  });

  it('refuses a per-trip figure when no earning is attached to a route', () => {
    // Three earnings, zero trips. 1100 / 0 has no answer, and reporting 0 would
    // claim each trip earned nothing rather than that there were none.
    const result = buildIncomeReport(
      dataset({
        incomes: [
          income({ id: 1, amount: 400 }),
          income({ id: 2, amount: 700, source: 'Charter' }),
        ],
      }),
    );
    expect(widgetByKey(result.widgets, 'incomeTotal').value).toBe(1100);
    expect(widgetByKey(result.widgets, 'incomePerTrip').value).toBeNull();
  });

  it('nets costs and driver pay off the income, and goes negative when it must', () => {
    // 1100 income - (50 fuel + 100 expenses + 200 service) - 300 driver pay.
    const result = buildIncomeReport(
      dataset({
        incomes: [income({ id: 1, amount: 1100 })],
        fuelLogs: [fuel(50)],
        expenses: [expense(100)],
        services: [serviceRecord(200)],
        routes: [route({ id: 1, driverPay: 300 })],
      }),
    );
    expect(widgetByKey(result.widgets, 'netAfterCosts').value).toBe(450);
  });

  it('never clamps a negative net to zero', () => {
    // A period that costs more than it earns is the exact case an owner needs to
    // see. Clamping at 0 would report a profitable fleet that lost money.
    const result = buildIncomeReport(
      dataset({
        incomes: [income({ id: 1, amount: 100 })],
        services: [serviceRecord(900)],
      }),
    );
    expect(widgetByKey(result.widgets, 'netAfterCosts').value).toBe(-800);
  });

  it('reports no net at all when there is no income', () => {
    // Costs on their own are not a balance: there is no income figure to net them
    // against, so the answer would be "unknown", not a negative number.
    const result = buildIncomeReport(
      dataset({ services: [serviceRecord(500)] }),
    );
    expect(widgetByKey(result.widgets, 'netAfterCosts').value).toBeNull();
  });

  it('labels the driver bars with driver names, largest first', () => {
    const result = buildIncomeReport(
      dataset({
        drivers: [driver(1, 'Ana'), driver(2, 'Bela')],
        incomes: [
          income({ id: 1, amount: 400, driverId: 1 }),
          income({ id: 2, date: '2026-02-10', amount: 200, driverId: 2 }),
          income({ id: 3, date: '2026-02-20', amount: 500, driverId: 1 }),
        ],
      }),
    );
    const chart = chartByKey(result.charts, 'driverIncome');
    if (chart.kind !== 'bar') {
      throw new Error('driverIncome should be a bar chart');
    }
    expect(chart.series[0].nameKey).toBe('reports.series.income');
    // Ana's two rows aggregate: 400 + 500.
    expect(chart.series[0].points).toEqual([
      { label: 'Ana', value: 900 },
      { label: 'Bela', value: 200 },
    ]);
  });

  it('keeps an unmatched driverId as a visible unnamed bar so the total still sums', () => {
    // Driver 99 has no row in `drivers` (deleted, or imported data). Dropping the
    // 300 would make the bars stop adding up to the income total, which is a worse
    // lie than a visible placeholder.
    const result = buildIncomeReport(
      dataset({
        drivers: [driver(1, 'Ana')],
        incomes: [
          income({ id: 1, amount: 400, driverId: 1 }),
          income({ id: 2, date: '2026-02-10', amount: 300, driverId: 99 }),
        ],
      }),
    );
    const chart = chartByKey(result.charts, 'driverIncome');
    if (chart.kind !== 'bar') {
      throw new Error('driverIncome should be a bar chart');
    }
    expect(chart.series[0].points).toEqual([
      { label: 'Ana', value: 400 },
      { label: '—', value: 300 },
    ]);
    expect(
      chart.series[0].points.reduce((total, point) => total + point.value, 0),
    ).toBe(widgetByKey(result.widgets, 'incomeTotal').value);
  });

  it('leaves unattributed earnings out of the driver bars', () => {
    // No driverId at all is not an unresolvable driver, it is no driver: the
    // legacy per-driver report was built from attributed income only, so these
    // rows stay in incomeTotal and out of the chart.
    const result = buildIncomeReport(
      dataset({
        drivers: [driver(1, 'Ana')],
        incomes: [
          income({ id: 1, amount: 400, driverId: 1 }),
          income({ id: 2, date: '2026-02-10', amount: 300, source: 'Charter' }),
        ],
      }),
    );
    const chart = chartByKey(result.charts, 'driverIncome');
    if (chart.kind !== 'bar') {
      throw new Error('driverIncome should be a bar chart');
    }
    expect(chart.series[0].points).toEqual([{ label: 'Ana', value: 400 }]);
  });

  it('plots trip economics as monthly route income against driver pay', () => {
    const result = buildIncomeReport(
      dataset({
        routes: [
          route({
            id: 1,
            startDate: '2026-01-05',
            income: 400,
            driverPay: 100,
          }),
          route({
            id: 2,
            startDate: null,
            endDate: '2026-02-18',
            income: 250,
            driverPay: 60,
          }),
        ],
      }),
    );
    const chart = chartByKey(result.charts, 'tripEconomics');
    if (chart.kind !== 'bar') {
      throw new Error('tripEconomics should be a bar chart');
    }
    expect(chart.series.map((s) => s.nameKey)).toEqual([
      'reports.series.routeIncome',
      'reports.series.driverPay',
    ]);
    expect(chart.series[0].points).toEqual([
      { label: '2026-01', value: 400 },
      { label: '2026-02', value: 250 },
      { label: '2026-03', value: 0 },
    ]);
    expect(chart.series[1].points).toEqual([
      { label: '2026-01', value: 100 },
      { label: '2026-02', value: 60 },
      { label: '2026-03', value: 0 },
    ]);
  });

  it('dates a route with only a createdAt by that, matching the Routes tab', () => {
    const result = buildIncomeReport(
      dataset({
        routes: [
          route({
            id: 1,
            startDate: null,
            endDate: null,
            createdAt: '2026-02-02 09:00:00',
            income: 90,
          }),
        ],
      }),
    );
    const chart = chartByKey(result.charts, 'tripEconomics');
    if (chart.kind !== 'bar') {
      throw new Error('tripEconomics should be a bar chart');
    }
    expect(chart.series[0].points[1]).toEqual({ label: '2026-02', value: 90 });
  });

  it('sums a fleet-wide income without splitting by unit', () => {
    // Money is money: an hour-meter generator's earnings are as additive as a
    // van's, so no `byUnit` breakdown is produced here.
    const result = buildIncomeReport(
      dataset({
        scope: { kind: 'all' },
        vehicles: [
          { id: 1, name: 'Vito', odometerUnit: 'km' },
          { id: 2, name: 'Generator', odometerUnit: 'hours' },
        ],
        incomes: [
          income({ id: 1, vehicleId: 1, amount: 400 }),
          income({ id: 2, vehicleId: 2, source: 'Hire', amount: 150 }),
        ],
      }),
    );
    expect(widgetByKey(result.widgets, 'incomeTotal').value).toBe(550);
    expect(widgetByKey(result.widgets, 'incomePerDay').value).toBeCloseTo(
      550 / 90,
      10,
    );
  });
});
