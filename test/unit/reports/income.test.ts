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
import type { Income } from '@/db/incomes';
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

  it('emits the two documented widgets in the documented order', () => {
    expect(result.widgets.map((widget) => widget.key)).toEqual([
      'incomeTotal',
      'incomePerDay',
    ]);
  });

  it('emits the two documented charts in the documented order', () => {
    expect(result.charts.map((chart) => chart.key)).toEqual([
      'monthlyIncomeTrend',
      'incomeByCategory',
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
