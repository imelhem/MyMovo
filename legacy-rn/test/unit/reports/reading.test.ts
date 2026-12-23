/**
 * Reading report unit tests.
 *
 * A reading is a snapshot of a running meter, so every figure in this tab is
 * either a POSITION on that meter or a DIFFERENCE between two of them. Both are
 * easy to get quietly wrong: a meter that moved backwards produces a negative
 * distance that poisons every average at once, and two vehicles' odometers
 * "sumed" produce a number that describes no vehicle at all.
 *
 * Hence the assertions that a backwards or duplicated reading contributes
 * nothing to `distancePerInterval`, that the same correction legitimately shows
 * as a negative in `changeVsPrevious` (it is a change of state, not a distance),
 * and that `latestReading` is reported per unit group rather than added up.
 *
 * Pure functions, literal fixtures: no database, no `fake-indexeddb`, no React.
 */
import type { Reading } from '@/db/readings';
import { buildReadingReport } from '@/reports/reading';
import type { ChartSpec, ReportDataset, Widget } from '@/reports/types';

// --------------------------------------------------------------- fixtures ----

const VEHICLE = { id: 1, name: 'Vito', odometerUnit: 'km' } as const;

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

describe('buildReadingReport — empty dataset', () => {
  // Unbounded on purpose: with a bounded range the month buckets are padded so
  // gaps show as real zero-height bars, which is correct for a range the user
  // picked but would mean "three empty months" rather than "no data yet".
  const result = buildReadingReport(dataset({ bounds: null }));

  it('reports no data rather than zero for every widget', () => {
    // "0 readings, 0 km between them, 0 days between them" is a claim the user
    // cannot check. null renders as an em dash, which is honest.
    for (const widget of result.widgets) {
      expect(widget.value).toBeNull();
    }
  });

  it('emits the seven documented widgets in the documented order', () => {
    expect(result.widgets.map((widget) => widget.key)).toEqual([
      'readingCount',
      'latestReading',
      'avgIntervalDays',
      'distancePerInterval',
      'minReading',
      'maxReading',
      'changeVsPrevious',
    ]);
  });

  it('emits the three documented charts in the documented order', () => {
    expect(result.charts.map((chart) => chart.key)).toEqual([
      'readingTrend',
      'readingsPerMonth',
      'intervalTrend',
    ]);
  });

  it('leaves every chart empty', () => {
    const trend = chartByKey(result.charts, 'readingTrend');
    if (trend.kind !== 'line') {
      throw new Error('readingTrend should be a line');
    }
    expect(trend.points).toEqual([]);

    const perMonth = chartByKey(result.charts, 'readingsPerMonth');
    if (perMonth.kind !== 'bar') {
      throw new Error('readingsPerMonth should be a bar chart');
    }
    expect(perMonth.series[0].nameKey).toBe('reports.series.readings');
    expect(perMonth.series[0].points).toEqual([]);

    const intervals = chartByKey(result.charts, 'intervalTrend');
    if (intervals.kind !== 'line') {
      throw new Error('intervalTrend should be a line');
    }
    expect(intervals.points).toEqual([]);
  });
});

