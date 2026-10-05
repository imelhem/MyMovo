/**
 * Refueling report unit tests.
 *
 * The trap this suite exists to catch is the fuel one. A refuel is a point in a
 * series, not a standalone record: the distance a tank covered only exists
 * BETWEEN two fills of the same vehicle. Getting that pairing wrong does not
 * throw -- it quietly reports plausible-looking nonsense.
 *
 * The other trap is zero. A fill with no volume has no efficiency, and
 * `distance / 0` is Infinity, which would render as "∞ km/L" and poison the
 * average, the best, the worst and the trend line at once. So every fixture
 * below asserts null rather than 0 or Infinity for anything uncomputable.
 *
 * Pure functions, literal fixtures: no database, no `fake-indexeddb`, no React.
 */
import type { FuelLog } from '@/db/fuelLogs';
import { buildRefuelingReport } from '@/reports/refueling';
import type { ReportDataset, Widget } from '@/reports/types';

// --------------------------------------------------------------- fixtures ----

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

function dataset(overrides: Partial<ReportDataset> = {}): ReportDataset {
  return {
    bounds: { from: '2026-01-01', to: '2026-03-31' },
    scope: { kind: 'vehicle', id: 1 },
    vehicles: [{ id: 1, name: 'Vito', odometerUnit: 'km' }],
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

/** The three fills shared by most tests: 400 km then 500 km covered. */
const THREE_FILLS: FuelLog[] = [
  fuelLog({
    id: 1,
    date: '2026-01-05',
    odometer: 10_000,
    liters: 40,
    cost: 70,
    pricePerLiter: 1.75,
    station: 'Shell',
    fuelType: 'Gasoline',
  }),
  fuelLog({
    id: 2,
    date: '2026-01-20',
    odometer: 10_400,
    liters: 45,
    cost: 76.5,
    pricePerLiter: 1.7,
    station: 'Shell',
    fuelType: 'Gasoline',
  }),
  fuelLog({
    id: 3,
    date: '2026-02-10',
    odometer: 10_900,
    liters: 42,
    cost: 84,
    pricePerLiter: 2,
    station: 'BP',
    fuelType: 'Diesel',
  }),
];

// -------------------------------------------------------------------- tests ----

describe('buildRefuelingReport — empty dataset', () => {
  // An unbounded range so the month buckets come from the data: with no data
  // there are no buckets at all, which is the "no refuels yet" case.
  const result = buildRefuelingReport(dataset({ bounds: null }));

  it('reports no data rather than zero for every widget', () => {
    // 0 refuels is not "0 litres, 0 spend, 0 km/L". The UI shows an em dash.
    for (const widget of result.widgets) {
      expect(widget.value).toBeNull();
    }
  });

  it('emits the thirteen documented widgets in the documented order', () => {
    expect(result.widgets.map((widget) => widget.key)).toEqual([
      'fuelCostTotal',
      'fuelVolumeTotal',
      'refuelCount',
      'avgFuelPrice',
      'lowestFuelPrice',
      'highestFuelPrice',
      'avgEfficiency',
      'bestEfficiency',
      'worstEfficiency',
      'avgDistanceBetweenRefuels',
      'avgDaysBetweenRefuels',
      'estimatedRemainingRange',
      'monthlyFuelProjection',
    ]);
  });

  it('emits the six documented charts in the documented order', () => {
    expect(result.charts.map((chart) => chart.key)).toEqual([
      'monthlyFuelCost',
      'monthlyFuelVolume',
      'fuelPriceTrend',
      'gasStationUsage',
      'fuelTypeDistribution',
      'fuelEfficiencyTrend',
    ]);
  });

  it('leaves every chart empty', () => {
    for (const chart of result.charts) {
      if (chart.kind === 'bar') {
        expect(chart.series.every((s) => s.points.length === 0)).toBe(true);
      } else if (chart.kind === 'line') {
        expect(chart.points).toEqual([]);
      } else {
        expect(chart.slices).toEqual([]);
      }
    }
  });

  it('projects nothing without a bounded range to identify the current month', () => {
    // "All time" has no month in progress, so there is nothing to extrapolate.
    expect(
      widgetByKey(result.widgets, 'monthlyFuelProjection').value,
    ).toBeNull();
  });
});

describe('buildRefuelingReport — mixed dataset', () => {
  const result = buildRefuelingReport(dataset({ fuelLogs: THREE_FILLS }));

  it('totals spend, volume and refuel count', () => {
    expect(widgetByKey(result.widgets, 'fuelCostTotal').value).toBe(230.5);
    expect(widgetByKey(result.widgets, 'fuelVolumeTotal').value).toBe(127);
    expect(widgetByKey(result.widgets, 'refuelCount').value).toBe(3);
    expect(widgetByKey(result.widgets, 'fuelVolumeTotal').kind).toBe('volume');
  });

  it('averages, min and max the fuel price across priced fills', () => {
    expect(widgetByKey(result.widgets, 'avgFuelPrice').value).toBeCloseTo(
      (1.75 + 1.7 + 2) / 3,
      10,
    );
    expect(widgetByKey(result.widgets, 'lowestFuelPrice').value).toBe(1.7);
    expect(widgetByKey(result.widgets, 'highestFuelPrice').value).toBe(2);
  });

  it('measures efficiency between consecutive fills of the same vehicle', () => {
    // 400 km / 45 L and 500 km / 42 L. The first fill has no predecessor, so it
    // has no efficiency -- it is a full tank at an odometer, not a journey.
    expect(widgetByKey(result.widgets, 'bestEfficiency').value).toBeCloseTo(
      500 / 42,
      10,
    );
    expect(widgetByKey(result.widgets, 'worstEfficiency').value).toBeCloseTo(
      400 / 45,
      10,
    );
    expect(widgetByKey(result.widgets, 'avgEfficiency').value).toBeCloseTo(
      (400 / 45 + 500 / 42) / 2,
      10,
    );
  });

  it('averages the distance and the days between refuels', () => {
    expect(widgetByKey(result.widgets, 'avgDistanceBetweenRefuels').value).toBe(
      450,
    );
    // 2026-01-05 -> 01-20 is 15 days, 01-20 -> 02-10 is 21.
    expect(widgetByKey(result.widgets, 'avgDaysBetweenRefuels').value).toBe(18);
  });

  it('estimates remaining range from the latest efficiency and latest fill', () => {
    // 500/42 km per litre, the most recent fill put 42 L in: 500 km of range.
    expect(
      widgetByKey(result.widgets, 'estimatedRemainingRange').value,
    ).toBeCloseTo(500, 10);
  });

  it('projects the current month from complete months only', () => {
    // The range ends 2026-03-31, so March is in progress and excluded. January
    // (70 + 76.5) and February (84) are complete: 230.5 / 2.
    expect(
      widgetByKey(result.widgets, 'monthlyFuelProjection').value,
    ).toBeCloseTo(115.25, 10);
  });

  it('breaks spend down by station and volume by fuel type', () => {
    const stations = result.charts.find(
      (chart) => chart.key === 'gasStationUsage',
    );
    if (stations?.kind !== 'donut') {
      throw new Error('gasStationUsage should be a donut');
    }
    expect(stations.slices).toEqual([
      { label: 'Shell', value: 146.5 },
      { label: 'BP', value: 84 },
    ]);

    const types = result.charts.find(
      (chart) => chart.key === 'fuelTypeDistribution',
    );
    if (types?.kind !== 'donut') {
      throw new Error('fuelTypeDistribution should be a donut');
    }
    expect(types.slices).toEqual([
      { label: 'Gasoline', value: 85 },
      { label: 'Diesel', value: 42 },
    ]);
  });

  it('plots one price point and two efficiency points', () => {
    const prices = result.charts.find((c) => c.key === 'fuelPriceTrend');
    if (prices?.kind !== 'line') {
      throw new Error('fuelPriceTrend should be a line');
    }
    expect(prices.points).toEqual([
      { x: 0, y: 1.75 },
      { x: 1, y: 1.7 },
      { x: 2, y: 2 },
    ]);

    const efficiency = result.charts.find(
      (c) => c.key === 'fuelEfficiencyTrend',
    );
    if (efficiency?.kind !== 'line') {
      throw new Error('fuelEfficiencyTrend should be a line');
    }
    expect(efficiency.points).toHaveLength(2);
    expect(efficiency.points[0].y).toBeCloseTo(400 / 45, 10);
  });

  it('buckets monthly cost and volume across the bounded range', () => {
    const cost = result.charts.find((chart) => chart.key === 'monthlyFuelCost');
    if (cost?.kind !== 'bar') {
      throw new Error('monthlyFuelCost should be a bar chart');
    }
    expect(cost.series[0].points).toEqual([
      { label: '2026-01', value: 146.5 },
      { label: '2026-02', value: 84 },
      { label: '2026-03', value: 0 },
    ]);

    const volume = result.charts.find(
      (chart) => chart.key === 'monthlyFuelVolume',
    );
    if (volume?.kind !== 'bar') {
      throw new Error('monthlyFuelVolume should be a bar chart');
    }
    expect(volume.series[0].points.map((p) => p.value)).toEqual([85, 42, 0]);
  });
});

describe('buildRefuelingReport — all vehicles across units', () => {
  /**
   * A km car and an hour-meter generator, both fuelled. Their km/L figures are
   * not comparable and must never be averaged into one number.
   */
  const result = buildRefuelingReport(
    dataset({
      scope: { kind: 'all' },
      vehicles: [
        { id: 1, name: 'Vito', odometerUnit: 'km' },
        { id: 2, name: 'Generator', odometerUnit: 'hours' },
      ],
      fuelLogs: [
        fuelLog({
          id: 1,
          vehicleId: 1,
          date: '2026-01-05',
          odometer: 10_000,
          liters: 40,
          cost: 70,
        }),
        fuelLog({
          id: 2,
          vehicleId: 1,
          date: '2026-01-20',
          odometer: 10_400,
          liters: 45,
          cost: 76.5,
        }),
        fuelLog({
          id: 3,
          vehicleId: 2,
          date: '2026-01-05',
          odometer: 10,
          liters: 20,
          cost: 40,
          pricePerLiter: 2,
        }),
        fuelLog({
          id: 4,
          vehicleId: 2,
          date: '2026-01-25',
          odometer: 30,
          liters: 20,
          cost: 40,
          pricePerLiter: 2,
        }),
      ],
    }),
  );

  it('reports no blended efficiency across km and hours', () => {
    const widget = widgetByKey(result.widgets, 'avgEfficiency');
    expect(widget.value).toBeNull();
    expect(widget.byUnit).toEqual([
      { unit: 'km', value: 400 / 45, vehicleCount: 1 },
      { unit: 'hours', value: 20 / 20, vehicleCount: 1 },
    ]);
  });

  it('reports per-unit best and worst efficiency too', () => {
    expect(widgetByKey(result.widgets, 'bestEfficiency').byUnit).toEqual([
      { unit: 'km', value: 400 / 45, vehicleCount: 1 },
      { unit: 'hours', value: 1, vehicleCount: 1 },
    ]);
    expect(widgetByKey(result.widgets, 'worstEfficiency').value).toBeNull();
  });

  it('reports per-unit distance between refuels and no single range', () => {
    expect(
      widgetByKey(result.widgets, 'avgDistanceBetweenRefuels').byUnit,
    ).toEqual([
      { unit: 'km', value: 400, vehicleCount: 1 },
      { unit: 'hours', value: 20, vehicleCount: 1 },
    ]);
    const remaining = widgetByKey(result.widgets, 'estimatedRemainingRange');
    expect(remaining.value).toBeNull();
    expect(remaining.byUnit).toEqual([
      { unit: 'km', value: (400 / 45) * 45, vehicleCount: 1 },
      { unit: 'hours', value: 1 * 20, vehicleCount: 1 },
    ]);
  });

  it('still totals money and volume across the fleet', () => {
    // Money and volume are unit-free, so these DO combine.
    expect(widgetByKey(result.widgets, 'fuelCostTotal').value).toBe(
      70 + 76.5 + 40 + 40,
    );
    expect(widgetByKey(result.widgets, 'refuelCount').value).toBe(4);
  });
});

describe('buildRefuelingReport — boundary cases', () => {
  it('never produces Infinity from a zero-volume fill', () => {
    // distance / 0 would be Infinity and would take the average, best, worst,
    // trend and remaining-range figures down with it.
    const result = buildRefuelingReport(
      dataset({
        fuelLogs: [
          fuelLog({ id: 1, date: '2026-01-05', odometer: 10_000 }),
          fuelLog({
            id: 2,
            date: '2026-01-20',
            odometer: 10_400,
            liters: 0,
            cost: 0,
            pricePerLiter: null,
          }),
        ],
      }),
    );
    expect(widgetByKey(result.widgets, 'avgEfficiency').value).toBeNull();
    expect(widgetByKey(result.widgets, 'bestEfficiency').value).toBeNull();
    expect(widgetByKey(result.widgets, 'worstEfficiency').value).toBeNull();
    expect(
      widgetByKey(result.widgets, 'estimatedRemainingRange').value,
    ).toBeNull();

    const efficiency = result.charts.find(
      (chart) => chart.key === 'fuelEfficiencyTrend',
    );
    if (efficiency?.kind !== 'line') {
      throw new Error('fuelEfficiencyTrend should be a line');
    }
    expect(efficiency.points).toEqual([]);

    for (const widget of result.widgets) {
      expect(Number.isFinite(widget.value ?? 0)).toBe(true);
    }
  });

  it('derives a missing price from cost over volume and skips unpriceable fills', () => {
    const result = buildRefuelingReport(
      dataset({
        fuelLogs: [
          fuelLog({
            id: 1,
            date: '2026-01-05',
            odometer: 10_000,
            cost: 70,
            pricePerLiter: null,
          }),
          // No price and no volume: nothing to price, so it is not counted as a
          // free refill.
          fuelLog({
            id: 2,
            date: '2026-01-20',
            odometer: 10_400,
            cost: 0,
            pricePerLiter: null,
          }),
        ],
      }),
    );
    expect(widgetByKey(result.widgets, 'avgFuelPrice').value).toBeCloseTo(
      70 / 40,
      10,
    );
    const prices = result.charts.find(
      (chart) => chart.key === 'fuelPriceTrend',
    );
    if (prices?.kind !== 'line') {
      throw new Error('fuelPriceTrend should be a line');
    }
    expect(prices.points).toHaveLength(1);
  });

  it('refuses to project from a range with no complete month', () => {
    // Only January, and the range ends inside January: extrapolating a partial
    // month to 30 days would assume a refuel cadence the data does not show.
    const result = buildRefuelingReport(
      dataset({
        bounds: { from: '2026-01-01', to: '2026-01-31' },
        fuelLogs: [
          fuelLog({ id: 1, date: '2026-01-05', odometer: 10_000 }),
          fuelLog({ id: 2, date: '2026-01-20', odometer: 10_400 }),
        ],
      }),
    );
    expect(
      widgetByKey(result.widgets, 'monthlyFuelProjection').value,
    ).toBeNull();
  });

  it('treats a single fill as no efficiency and no distance travelled', () => {
    // One reading is a point, not a segment.
    const result = buildRefuelingReport(
      dataset({
        fuelLogs: [fuelLog({ id: 1, date: '2026-01-05', odometer: 10_000 })],
      }),
    );
    expect(widgetByKey(result.widgets, 'avgEfficiency').value).toBeNull();
    expect(
      widgetByKey(result.widgets, 'avgDistanceBetweenRefuels').value,
    ).toBeNull();
    expect(
      widgetByKey(result.widgets, 'avgDaysBetweenRefuels').value,
    ).toBeNull();
    expect(widgetByKey(result.widgets, 'fuelCostTotal').value).toBe(70);
    // No previous efficiency exists, so the range is unknown rather than zero.
    expect(
      widgetByKey(result.widgets, 'estimatedRemainingRange').value,
    ).toBeNull();
  });

  it('ignores an odometer correction when pairing fills', () => {
    // 1450 -> 1200 is a correction, not a 250 km reverse trip, so it yields no
    // distance. Only the 1200 -> 1250 gap counts.
    const result = buildRefuelingReport(
      dataset({
        fuelLogs: [
          fuelLog({ id: 1, date: '2026-01-05', odometer: 1450 }),
          fuelLog({ id: 2, date: '2026-02-01', odometer: 1200 }),
          fuelLog({ id: 3, date: '2026-02-10', odometer: 1250 }),
        ],
      }),
    );
    expect(widgetByKey(result.widgets, 'avgDistanceBetweenRefuels').value).toBe(
      50,
    );
  });
});
