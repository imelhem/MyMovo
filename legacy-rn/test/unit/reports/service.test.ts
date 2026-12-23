/**
 * Service report unit tests.
 *
 * The one genuinely contentious decision in this module is how a visit that
 * covered several service types is charted. Charging the whole invoice to each
 * type would rank "brakes" above the workshop bill, so the cost is split evenly
 * -- an acknowledged approximation, but the only one that keeps the donut summing
 * back to `serviceCostTotal`. These tests pin that, so a future change to the
 * split cannot quietly make the two figures disagree.
 *
 * Pure functions, literal fixtures: no database, no `fake-indexeddb`, no React.
 */
import type { MaintenanceRecord } from '@/db/maintenance';
import {
  buildServiceReport,
  UNSPECIFIED_SERVICE_TYPE,
} from '@/reports/service';
import type { ChartSpec, ReportDataset, Widget } from '@/reports/types';

// --------------------------------------------------------------- fixtures ----

const VEHICLE = { id: 1, name: 'Vito', odometerUnit: 'km' } as const;

function service(
  overrides: Partial<MaintenanceRecord> & { id: number },
): MaintenanceRecord {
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

/** Sum of a donut's slices, to prove it agrees with the headline total. */
const sliceTotal = (slices: { value: number }[]): number =>
  slices.reduce((total, slice) => total + slice.value, 0);

// -------------------------------------------------------------------- tests ----

describe('buildServiceReport — empty dataset', () => {
  // Unbounded on purpose: with a bounded range the month buckets are padded so
  // gaps show as real zero-height bars, which is correct for a range the user
  // picked but would mean "three empty months" rather than "no data yet".
  const result = buildServiceReport(dataset({ bounds: null }));

  it('reports no data rather than zero for every widget', () => {
    // "You spent 0 on the workshop, that is 0 per day" is a lie the user cannot
    // detect. null renders as an em dash, which is honest.
    for (const widget of result.widgets) {
      expect(widget.value).toBeNull();
    }
  });

  it('emits the six documented widgets in the documented order', () => {
    expect(result.widgets.map((widget) => widget.key)).toEqual([
      'serviceCostTotal',
      'serviceCostPerDay',
      'preventiveCost',
      'correctiveCost',
      'preventiveCount',
      'correctiveCount',
    ]);
  });

  it('emits the three documented charts in the documented order', () => {
    expect(result.charts.map((chart) => chart.key)).toEqual([
      'monthlyServiceCost',
      'costByServiceType',
      'serviceKindSplit',
    ]);
  });

  it('leaves every chart empty', () => {
    const trend = chartByKey(result.charts, 'monthlyServiceCost');
    if (trend.kind !== 'bar') {
      throw new Error('monthlyServiceCost should be a bar chart');
    }
    expect(trend.series.every((s) => s.points.length === 0)).toBe(true);

    const byType = chartByKey(result.charts, 'costByServiceType');
    if (byType.kind !== 'donut') {
      throw new Error('costByServiceType should be a donut');
    }
    expect(byType.slices).toEqual([]);
  });

  it('leaves the kind-split donut empty', () => {
    // Nothing serviced, nothing to draw: a zero-radius donut with a preventive
    // slice would claim the fleet needed no servicing rather than that nothing
    // was logged.
    const split = chartByKey(result.charts, 'serviceKindSplit');
    if (split.kind !== 'donut') {
      throw new Error('serviceKindSplit should be a donut');
    }
    expect(split.slices).toEqual([]);
  });
});

describe('buildServiceReport — mixed dataset', () => {
  /**
   * An oil change for 70 in January and brakes for 150 in February, over the
   * bounded range 2026-01-01..2026-03-31 (90 days inclusive).
   */
  const result = buildServiceReport(
    dataset({
      services: [
        service({ id: 1, totalCost: 70, serviceType: 'Oil change' }),
        service({
          id: 2,
          date: '2026-02-18',
          totalCost: 150,
          serviceType: 'Brakes',
          serviceTypes: ['Brakes'],
        }),
      ],
    }),
  );

  it('sums totalCost, and nothing else, into the total', () => {
    // 220, not 70 + 150 + parts 30 + labor 20: partsCost, laborCost and cost
    // are three views of the same invoice, not three charges.
    expect(widgetByKey(result.widgets, 'serviceCostTotal').value).toBe(220);
    expect(widgetByKey(result.widgets, 'serviceCostTotal').kind).toBe('money');
  });

  it('divides the total by the inclusive day count of the range', () => {
    // 220 / 90. A 3-month range is 90 days, not 3.
    expect(widgetByKey(result.widgets, 'serviceCostPerDay').value).toBeCloseTo(
      220 / 90,
      10,
    );
  });

  it('plots the monthly cost across padded month buckets', () => {
    const chart = chartByKey(result.charts, 'monthlyServiceCost');
    if (chart.kind !== 'bar') {
      throw new Error('monthlyServiceCost should be a bar chart');
    }
    expect(chart.series[0].points).toEqual([
      { label: '2026-01', value: 70 },
      { label: '2026-02', value: 150 },
      { label: '2026-03', value: 0 },
    ]);
  });

  it('splits the donut by service type, largest first', () => {
    const chart = chartByKey(result.charts, 'costByServiceType');
    if (chart.kind !== 'donut') {
      throw new Error('costByServiceType should be a donut');
    }
    expect(chart.slices).toEqual([
      { label: 'Brakes', value: 150 },
      { label: 'Oil change', value: 70 },
    ]);
    expect(sliceTotal(chart.slices)).toBe(220);
  });
});

describe('buildServiceReport — unbounded bounds', () => {
  it('refuses to produce a per-day average', () => {
    // An all-time total has no defensible day count to divide by: 220 / (days
    // since 1970) would render as a confident, meaningless "0.00/day".
    const result = buildServiceReport(
      dataset({ bounds: null, services: [service({ id: 1, totalCost: 220 })] }),
    );
    expect(widgetByKey(result.widgets, 'serviceCostTotal').value).toBe(220);
    expect(widgetByKey(result.widgets, 'serviceCostPerDay').value).toBeNull();
  });

  it('buckets months from the data itself rather than from a padded range', () => {
    const result = buildServiceReport(
      dataset({
        bounds: null,
        services: [
          service({ id: 1, date: '2026-01-07' }),
          service({ id: 2, date: '2026-02-18', serviceType: 'Brakes' }),
        ],
      }),
    );
    const chart = chartByKey(result.charts, 'monthlyServiceCost');
    if (chart.kind !== 'bar') {
      throw new Error('monthlyServiceCost should be a bar chart');
    }
    // Only observed months, in chronological order: no invented "current month".
    expect(chart.series[0].points).toEqual([
      { label: '2026-01', value: 50 },
      { label: '2026-02', value: 50 },
    ]);
  });
});

describe('buildServiceReport — multi-type records', () => {
  /**
   * One 120 visit covering oil + filters, and one 200 brake job. The donut must
   * sum to the same 320 the headline widget reports.
   */
  const result = buildServiceReport(
    dataset({
      services: [
        service({
          id: 1,
          serviceType: 'Oil change',
          serviceTypes: ['Oil change', 'Filters'],
          totalCost: 120,
        }),
        service({
          id: 2,
          date: '2026-02-18',
          serviceType: 'Brakes',
          serviceTypes: ['Brakes'],
          totalCost: 200,
        }),
      ],
    }),
  );

  it('splits a multi-type record evenly instead of charging it twice', () => {
    const chart = chartByKey(result.charts, 'costByServiceType');
    if (chart.kind !== 'donut') {
      throw new Error('costByServiceType should be a donut');
    }
    // 120 / 2 = 60 each, so the donut sums to 320 rather than to 440.
    expect(chart.slices).toEqual([
      { label: 'Brakes', value: 200 },
      { label: 'Filters', value: 60 },
      { label: 'Oil change', value: 60 },
    ]);
  });

  it('keeps the donut summing back to serviceCostTotal', () => {
    const chart = chartByKey(result.charts, 'costByServiceType');
    if (chart.kind !== 'donut') {
      throw new Error('costByServiceType should be a donut');
    }
    expect(widgetByKey(result.widgets, 'serviceCostTotal').value).toBe(320);
    expect(sliceTotal(chart.slices)).toBe(
      widgetByKey(result.widgets, 'serviceCostTotal').value,
    );
  });

  it('prefers the serviceTypes array over a stale single serviceType', () => {
    // An edit that left the old string behind must not hide the other type.
    const result = buildServiceReport(
      dataset({
        services: [
          service({
            id: 1,
            serviceType: 'Oil change',
            serviceTypes: ['Oil change', 'Brakes', 'Air filter'],
            totalCost: 90,
          }),
        ],
      }),
    );
    const chart = chartByKey(result.charts, 'costByServiceType');
    if (chart.kind !== 'donut') {
      throw new Error('costByServiceType should be a donut');
    }
    expect(chart.slices).toEqual([
      { label: 'Air filter', value: 30 },
      { label: 'Brakes', value: 30 },
      { label: 'Oil change', value: 30 },
    ]);
    expect(sliceTotal(chart.slices)).toBe(90);
  });
});

describe('buildServiceReport — unattributed service types', () => {
  it('falls back to the serviceType string when the array is empty', () => {
    const result = buildServiceReport(
      dataset({
        services: [
          service({
            id: 1,
            serviceType: 'Wipers',
            serviceTypes: [],
            totalCost: 40,
          }),
        ],
      }),
    );
    const chart = chartByKey(result.charts, 'costByServiceType');
    if (chart.kind !== 'donut') {
      throw new Error('costByServiceType should be a donut');
    }
    expect(chart.slices).toEqual([{ label: 'Wipers', value: 40 }]);
  });

  it('charges an untyped record in full to the exported fallback label', () => {
    // The money was spent whether or not the user named the work, so the cost
    // goes to the fallback rather than vanishing from the donut. The label is a
    // module constant because i18n has to be able to localise it.
    const result = buildServiceReport(
      dataset({
        services: [
          service({
            id: 1,
            serviceType: '   ',
            serviceTypes: [],
            totalCost: 45,
          }),
        ],
      }),
    );
    const chart = chartByKey(result.charts, 'costByServiceType');
    if (chart.kind !== 'donut') {
      throw new Error('costByServiceType should be a donut');
    }
    expect(chart.slices).toEqual([
      { label: UNSPECIFIED_SERVICE_TYPE, value: 45 },
    ]);
    expect(sliceTotal(chart.slices)).toBe(
      widgetByKey(result.widgets, 'serviceCostTotal').value,
    );
  });
});

describe('buildServiceReport — preventive vs corrective', () => {
  it('splits cost and count by kind, and the split sums to the total', () => {
    const result = buildServiceReport(
      dataset({
        services: [
          service({ id: 1, type: 'preventive', totalCost: 70 }),
          service({ id: 2, type: 'preventive', totalCost: 30 }),
          service({
            id: 3,
            date: '2026-02-18',
            type: 'corrective',
            totalCost: 150,
          }),
        ],
      }),
    );
    expect(widgetByKey(result.widgets, 'preventiveCost').value).toBe(100);
    expect(widgetByKey(result.widgets, 'correctiveCost').value).toBe(150);
    expect(widgetByKey(result.widgets, 'preventiveCount').value).toBe(2);
    expect(widgetByKey(result.widgets, 'correctiveCount').value).toBe(1);

    const cost =
      (widgetByKey(result.widgets, 'preventiveCost').value ?? 0) +
      (widgetByKey(result.widgets, 'correctiveCost').value ?? 0);
    expect(cost).toBe(widgetByKey(result.widgets, 'serviceCostTotal').value);
  });

  it('reports null for both kinds when nothing was serviced at all', () => {
    // The contrast with the test below is the whole decision: no service rows is
    // "we do not know", not "none was needed". 0 here would also disagree with
    // `serviceCostTotal`, which is itself null on an empty dataset.
    const result = buildServiceReport(dataset({ services: [] }));
    expect(widgetByKey(result.widgets, 'serviceCostTotal').value).toBeNull();
    for (const key of [
      'preventiveCost',
      'correctiveCost',
      'preventiveCount',
      'correctiveCount',
    ]) {
      expect(widgetByKey(result.widgets, key).value).toBeNull();
    }
  });

  it('reports zero for a kind that has no records at all', () => {
    // Two preventive visits and nothing corrective. "None of that kind" is a real
    // answer the owner wants, so it is 0 rather than null -- and it differs from
    // the empty-dataset case below, which is null.
    const result = buildServiceReport(
      dataset({
        services: [
          service({ id: 1, type: 'preventive', totalCost: 70 }),
          service({ id: 2, type: 'preventive', totalCost: 30 }),
        ],
      }),
    );
    expect(widgetByKey(result.widgets, 'preventiveCost').value).toBe(100);
    expect(widgetByKey(result.widgets, 'preventiveCount').value).toBe(2);
    expect(widgetByKey(result.widgets, 'correctiveCost').value).toBe(0);
    expect(widgetByKey(result.widgets, 'correctiveCount').value).toBe(0);

    // A zero slice is dropped, as everywhere else: a legend entry reading
    // "Corrective - 0" tells the user nothing they cannot already see.
    const split = chartByKey(result.charts, 'serviceKindSplit');
    if (split.kind !== 'donut') {
      throw new Error('serviceKindSplit should be a donut');
    }
    expect(split.slices).toEqual([
      { label: 'reports.slices.preventive', value: 100 },
    ]);
  });

  it('counts an "other" record in the total but in neither tile', () => {
    // The schema's third kind, which the legacy two-tile split could not name.
    // The gap is preserved deliberately: inventing an "Other" bucket would change
    // what a number users have been reading means, whereas keeping the gap makes
    // it visible. 180 in the total, 0 in each tile -- and that disagreement is the
    // signal that unclassified work exists.
    const result = buildServiceReport(
      dataset({
        services: [
          service({ id: 1, type: 'preventive', totalCost: 70 }),
          service({ id: 2, type: 'corrective', totalCost: 60 }),
          service({ id: 3, date: '2026-02-18', type: 'other', totalCost: 50 }),
        ],
      }),
    );
    expect(widgetByKey(result.widgets, 'serviceCostTotal').value).toBe(180);
    expect(widgetByKey(result.widgets, 'preventiveCost').value).toBe(70);
    expect(widgetByKey(result.widgets, 'correctiveCost').value).toBe(60);
    expect(widgetByKey(result.widgets, 'preventiveCount').value).toBe(1);
    expect(widgetByKey(result.widgets, 'correctiveCount').value).toBe(1);

    const split = chartByKey(result.charts, 'serviceKindSplit');
    if (split.kind !== 'donut') {
      throw new Error('serviceKindSplit should be a donut');
    }
    expect(split.slices).toEqual([
      { label: 'reports.slices.preventive', value: 70 },
      { label: 'reports.slices.corrective', value: 60 },
    ]);
    // Deliberately 50 short of the headline total, and deliberately not fixed.
    expect(sliceTotal(split.slices)).toBe(130);
  });

  it('charts the split in a fixed kind order, summing to the headline', () => {
    const result = buildServiceReport(
      dataset({
        services: [
          service({ id: 1, type: 'preventive', totalCost: 70 }),
          service({
            id: 2,
            date: '2026-02-18',
            type: 'corrective',
            totalCost: 150,
          }),
        ],
      }),
    );
    const split = chartByKey(result.charts, 'serviceKindSplit');
    if (split.kind !== 'donut') {
      throw new Error('serviceKindSplit should be a donut');
    }
    // Not ranked by size: a closed two-value split keeps the fixed kind order, so
    // corrective stays second here even though it is the larger figure. That way
    // the donut reads in the same order as the tiles above it.
    expect(split.slices).toEqual([
      { label: 'reports.slices.preventive', value: 70 },
      { label: 'reports.slices.corrective', value: 150 },
    ]);
    expect(sliceTotal(split.slices)).toBe(
      widgetByKey(result.widgets, 'serviceCostTotal').value,
    );
  });
});

describe('buildServiceReport — boundary cases', () => {
  it('treats a recorded zero as a real zero, not as missing data', () => {
    // A service record for 0 is something the user logged. Null would claim we
    // do not know what it cost, which is a different and less useful statement.
    const result = buildServiceReport(
      dataset({ services: [service({ id: 1, totalCost: 0 })] }),
    );
    expect(widgetByKey(result.widgets, 'serviceCostTotal').value).toBe(0);
    expect(widgetByKey(result.widgets, 'serviceCostPerDay').value).toBe(0);

    // A zero slice is dropped: a donut needs a whole, and a legend entry reading
    // "Oil change - 0" tells the user nothing they cannot already see.
    const chart = chartByKey(result.charts, 'costByServiceType');
    if (chart.kind !== 'donut') {
      throw new Error('costByServiceType should be a donut');
    }
    expect(chart.slices).toEqual([]);
  });

  it('sums a fleet-wide workshop bill without splitting by unit', () => {
    // Money is money: an hour-meter generator's service bill is as additive as a
    // van's, so no `byUnit` breakdown is produced here.
    const result = buildServiceReport(
      dataset({
        scope: { kind: 'all' },
        vehicles: [
          { id: 1, name: 'Vito', odometerUnit: 'km' },
          { id: 2, name: 'Generator', odometerUnit: 'hours' },
        ],
        services: [
          service({ id: 1, vehicleId: 1, totalCost: 100 }),
          service({
            id: 2,
            vehicleId: 2,
            serviceType: 'Serviced',
            serviceTypes: ['Serviced'],
            totalCost: 60,
          }),
        ],
      }),
    );
    expect(widgetByKey(result.widgets, 'serviceCostTotal').value).toBe(160);
    expect(widgetByKey(result.widgets, 'serviceCostPerDay').value).toBeCloseTo(
      160 / 90,
      10,
    );
  });
});
