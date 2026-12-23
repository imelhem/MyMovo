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
 * The EV, battery and hour-meter panels carry the same traps with different
 * clothes. A charge is paired with the meter reading BEFORE it, never with the
 * previous charge; a battery that improved is not negative wear; and a
 * kilometre-metered machine has no cost per hour at all.
 *
 * Pure functions, literal fixtures: no database, no `fake-indexeddb`, no React.
 */
import type { FuelLog } from '@/db/fuelLogs';
import type { Income } from '@/db/incomes';
import type { MaintenanceRecord } from '@/db/maintenance';
import { buildRefuelingReport } from '@/reports/refueling';
import type {
  ChartSpec,
  LinePoint,
  ReportDataset,
  Widget,
} from '@/reports/types';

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

/** The points of a line chart, or a thrown error if the key is not a line. */
const linePoints = (charts: ChartSpec[], key: string): LinePoint[] => {
  const found: ChartSpec | undefined = charts.find(
    (chart) => chart.key === key,
  );
  if (found?.kind !== 'line') {
    throw new Error(`no line chart named "${key}"`);
  }
  return found.points;
};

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

function income(overrides: Partial<Income> & { id: number }): Income {
  return {
    vehicleId: 1,
    date: '2026-01-10',
    time: null,
    source: 'Hire',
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

/** An electric log: energy instead of volume, and `cost` is the session cost. */
function chargeLog(
  overrides: Partial<FuelLog> & { id: number; chargingKwh: number },
): FuelLog {
  return fuelLog({
    fuelType: 'Electric',
    liters: 0,
    cost: 0,
    pricePerLiter: null,
    station: null,
    ...overrides,
  });
}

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

/**
 * Four charges on one EV, at 20_000, 20_320, 20_580 and 20_700 km, so the three
 * gaps are 320 km, 260 km and 120 km and the FIRST charge has no distance at
 * all.
 *
 * The rates exercise BOTH precedence branches: id 11 stores 0.45/kWh even though
 * its cost would derive 0.60, so a report that always divides would be caught
 * here, while ids 12 and 13 store nothing and must be derived. Id 14 is a free
 * home session: cost 0 and no stored rate, which is unpriceable rather than
 * free-to-average-in, so it must not drag the average down.
 */
const FOUR_CHARGES: FuelLog[] = [
  chargeLog({
    id: 11,
    date: '2026-01-05',
    odometer: 20_000,
    chargingKwh: 40,
    cost: 24,
    chargingCostPerKwh: 0.45,
    chargingLocation: 'home',
  }),
  chargeLog({
    id: 12,
    date: '2026-01-20',
    odometer: 20_320,
    chargingKwh: 50,
    cost: 40,
    chargingLocation: 'public',
  }),
  chargeLog({
    id: 13,
    date: '2026-02-10',
    odometer: 20_580,
    chargingKwh: 30,
    cost: 18,
    chargingLocation: 'public',
  }),
  chargeLog({
    id: 14,
    date: '2026-03-01',
    odometer: 20_700,
    chargingKwh: 20,
    chargingLocation: 'home',
  }),
];

/** Two home charges and nothing else: the public side of the ledger is blank. */
const TWO_HOME_CHARGES: FuelLog[] = [
  chargeLog({
    id: 51,
    date: '2026-01-05',
    odometer: 5_000,
    chargingKwh: 30,
    cost: 15,
    chargingCostPerKwh: 0.5,
    chargingLocation: 'home',
  }),
  chargeLog({
    id: 52,
    date: '2026-02-05',
    odometer: 5_240,
    chargingKwh: 40,
    cost: 20,
    chargingCostPerKwh: 0.5,
    chargingLocation: 'home',
  }),
];

/**
 * A pack losing capacity: 82 kWh at 20_000 km, 78 kWh at 21_100 km.
 *
 * The last log has a capacity but NO odometer, which is the case the reading
 * builder has to drop: without a position on the curve it would invent a second
 * point and could even become the "latest" capacity.
 */
const THREE_PACK_READINGS: FuelLog[] = [
  chargeLog({
    id: 61,
    date: '2026-01-05',
    odometer: 20_000,
    chargingKwh: 40,
    batteryCapacityKwh: 82,
  }),
  chargeLog({
    id: 62,
    date: '2026-02-10',
    odometer: 20_580,
    chargingKwh: 30,
    batteryCapacityKwh: 80,
  }),
  chargeLog({
    id: 63,
    date: '2026-03-15',
    odometer: 21_100,
    chargingKwh: 35,
    batteryCapacityKwh: 78,
  }),
  chargeLog({
    id: 64,
    date: '2026-03-20',
    odometer: null,
    chargingKwh: 10,
    batteryCapacityKwh: 60,
  }),
];

/** A pack whose measured capacity went UP: a replaced cell, not negative wear. */
const IMPROVED_PACK: FuelLog[] = [
  chargeLog({
    id: 71,
    date: '2026-01-05',
    odometer: 30_000,
    chargingKwh: 40,
    batteryCapacityKwh: 80,
  }),
  chargeLog({
    id: 72,
    date: '2026-03-01',
    odometer: 30_900,
    chargingKwh: 45,
    batteryCapacityKwh: 84,
  }),
];

/**
 * A generator metered in hours: two fuel sessions and two services that take the
 * hour counter 100 -> 160 -> 250 -> 250. The last service repeats the reading,
 * so it adds spend but no hours, which is exactly the case a naive
 * "last reading minus first" would also get right by luck and a per-pair average
 * would not.
 */
const PLANT_LOGS: FuelLog[] = [
  fuelLog({
    id: 81,
    vehicleId: 2,
    date: '2026-01-05',
    odometer: 100,
    liters: 20,
    cost: 60,
    pricePerLiter: 3,
  }),
  fuelLog({
    id: 83,
    vehicleId: 2,
    date: '2026-02-15',
    odometer: 250,
    liters: 25,
    cost: 50,
    pricePerLiter: 2,
  }),
];

const PLANT_SERVICES: MaintenanceRecord[] = [
  service({
    id: 82,
    vehicleId: 2,
    date: '2026-01-20',
    odometer: 160,
    totalCost: 40,
  }),
  service({
    id: 84,
    vehicleId: 2,
    date: '2026-03-05',
    odometer: 250,
    totalCost: 100,
  }),
];

/** The same plant data, scoped to the generator and metered in hours. */
function generatorDataset(
  overrides: Partial<ReportDataset> = {},
): ReportDataset {
  return dataset({
    scope: { kind: 'vehicle', id: 2 },
    vehicles: [{ id: 2, name: 'Generator', odometerUnit: 'hours' }],
    fuelLogs: PLANT_LOGS,
    services: PLANT_SERVICES,
    incomes: [income({ id: 1, vehicleId: 2, amount: 450 })],
    ...overrides,
  });
}

/** The identical rows re-owned by vehicle 1, which is metered in kilometres. */
const PLANT_AS_KILOMETRES: Partial<ReportDataset> = {
  scope: { kind: 'vehicle', id: 1 },
  fuelLogs: PLANT_LOGS.map((log) => ({ ...log, vehicleId: 1 })),
  services: PLANT_SERVICES.map((record) => ({
    ...record,
    vehicleId: 1,
  })),
  incomes: [income({ id: 1, vehicleId: 1, amount: 450 })],
};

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

  it('emits the documented widgets including electrical consumption readings', () => {
    expect(result.widgets.map((widget) => widget.key)).toEqual([
      'avgElectricConsumption',
      'lastElectricConsumption',
      'bestElectricConsumption',
      'worstElectricConsumption',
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
      'avgChargingEfficiency',
      'chargingCostPerKwh',
      'totalEnergyKwh',
      'homeChargingRate',
      'publicChargingRate',
      'homeChargingSpend',
      'publicChargingSpend',
      'batteryBaselineKwh',
      'batteryLatestKwh',
      'batteryLossPercent',
      'hoursTracked',
      'costPerHour',
      'incomePerHour',
    ]);
  });

  it('emits the nine documented charts in the documented order', () => {
    expect(result.charts.map((chart) => chart.key)).toEqual([
      'monthlyFuelCost',
      'monthlyFuelVolume',
      'fuelPriceTrend',
      'gasStationUsage',
      'fuelTypeDistribution',
      'fuelEfficiencyTrend',
      'chargingEfficiencyTrend',
      'batteryHealthTrend',
      'hourlyCostTrend',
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

  it('reports no electric, battery or hour-meter data either', () => {
    // These three panels are subsets: a fleet with no EV and no plant has no
    // charge, no pack reading and no hour-meter span. None of them is zero.
    for (const key of [
      'avgChargingEfficiency',
      'chargingCostPerKwh',
      'totalEnergyKwh',
      'homeChargingRate',
      'publicChargingRate',
      'homeChargingSpend',
      'publicChargingSpend',
      'batteryBaselineKwh',
      'batteryLatestKwh',
      'batteryLossPercent',
      'hoursTracked',
      'costPerHour',
      'incomePerHour',
    ]) {
      expect(widgetByKey(result.widgets, key).value).toBeNull();
    }
  });

  it('leaves the electric, battery and hour-meter charts empty', () => {
    for (const key of [
      'chargingEfficiencyTrend',
      'batteryHealthTrend',
      'hourlyCostTrend',
    ]) {
      expect(linePoints(result.charts, key)).toEqual([]);
    }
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

describe('buildRefuelingReport — electric charging', () => {
  const result = buildRefuelingReport(dataset({ fuelLogs: FOUR_CHARGES }));

  it('measures distance per kWh, not kWh per distance', () => {
    // 320 km on 50 kWh, 260 km on 30 kWh and 120 km on 20 kWh. The first charge
    // has no predecessor, so it is a top-up at an odometer, not a journey -- and
    // a HIGHER number is better here, the opposite of the tank figures.
    expect(
      widgetByKey(result.widgets, 'avgChargingEfficiency').value,
    ).toBeCloseTo((320 / 50 + 260 / 30 + 120 / 20) / 3, 10);
  });

  it('prefers the stored rate and derives it only when there is none', () => {
    // 0.45 was entered for a session that cost 24 on 40 kWh (0.60 derived), and
    // the other two store nothing. The free session prices to 0, which is an
    // unknown price rather than a free charge, so it is left out entirely.
    expect(widgetByKey(result.widgets, 'chargingCostPerKwh').value).toBeCloseTo(
      (0.45 + 40 / 50 + 18 / 30) / 3,
      10,
    );
  });

  it('totals the energy put into the battery', () => {
    expect(widgetByKey(result.widgets, 'totalEnergyKwh').value).toBe(140);
    expect(widgetByKey(result.widgets, 'totalEnergyKwh').kind).toBe('volume');
  });

  it('splits rate and spend by where the car was plugged in', () => {
    // Home is the single priced home session; the free one carries no rate, so
    // its 0 kWh of spend must not be added to a "0" it never earned.
    expect(widgetByKey(result.widgets, 'homeChargingRate').value).toBe(0.45);
    expect(widgetByKey(result.widgets, 'homeChargingSpend').value).toBe(24);
    expect(widgetByKey(result.widgets, 'publicChargingRate').value).toBeCloseTo(
      (40 / 50 + 18 / 30) / 2,
      10,
    );
    expect(widgetByKey(result.widgets, 'publicChargingSpend').value).toBe(58);
  });

  it('plots one efficiency point per charge that carries a distance', () => {
    // Chronological, with the distance covered on x -- the legacy screen plotted
    // these newest-first, which read as a pack losing range.
    expect(linePoints(result.charts, 'chargingEfficiencyTrend')).toEqual([
      { x: 320, y: 320 / 50 },
      { x: 260, y: 260 / 30 },
      { x: 120, y: 120 / 20 },
    ]);
  });

  it('never mixes kilometres with hours in the electric figures', () => {
    const fleet = buildRefuelingReport(
      dataset({
        scope: { kind: 'all' },
        vehicles: [
          { id: 1, name: 'Vito', odometerUnit: 'km' },
          { id: 2, name: 'Tractor', odometerUnit: 'hours' },
        ],
        fuelLogs: [
          ...FOUR_CHARGES,
          chargeLog({
            id: 15,
            vehicleId: 2,
            date: '2026-02-20',
            odometer: 400,
            chargingKwh: 20,
            cost: 10,
            chargingLocation: 'public',
          }),
        ],
      }),
    );
    // One blended headline would be km/kWh averaged with h/kWh, which is nothing.
    expect(
      widgetByKey(fleet.widgets, 'avgChargingEfficiency').value,
    ).toBeNull();
    expect(widgetByKey(fleet.widgets, 'avgChargingEfficiency').byUnit).toEqual([
      {
        unit: 'km',
        value: (320 / 50 + 260 / 30 + 120 / 20) / 3,
        vehicleCount: 1,
      },
      // One reading on the tractor: a point, not a segment.
      { unit: 'hours', value: null, vehicleCount: 1 },
    ]);
  });

  it('reports no electric data for a combustion-only vehicle', () => {
    const petrol = buildRefuelingReport(dataset({ fuelLogs: THREE_FILLS }));
    for (const key of [
      'avgChargingEfficiency',
      'chargingCostPerKwh',
      'totalEnergyKwh',
      'homeChargingRate',
      'publicChargingRate',
      'homeChargingSpend',
      'publicChargingSpend',
    ]) {
      expect(widgetByKey(petrol.widgets, key).value).toBeNull();
    }
    expect(linePoints(petrol.charts, 'chargingEfficiencyTrend')).toEqual([]);
  });

  it('skips an electric session with no energy instead of dividing by zero', () => {
    const result = buildRefuelingReport(
      dataset({
        fuelLogs: [
          chargeLog({
            id: 91,
            date: '2026-01-05',
            odometer: 20_000,
            chargingKwh: 40,
            cost: 20,
          }),
          // An Electric row with no kWh: it is an unmeasured session, not 0 kWh
          // for free, and it must not produce an Infinity efficiency.
          chargeLog({
            id: 92,
            date: '2026-01-20',
            odometer: 20_300,
            chargingKwh: 0,
            cost: 0,
          }),
        ],
      }),
    );
    expect(
      widgetByKey(result.widgets, 'avgChargingEfficiency').value,
    ).toBeNull();
    expect(widgetByKey(result.widgets, 'totalEnergyKwh').value).toBe(40);
    expect(linePoints(result.charts, 'chargingEfficiencyTrend')).toEqual([]);
  });
});

describe('buildRefuelingReport — home vs public charging', () => {
  const result = buildRefuelingReport(dataset({ fuelLogs: TWO_HOME_CHARGES }));

  it('reports the home side it has', () => {
    expect(widgetByKey(result.widgets, 'homeChargingRate').value).toBe(0.5);
    expect(widgetByKey(result.widgets, 'homeChargingSpend').value).toBe(35);
  });

  it('leaves the public side null rather than zero', () => {
    // The user has not discovered that public charging is free. They have never
    // charged in public at all, and 0 is a claim about the world.
    expect(widgetByKey(result.widgets, 'publicChargingRate').value).toBeNull();
    expect(widgetByKey(result.widgets, 'publicChargingSpend').value).toBeNull();
  });

  it('ignores a charge with no location on both sides', () => {
    const unlabelled = buildRefuelingReport(
      dataset({
        fuelLogs: [
          chargeLog({
            id: 101,
            date: '2026-01-05',
            odometer: 1_000,
            chargingKwh: 20,
            cost: 20,
            chargingLocation: null,
          }),
        ],
      }),
    );
    expect(
      widgetByKey(unlabelled.widgets, 'homeChargingRate').value,
    ).toBeNull();
    expect(
      widgetByKey(unlabelled.widgets, 'publicChargingRate').value,
    ).toBeNull();
  });
});

describe('buildRefuelingReport — battery health', () => {
  const result = buildRefuelingReport(
    dataset({ fuelLogs: THREE_PACK_READINGS }),
  );

  it('reads the baseline and latest capacity off the odometer axis', () => {
    expect(widgetByKey(result.widgets, 'batteryBaselineKwh').value).toBe(82);
    expect(widgetByKey(result.widgets, 'batteryLatestKwh').value).toBe(78);
  });

  it('reports loss as the fraction of the baseline that is gone', () => {
    // (82 - 78) / 82, NOT a percentage of 100 and NOT a drop from 82 to 78 read
    // as a 4 kWh figure: the tile says how much of the pack is left.
    expect(widgetByKey(result.widgets, 'batteryLossPercent').value).toBeCloseTo(
      4 / 82,
      10,
    );
  });

  it('plots capacity against distance covered, skipping a reading with no odometer', () => {
    // The 60 kWh logged at no odometer cannot be placed, and letting it in would
    // both invent a point and make it look like the pack collapsed.
    expect(linePoints(result.charts, 'batteryHealthTrend')).toEqual([
      { x: 20_000, y: 82 },
      { x: 20_580, y: 80 },
      { x: 21_100, y: 78 },
    ]);
  });

  it('reports exactly zero loss for a pack that improved', () => {
    // (80 - 84) / 80 is -5%: a replaced cell or a recalibrated meter, NOT wear.
    // A negative figure would read as a fault and would break every chart that
    // assumes a non-negative quantity.
    const improved = buildRefuelingReport(dataset({ fuelLogs: IMPROVED_PACK }));
    expect(widgetByKey(improved.widgets, 'batteryLossPercent').value).toBe(0);
    expect(widgetByKey(improved.widgets, 'batteryLatestKwh').value).toBe(84);
  });

  it('treats one pack reading as no change at all', () => {
    const single = buildRefuelingReport(
      dataset({ fuelLogs: [THREE_PACK_READINGS[0]] }),
    );
    expect(widgetByKey(single.widgets, 'batteryBaselineKwh').value).toBe(82);
    expect(widgetByKey(single.widgets, 'batteryLatestKwh').value).toBe(82);
    expect(widgetByKey(single.widgets, 'batteryLossPercent').value).toBeNull();
  });

  it('refuses to divide by a baseline of zero', () => {
    const dead = buildRefuelingReport(
      dataset({
        fuelLogs: [
          // A zero capacity is not a usable reading, so it is dropped rather
          // than becoming the baseline of a division by zero.
          chargeLog({
            id: 111,
            date: '2026-01-05',
            odometer: 1_000,
            chargingKwh: 10,
            batteryCapacityKwh: 0,
          }),
          chargeLog({
            id: 112,
            date: '2026-02-05',
            odometer: 1_100,
            chargingKwh: 10,
            batteryCapacityKwh: 70,
          }),
        ],
      }),
    );
    expect(widgetByKey(dead.widgets, 'batteryBaselineKwh').value).toBe(70);
    expect(widgetByKey(dead.widgets, 'batteryLossPercent').value).toBeNull();
  });
});

describe('buildRefuelingReport — hour-meter equipment', () => {
  const result = buildRefuelingReport(generatorDataset());

  it('tracks hours from the first reading to the last, services included', () => {
    // 100 h at the first fill to 250 h at the last: the two services in between
    // move the counter too, and ignoring them would understate both the span and
    // the spend behind it.
    expect(widgetByKey(result.widgets, 'hoursTracked').value).toBe(150);
  });

  it('divides fuel and service spend by the hours the machine ran', () => {
    // 60 + 40 + 50 + 100 = 250 over 150 hours.
    expect(widgetByKey(result.widgets, 'costPerHour').value).toBeCloseTo(
      250 / 150,
      10,
    );
  });

  it('divides earnings by the same hours', () => {
    expect(widgetByKey(result.widgets, 'incomePerHour').value).toBeCloseTo(
      450 / 150,
      10,
    );
  });

  it('plots the cost of each stretch that advanced the hour meter', () => {
    // Only the two stretches that moved forward and started on a spending
    // sample: the 40 spent across the 60 h to 160 h, then the 50 spent across
    // the 90 h to 250 h. The final service repeats 250 h and adds no stretch.
    expect(linePoints(result.charts, 'hourlyCostTrend')).toEqual([
      { x: 160, y: 40 / 60 },
      { x: 250, y: 50 / 90 },
    ]);
  });

  it('reports no hour-meter figures for a kilometre-metered vehicle', () => {
    // The identical rows, owned by a van. Money per kilometre is a different
    // question from money per hour, and the module never answers one with the
    // other.
    const van = buildRefuelingReport(dataset(PLANT_AS_KILOMETRES));
    expect(widgetByKey(van.widgets, 'hoursTracked').value).toBeNull();
    expect(widgetByKey(van.widgets, 'costPerHour').value).toBeNull();
    expect(widgetByKey(van.widgets, 'incomePerHour').value).toBeNull();
    expect(linePoints(van.charts, 'hourlyCostTrend')).toEqual([]);
  });

  it('reports no hourly cost for an all-vehicles scope with no plant', () => {
    const fleet = buildRefuelingReport(
      dataset({ scope: { kind: 'all' }, fuelLogs: TWO_HOME_CHARGES }),
    );
    expect(widgetByKey(fleet.widgets, 'hoursTracked').value).toBeNull();
    expect(widgetByKey(fleet.widgets, 'costPerHour').value).toBeNull();
    expect(widgetByKey(fleet.widgets, 'incomePerHour').value).toBeNull();
    expect(linePoints(fleet.charts, 'hourlyCostTrend')).toEqual([]);
  });

  it('reports a single hour reading as no span rather than no hours', () => {
    const once = buildRefuelingReport(
      generatorDataset({
        fuelLogs: [PLANT_LOGS[0]],
        services: [],
        incomes: [],
      }),
    );
    expect(widgetByKey(once.widgets, 'hoursTracked').value).toBeNull();
    expect(widgetByKey(once.widgets, 'costPerHour').value).toBeNull();
    // No earning logged is no income data, so the rate is unknown rather than a
    // confident zero -- the same distinction a total makes.
    expect(widgetByKey(once.widgets, 'incomePerHour').value).toBeNull();
  });
});

describe('electrical consumption readings', () => {
  it('uses charging-only intervals and a weighted average, including unmetered charges', () => {
    const result = buildRefuelingReport(dataset({fuelLogs: [
      fuelLog({id: 1, date: '2026-01-01', odometer: 1000, liters: 0, chargingKwh: 20}),
      fuelLog({id: 2, date: '2026-01-02', odometer: 1100, liters: 10}),
      fuelLog({id: 3, date: '2026-01-03', odometer: null, liters: 0, chargingKwh: 10}),
      fuelLog({id: 4, date: '2026-01-04', odometer: 1200, liters: 0, chargingKwh: 30}),
      fuelLog({id: 5, date: '2026-01-05', odometer: 1600, liters: 0, chargingKwh: 40}),
    ]}));
    expect(widgetByKey(result.widgets, 'avgElectricConsumption').value).toBeCloseTo(80/600*100);
    expect(widgetByKey(result.widgets, 'lastElectricConsumption').value).toBe(10);
    expect(widgetByKey(result.widgets, 'bestElectricConsumption').value).toBe(10);
    expect(widgetByKey(result.widgets, 'worstElectricConsumption').value).toBe(20);
  });
  it('keeps readings unknown for a single charge', () => {
    const result = buildRefuelingReport(dataset({fuelLogs: [fuelLog({id: 1, odometer: 100, liters: 0, chargingKwh: 20})]}));
    expect(widgetByKey(result.widgets, 'avgElectricConsumption').value).toBeNull();
  });
});
