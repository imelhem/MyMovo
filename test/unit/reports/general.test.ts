/**
 * General report unit tests.
 *
 * The contract being pinned here is as much about what the report REFUSES to
 * say as what it computes. A report that answers "0 km, 0 cost, 0 average" for
 * an empty database is worse than one that answers "no data": the user cannot
 * tell a real zero from a missing number, and every downstream average built on
 * top of it is wrong.
 *
 * Hence the recurring assertions that a widget `value` is `null` rather than 0,
 * and that a fleet spanning kilometres and hours produces a `byUnit` breakdown
 * with a null headline instead of a blended total.
 *
 * Pure functions, literal fixtures: no database, no `fake-indexeddb`, no React.
 */
import type { Expense } from '@/db/expenses';
import type { FuelLog } from '@/db/fuelLogs';
import type { Income } from '@/db/incomes';
import type { MaintenanceRecord } from '@/db/maintenance';
import type { Reading } from '@/db/readings';
import { buildGeneralReport } from '@/reports/general';
import type { ChartSpec, ReportDataset, Widget } from '@/reports/types';

// --------------------------------------------------------------- fixtures ----

const VEHICLE = { id: 1, name: 'Vito', odometerUnit: 'km' } as const;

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

describe('buildGeneralReport — empty dataset', () => {
  // Unbounded on purpose: with a bounded range the month buckets are padded so
  // gaps show as real zero-height bars, which is correct for a range the user
  // picked but would mean "three empty months" rather than "no data yet".
  const result = buildGeneralReport(dataset({ bounds: null }));

  it('reports no data rather than zero for every widget', () => {
    // "You spent 0 and drove 0 km" is a lie the user cannot detect. null renders
    // as an em dash, which is honest.
    for (const widget of result.widgets) {
      expect(widget.value).toBeNull();
    }
  });

  it('emits the six documented widgets in the documented order', () => {
    expect(result.widgets.map((widget) => widget.key)).toEqual([
      'balance',
      'incomeTotal',
      'expenseTotal',
      'costTotal',
      'distanceTotal',
      'avgCostPerDistance',
    ]);
  });

  it('emits the four documented charts in the documented order', () => {
    expect(result.charts.map((chart) => chart.key)).toEqual([
      'incomeVsExpense',
      'costDistribution',
      'monthlyCostTrend',
      'odometerTrend',
    ]);
  });

  it('leaves every chart empty', () => {
    const incomeVsExpense = chartByKey(result.charts, 'incomeVsExpense');
    if (incomeVsExpense.kind !== 'bar') {
      throw new Error('incomeVsExpense should be a bar chart');
    }
    expect(incomeVsExpense.series.every((s) => s.points.length === 0)).toBe(
      true,
    );

    const costDistribution = chartByKey(result.charts, 'costDistribution');
    if (costDistribution.kind !== 'donut') {
      throw new Error('costDistribution should be a donut');
    }
    // A donut of three zero slices is a grey ring; an empty one is a prompt.
    expect(costDistribution.slices).toEqual([]);

    const odometerTrend = chartByKey(result.charts, 'odometerTrend');
    if (odometerTrend.kind !== 'line') {
      throw new Error('odometerTrend should be a line');
    }
    expect(odometerTrend.points).toEqual([]);
  });
});

describe('buildGeneralReport — mixed dataset', () => {
  /**
   * One km vehicle: fuel 70 + expense 100 + service 50 = 220 of spend, 300 of
   * income, and 450 km covered by odometer readings 1000 -> 1450.
   */
  const result = buildGeneralReport(
    dataset({
      fuelLogs: [fuelLog({ id: 1, odometer: 1000 })],
      expenses: [expense({ id: 1 })],
      services: [service({ id: 1 })],
      incomes: [income({ id: 1 })],
      readings: [
        reading({ id: 1, date: '2026-01-01', odometer: 1000 }),
        reading({ id: 2, date: '2026-02-01', odometer: 1450 }),
      ],
    }),
  );

  it('sums the three disjoint cost buckets into costTotal', () => {
    expect(widgetByKey(result.widgets, 'expenseTotal').value).toBe(100);
    expect(widgetByKey(result.widgets, 'costTotal').value).toBe(220);
    expect(widgetByKey(result.widgets, 'incomeTotal').value).toBe(300);
    expect(widgetByKey(result.widgets, 'balance').value).toBe(80);
  });

  it('derives distance from consecutive odometer readings, not from the odometer', () => {
    // 450, not 1450: summing an absolute odometer would report the whole life
    // of the vehicle as if it were this quarter's distance.
    expect(widgetByKey(result.widgets, 'distanceTotal').value).toBe(450);
  });

  it('divides cost by distance for the average cost per distance', () => {
    const widget = widgetByKey(result.widgets, 'avgCostPerDistance');
    expect(widget.value).toBeCloseTo(220 / 450, 10);
    expect(widget.kind).toBe('pricePerDistance');
  });

  it('omits byUnit for a single-vehicle scope', () => {
    // One group collapses into a plain number; the breakdown rows would be noise.
    expect(widgetByKey(result.widgets, 'distanceTotal').byUnit).toBeUndefined();
  });

  it('plots income and cost per month bucket', () => {
    const chart = chartByKey(result.charts, 'incomeVsExpense');
    if (chart.kind !== 'bar') {
      throw new Error('incomeVsExpense should be a bar chart');
    }
    expect(chart.series.map((s) => s.nameKey)).toEqual([
      'reports.series.income',
      'reports.series.cost',
    ]);
    // The bounded range 2026-01..2026-03 is padded so gaps show as real bars.
    expect(chart.series[0].points.map((p) => p.label)).toEqual([
      '2026-01',
      '2026-02',
      '2026-03',
    ]);
    expect(chart.series[0].points.map((p) => p.value)).toEqual([300, 0, 0]);
    expect(chart.series[1].points.map((p) => p.value)).toEqual([220, 0, 0]);
  });

  it('splits the donut across fuel, expense and service', () => {
    const chart = chartByKey(result.charts, 'costDistribution');
    if (chart.kind !== 'donut') {
      throw new Error('costDistribution should be a donut');
    }
    expect(chart.slices).toEqual([
      { label: 'reports.slices.fuel', value: 70 },
      { label: 'reports.slices.expense', value: 100 },
      { label: 'reports.slices.service', value: 50 },
    ]);
  });
});