describe('buildReadingReport — mixed dataset', () => {
  /**
   * One van read on 1 Jan (1000), 1 Feb (1450) and 1 Mar (1900): three readings,
   * 450 km per check, and gaps of 31 then 28 days.
   */
  const result = buildReadingReport(
    dataset({
      readings: [
        reading({ id: 1, date: '2026-01-01', odometer: 1000 }),
        reading({ id: 2, date: '2026-02-01', odometer: 1450 }),
        reading({ id: 3, date: '2026-03-01', odometer: 1900 }),
      ],
    }),
  );

  it('counts the readings in scope', () => {
    expect(widgetByKey(result.widgets, 'readingCount').value).toBe(3);
    expect(widgetByKey(result.widgets, 'readingCount').kind).toBe('count');
  });

  it('reports the meter positions, not totals of them', () => {
    // 1900, not 1000 + 1450 + 1900 = 4350: an odometer is a running total, so
    // adding several of them describes no distance anyone drove.
    expect(widgetByKey(result.widgets, 'latestReading').value).toBe(1900);
    expect(widgetByKey(result.widgets, 'minReading').value).toBe(1000);
    expect(widgetByKey(result.widgets, 'maxReading').value).toBe(1900);
  });

  it('averages the gaps between consecutive readings', () => {
    expect(widgetByKey(result.widgets, 'avgIntervalDays').value).toBeCloseTo(
      (31 + 28) / 2,
      10,
    );
    expect(widgetByKey(result.widgets, 'avgIntervalDays').kind).toBe('days');
    expect(widgetByKey(result.widgets, 'distancePerInterval').value).toBe(450);
    expect(widgetByKey(result.widgets, 'changeVsPrevious').value).toBe(450);
  });

  it('omits byUnit for a single-vehicle scope', () => {
    // One group collapses into a plain number; the breakdown rows would be noise.
    expect(widgetByKey(result.widgets, 'latestReading').byUnit).toBeUndefined();
    expect(
      widgetByKey(result.widgets, 'distancePerInterval').byUnit,
    ).toBeUndefined();
  });

  it('plots the meter over real elapsed days', () => {
    const chart = chartByKey(result.charts, 'readingTrend');
    if (chart.kind !== 'line') {
      throw new Error('readingTrend should be a line');
    }
    // x is days since the first reading: 0, 31, 59 (2026 is not a leap year).
    expect(chart.points).toEqual([
      { x: 0, y: 1000 },
      { x: 31, y: 1450 },
      { x: 59, y: 1900 },
    ]);
  });

  it('plots the interval trend on the same day axis', () => {
    const chart = chartByKey(result.charts, 'intervalTrend');
    if (chart.kind !== 'line') {
      throw new Error('intervalTrend should be a line');
    }
    // Each point sits on the day the gap ENDED, so the two lines share a scale.
    expect(chart.points).toEqual([
      { x: 31, y: 31 },
      { x: 59, y: 28 },
    ]);
  });

  it('counts readings per month bucket', () => {
    const chart = chartByKey(result.charts, 'readingsPerMonth');
    if (chart.kind !== 'bar') {
      throw new Error('readingsPerMonth should be a bar chart');
    }
    expect(chart.series[0].points).toEqual([
      { label: '2026-01', value: 1 },
      { label: '2026-02', value: 1 },
      { label: '2026-03', value: 1 },
    ]);
  });
});

describe('buildReadingReport — all vehicles across units', () => {
  /**
   * A km van (1000 -> 1450) and an hour-meter generator (10 -> 50). The van's
   * 1450 and the generator's 50 are readings of DIFFERENT instruments, so
   * nothing about adding them is meaningful.
   */
  const result = buildReadingReport(
    dataset({
      scope: { kind: 'all' },
      vehicles: [
        { id: 1, name: 'Vito', odometerUnit: 'km' },
        { id: 2, name: 'Generator', odometerUnit: 'hours' },
      ],
      readings: [
        reading({ id: 1, vehicleId: 1, date: '2026-01-01', odometer: 1000 }),
        reading({ id: 2, vehicleId: 1, date: '2026-02-01', odometer: 1450 }),
        reading({ id: 3, vehicleId: 2, date: '2026-01-01', odometer: 10 }),
        reading({ id: 4, vehicleId: 2, date: '2026-02-01', odometer: 50 }),
      ],
    }),
  );

  it('does not sum absolute readings across vehicles', () => {
    const widget = widgetByKey(result.widgets, 'latestReading');
    // 1500 would be 1450 km + 50 hours: a figure describing no instrument.
    expect(widget.value).toBeNull();
    expect(widget.byUnit).toEqual([
      { unit: 'km', value: 1450, vehicleCount: 1 },
      { unit: 'hours', value: 50, vehicleCount: 1 },
    ]);
  });

  it('keeps the min, max and change per unit group too', () => {
    expect(widgetByKey(result.widgets, 'minReading').byUnit).toEqual([
      { unit: 'km', value: 1000, vehicleCount: 1 },
      { unit: 'hours', value: 10, vehicleCount: 1 },
    ]);
    expect(widgetByKey(result.widgets, 'maxReading').byUnit).toEqual([
      { unit: 'km', value: 1450, vehicleCount: 1 },
      { unit: 'hours', value: 50, vehicleCount: 1 },
    ]);
    // 450 km per check and 40 hours per check, never 490.
    expect(widgetByKey(result.widgets, 'distancePerInterval').byUnit).toEqual([
      { unit: 'km', value: 450, vehicleCount: 1 },
      { unit: 'hours', value: 40, vehicleCount: 1 },
    ]);
    expect(widgetByKey(result.widgets, 'changeVsPrevious').byUnit).toEqual([
      { unit: 'km', value: 450, vehicleCount: 1 },
      { unit: 'hours', value: 40, vehicleCount: 1 },
    ]);
  });

  it('pools the intervals of both vehicles into one cadence figure', () => {
    // A day is a day, so the cadence needs no unit split: two identical 31-day
    // gaps average to 31. This describes the fleet's check rhythm, not one
    // vehicle's.
    expect(widgetByKey(result.widgets, 'avgIntervalDays').value).toBe(31);
    expect(
      widgetByKey(result.widgets, 'avgIntervalDays').byUnit,
    ).toBeUndefined();
    expect(widgetByKey(result.widgets, 'readingCount').value).toBe(4);
  });

  it('plots no reading line for a multi-vehicle scope', () => {
    // Two independent meters cannot share an axis without summing or averaging
    // them, and both are lies; the UI falls back to its empty state.
    const chart = chartByKey(result.charts, 'readingTrend');
    if (chart.kind !== 'line') {
      throw new Error('readingTrend should be a line');
    }
    expect(chart.points).toEqual([]);
  });
});