describe('buildGeneralReport — all vehicles across units', () => {
  /**
   * A km car and an hour-meter generator. The generator's "distance" is engine
   * hours, which is a usage meter, not a distance: adding 40 hours to 450 km
   * would produce a number with no interpretation at all.
   */
  const result = buildGeneralReport(
    dataset({
      scope: { kind: 'all' },
      vehicles: [
        { id: 1, name: 'Vito', odometerUnit: 'km' },
        { id: 2, name: 'Generator', odometerUnit: 'hours' },
      ],
      fuelLogs: [fuelLog({ id: 1, vehicleId: 1, odometer: 1000 })],
      expenses: [expense({ id: 1, vehicleId: 1 })],
      readings: [
        reading({ id: 1, vehicleId: 1, date: '2026-01-01', odometer: 1000 }),
        reading({ id: 2, vehicleId: 1, date: '2026-02-01', odometer: 1450 }),
        reading({ id: 3, vehicleId: 2, date: '2026-01-01', odometer: 10 }),
        reading({ id: 4, vehicleId: 2, date: '2026-02-01', odometer: 50 }),
      ],
    }),
  );

  it('reports no blended distance across km and hours', () => {
    const widget = widgetByKey(result.widgets, 'distanceTotal');
    expect(widget.value).toBeNull();
    expect(widget.byUnit).toEqual([
      { unit: 'km', value: 450, vehicleCount: 1 },
      { unit: 'hours', value: 40, vehicleCount: 1 },
    ]);
  });

  it('reports a per-unit average cost per distance instead of one rate', () => {
    const widget = widgetByKey(result.widgets, 'avgCostPerDistance');
    expect(widget.value).toBeNull();
    // 170 spend (fuel 70 + expense 100) over 450 km, and the same spend shown
    // against 40 hours rather than quietly folded in.
    expect(widget.byUnit).toEqual([
      { unit: 'km', value: 170 / 450, vehicleCount: 1 },
      { unit: 'hours', value: 170 / 40, vehicleCount: 1 },
    ]);
  });

  it('plots no odometer line for a multi-vehicle scope', () => {
    // Two independent odometers cannot share an axis without summing or
    // averaging them, and both are lies.
    const chart = chartByKey(result.charts, 'odometerTrend');
    if (chart.kind !== 'line') {
      throw new Error('odometerTrend should be a line');
    }
    expect(chart.points).toEqual([]);
  });
});

describe('buildGeneralReport — boundary cases', () => {
  it('ignores an odometer that moved backwards', () => {
    // An odometer correction (1450 -> 1200 -> 1250) must not contribute a
    // negative or absurd distance. Only the 1250 - 1200 = 50 gap counts.
    const result = buildGeneralReport(
      dataset({
        readings: [
          reading({ id: 1, date: '2026-01-01', odometer: 1000 }),
          reading({ id: 2, date: '2026-01-10', odometer: 1450 }),
          reading({ id: 3, date: '2026-02-01', odometer: 1200 }),
          reading({ id: 4, date: '2026-02-10', odometer: 1250 }),
        ],
      }),
    );
    expect(widgetByKey(result.widgets, 'distanceTotal').value).toBe(500);
  });

  it('reports a null balance when only costs exist', () => {
    // "-220 with no income" would read as a real loss on a report with no income
    // data at all. Unknown is the honest answer.
    const result = buildGeneralReport(
      dataset({ expenses: [expense({ id: 1, amount: 100 })] }),
    );
    expect(widgetByKey(result.widgets, 'balance').value).toBeNull();
    expect(widgetByKey(result.widgets, 'costTotal').value).toBe(100);
  });

  it('treats a recorded zero as a real zero, not as missing data', () => {
    // An expense row for 0 is something the user logged. Null would claim we do
    // not know what it cost, which is a different and less useful statement.
    const result = buildGeneralReport(
      dataset({ expenses: [expense({ id: 1, amount: 0 })] }),
    );
    expect(widgetByKey(result.widgets, 'expenseTotal').value).toBe(0);
    expect(widgetByKey(result.widgets, 'costTotal').value).toBe(0);
    // Balance still needs income: nothing was logged, so it is unknown.
    expect(widgetByKey(result.widgets, 'balance').value).toBeNull();
  });

  it('reports a null cost per distance when nothing moved', () => {
    // divide() yields null on a zero denominator instead of Infinity.
    const result = buildGeneralReport(
      dataset({
        expenses: [expense({ id: 1 })],
        readings: [reading({ id: 1 })],
      }),
    );
    expect(widgetByKey(result.widgets, 'distanceTotal').value).toBeNull();
    expect(widgetByKey(result.widgets, 'avgCostPerDistance').value).toBeNull();
  });
});