describe('buildReadingReport — backwards and duplicate readings', () => {
  it('ignores a meter that moved backwards', () => {
    // An odometer correction (1450 -> 1200 -> 1250) must not contribute a
    // negative or absurd distance. Only the 1450 - 1000 and 1250 - 1200 gaps
    // count, so the average is 250 km rather than 200.
    const result = buildReadingReport(
      dataset({
        readings: [
          reading({ id: 1, date: '2026-01-01', odometer: 1000 }),
          reading({ id: 2, date: '2026-01-10', odometer: 1450 }),
          reading({ id: 3, date: '2026-02-01', odometer: 1200 }),
          reading({ id: 4, date: '2026-02-10', odometer: 1250 }),
        ],
      }),
    );
    expect(widgetByKey(result.widgets, 'distancePerInterval').value).toBe(250);
    // The readings themselves are all still reported: the user did record them.
    expect(widgetByKey(result.widgets, 'readingCount').value).toBe(4);
    expect(widgetByKey(result.widgets, 'minReading').value).toBe(1000);
    expect(widgetByKey(result.widgets, 'maxReading').value).toBe(1450);
    expect(widgetByKey(result.widgets, 'latestReading').value).toBe(1250);
  });

  it('reports a correction as a negative change but never as a negative distance', () => {
    // changeVsPrevious is a change of state, so the correction is visible as the
    // negative it was -- that is information the user needs. distancePerInterval
    // is a distance, and a distance is never negative.
    const result = buildReadingReport(
      dataset({
        readings: [
          reading({ id: 1, date: '2026-01-01', odometer: 1000 }),
          reading({ id: 2, date: '2026-02-01', odometer: 1200 }),
          reading({ id: 3, date: '2026-03-01', odometer: 900 }),
        ],
      }),
    );
    expect(widgetByKey(result.widgets, 'changeVsPrevious').value).toBe(-300);
    expect(widgetByKey(result.widgets, 'distancePerInterval').value).toBe(200);
  });

  it('ignores a duplicate reading of the same meter', () => {
    // The same odometer entered twice measures nothing: no distance, and no
    // zero-length interval either, since a 0-day cadence is a data-entry habit
    // rather than a check interval.
    const result = buildReadingReport(
      dataset({
        readings: [
          reading({ id: 1, date: '2026-01-01', odometer: 1000 }),
          reading({ id: 2, date: '2026-01-01', odometer: 1000 }),
          reading({ id: 3, date: '2026-01-11', odometer: 1100 }),
        ],
      }),
    );
    expect(widgetByKey(result.widgets, 'readingCount').value).toBe(3);
    expect(widgetByKey(result.widgets, 'distancePerInterval').value).toBe(100);
    expect(widgetByKey(result.widgets, 'avgIntervalDays').value).toBe(10);
    expect(widgetByKey(result.widgets, 'latestReading').value).toBe(1100);
  });

  it('keeps each vehicle separate, never pairing one with another', () => {
    // Both vehicles were read once. Pairing the van's January reading with the
    // generator's February one would invent a 31-day interval that never
    // happened for either vehicle.
    const result = buildReadingReport(
      dataset({
        scope: { kind: 'all' },
        vehicles: [
          { id: 1, name: 'Vito', odometerUnit: 'km' },
          { id: 2, name: 'Trailer', odometerUnit: 'km' },
        ],
        readings: [
          reading({ id: 1, vehicleId: 1, date: '2026-01-01', odometer: 1000 }),
          reading({ id: 2, vehicleId: 2, date: '2026-02-01', odometer: 5000 }),
        ],
      }),
    );
    expect(widgetByKey(result.widgets, 'avgIntervalDays').value).toBeNull();
    expect(widgetByKey(result.widgets, 'distancePerInterval').value).toBeNull();
    expect(widgetByKey(result.widgets, 'changeVsPrevious').value).toBeNull();
    // One km group, so it still collapses into a plain number.
    expect(widgetByKey(result.widgets, 'latestReading').value).toBe(5000);
    expect(widgetByKey(result.widgets, 'readingCount').value).toBe(2);
  });
});

describe('buildReadingReport — a single reading', () => {
  it('reports the position but nothing derived from two readings', () => {
    // One reading is a point, not a segment: there is no interval, no distance
    // and no change until the vehicle is read again.
    const result = buildReadingReport(
      dataset({ readings: [reading({ id: 1, odometer: 1000 })] }),
    );
    expect(widgetByKey(result.widgets, 'readingCount').value).toBe(1);
    expect(widgetByKey(result.widgets, 'latestReading').value).toBe(1000);
    expect(widgetByKey(result.widgets, 'minReading').value).toBe(1000);
    expect(widgetByKey(result.widgets, 'maxReading').value).toBe(1000);
    expect(widgetByKey(result.widgets, 'avgIntervalDays').value).toBeNull();
    expect(widgetByKey(result.widgets, 'distancePerInterval').value).toBeNull();
    expect(widgetByKey(result.widgets, 'changeVsPrevious').value).toBeNull();

    const intervals = chartByKey(result.charts, 'intervalTrend');
    if (intervals.kind !== 'line') {
      throw new Error('intervalTrend should be a line');
    }
    expect(intervals.points).toEqual([]);

    // A single point is still worth plotting on the trend.
    const trend = chartByKey(result.charts, 'readingTrend');
    if (trend.kind !== 'line') {
      throw new Error('readingTrend should be a line');
    }
    expect(trend.points).toEqual([{ x: 0, y: 1000 }]);
  });
});

describe('buildReadingReport — unbounded bounds', () => {
  it('buckets months from the data itself rather than from a padded range', () => {
    // Nothing in this tab divides a total by the length of the range: the cadence
    // is the mean of gaps the user actually recorded, so it stays computable for
    // an all-time selection. What an unbounded range must not do is pad the bars
    // with months nobody asked about.
    const result = buildReadingReport(
      dataset({
        bounds: null,
        readings: [
          reading({ id: 1, date: '2026-01-01', odometer: 1000 }),
          reading({ id: 2, date: '2026-02-18', odometer: 1450 }),
        ],
      }),
    );
    expect(widgetByKey(result.widgets, 'readingCount').value).toBe(2);
    expect(widgetByKey(result.widgets, 'avgIntervalDays').value).toBe(48);
    expect(widgetByKey(result.widgets, 'distancePerInterval').value).toBe(450);

    const perMonth = chartByKey(result.charts, 'readingsPerMonth');
    if (perMonth.kind !== 'bar') {
      throw new Error('readingsPerMonth should be a bar chart');
    }
    // Only observed months, in chronological order: no invented "current month".
    expect(perMonth.series[0].points).toEqual([
      { label: '2026-01', value: 1 },
      { label: '2026-02', value: 1 },
    ]);
  });
});
