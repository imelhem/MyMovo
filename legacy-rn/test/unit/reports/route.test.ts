/**
 * Route report unit tests.
 *
 * Two traps live in this tab and neither of them throws. The first is distance
 * precedence: a route can carry both a typed `distance` and an odometer pair, and
 * an odometer pair that moved BACKWARDS must contribute nothing rather than a
 * negative. The second is per-distance figures under an All-vehicles scope that
 * spans kilometres and engine hours -- there is no honest single number there,
 * only per-unit rows, and the widgets must refuse to invent a headline.
 *
 * The recorded-zero case is pinned too, because "no route logged" and "a route
 * logged for 0" are different statements and only one of them is null.
 *
 * Pure functions, literal fixtures: no database, no `fake-indexeddb`, no React.
 */
import type { Expense } from '@/db/expenses';
import type { FuelLog } from '@/db/fuelLogs';
import type { MaintenanceRecord } from '@/db/maintenance';
import type { Route } from '@/db/routes';
import { buildRouteReport, UNATTRIBUTED_DRIVER } from '@/reports/route';
import type { ChartSpec, ReportDataset, Widget } from '@/reports/types';

// --------------------------------------------------------------- fixtures ----

const VEHICLE = { id: 1, name: 'Vito', odometerUnit: 'km' } as const;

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

describe('buildRouteReport — empty dataset', () => {
  // Unbounded on purpose: with a bounded range the month buckets are padded so
  // gaps show as real zero-height bars, which is correct for a range the user
  // picked but would mean "three empty months" rather than "no data yet".
  const result = buildRouteReport(dataset({ bounds: null }));

  it('reports no data rather than zero for every widget', () => {
    // "0 km, 0 income, 0 per km" on an empty route log is a claim the user
    // cannot check. null renders as an em dash, which is honest.
    for (const widget of result.widgets) {
      expect(widget.value).toBeNull();
    }
  });

  it('emits the eight documented widgets in the documented order', () => {
    expect(result.widgets.map((widget) => widget.key)).toEqual([
      'routeDistanceTotal',
      'routeCount',
      'avgDistancePerRoute',
      'routeIncomeTotal',
      'routeDriverPayTotal',
      'routeNetTotal',
      'routeIncomePerDistance',
      'routeCostPerDistance',
    ]);
  });

  it('emits the four documented charts in the documented order', () => {
    expect(result.charts.map((chart) => chart.key)).toEqual([
      'monthlyRouteDistance',
      'monthlyRouteIncomeVsPay',
      'driverContribution',
      'routeTypeDistribution',
    ]);
  });

  it('leaves every chart empty', () => {
    const monthlyDistance = chartByKey(result.charts, 'monthlyRouteDistance');
    if (monthlyDistance.kind !== 'bar') {
      throw new Error('monthlyRouteDistance should be a bar chart');
    }
    expect(monthlyDistance.series.every((s) => s.points.length === 0)).toBe(
      true,
    );

    const incomeVsPay = chartByKey(result.charts, 'monthlyRouteIncomeVsPay');
    if (incomeVsPay.kind !== 'bar') {
      throw new Error('monthlyRouteIncomeVsPay should be a bar chart');
    }
    expect(incomeVsPay.series.every((s) => s.points.length === 0)).toBe(true);

    const byDriver = chartByKey(result.charts, 'driverContribution');
    if (byDriver.kind !== 'bar') {
      throw new Error('driverContribution should be a bar chart');
    }
    expect(byDriver.series[0].points).toEqual([]);

    const byType = chartByKey(result.charts, 'routeTypeDistribution');
    if (byType.kind !== 'donut') {
      throw new Error('routeTypeDistribution should be a donut');
    }
    // A donut of two zero slices is a grey ring; an empty one is a prompt.
    expect(byType.slices).toEqual([]);
  });
});

describe('buildRouteReport — mixed dataset', () => {
  /**
   * One typed trip in January (300 km, 400 in, 100 to the driver) and one route
   * in February whose distance was left blank, so it comes from the odometer
   * pair 1200 -> 1700 = 500. Operating cost over the same window is
   * 70 fuel + 100 expense + 50 service = 220.
   */
  const result = buildRouteReport(
    dataset({
      routes: [
        route({
          id: 1,
          distance: 300,
          income: 400,
          driverPay: 100,
          driverId: 1,
        }),
        route({
          id: 2,
          startDate: '2026-02-10',
          routeType: 'freight',
          startOdometer: 1200,
          endOdometer: 1700,
          income: 500,
          driverPay: 200,
          driverId: 2,
          createdAt: '2026-02-10 08:00:00',
        }),
      ],
      fuelLogs: [fuelLog({ id: 1 })],
      expenses: [expense({ id: 1 })],
      services: [service({ id: 1 })],
    }),
  );

  it('sums distance from the typed field and the odometer fallback together', () => {
    // 300 typed + 500 derived, not 300 or 800-with-a-double-count.
    expect(widgetByKey(result.widgets, 'routeDistanceTotal').value).toBe(800);
    expect(widgetByKey(result.widgets, 'routeCount').value).toBe(2);
    expect(widgetByKey(result.widgets, 'avgDistancePerRoute').value).toBe(400);
  });

  it('nets the money with routeNet semantics', () => {
    expect(widgetByKey(result.widgets, 'routeIncomeTotal').value).toBe(900);
    expect(widgetByKey(result.widgets, 'routeDriverPayTotal').value).toBe(300);
    // 900 - 300, the same subtraction `routeNet` performs.
    expect(widgetByKey(result.widgets, 'routeNetTotal').value).toBe(600);
  });

  it('divides income by distance for the earnings rate', () => {
    const widget = widgetByKey(result.widgets, 'routeIncomePerDistance');
    expect(widget.value).toBeCloseTo(900 / 800, 10);
    expect(widget.kind).toBe('pricePerDistance');
  });

  it('divides the whole operating bill by route distance', () => {
    // 220 of fuel + purchases + workshop time over 800 km. Blended fleet cost,
    // not a per-trip cost -- see the module header.
    const widget = widgetByKey(result.widgets, 'routeCostPerDistance');
    expect(widget.value).toBeCloseTo(220 / 800, 10);
    expect(widget.kind).toBe('pricePerDistance');
  });

  it('omits byUnit for a single-vehicle scope', () => {
    // One group collapses into a plain number; the breakdown rows would be noise.
    expect(
      widgetByKey(result.widgets, 'routeDistanceTotal').byUnit,
    ).toBeUndefined();
    expect(
      widgetByKey(result.widgets, 'routeIncomePerDistance').byUnit,
    ).toBeUndefined();
  });

  it('buckets the monthly charts by the route effective date', () => {
    const distance = chartByKey(result.charts, 'monthlyRouteDistance');
    if (distance.kind !== 'bar') {
      throw new Error('monthlyRouteDistance should be a bar chart');
    }
    expect(distance.series[0].nameKey).toBe('reports.series.routeDistance');
    // The bounded range 2026-01..2026-03 is padded so gaps show as real bars.
    expect(distance.series[0].points).toEqual([
      { label: '2026-01', value: 300 },
      { label: '2026-02', value: 500 },
      { label: '2026-03', value: 0 },
    ]);
  });

  it('plots income and driver pay as two adjacent series', () => {
    const chart = chartByKey(result.charts, 'monthlyRouteIncomeVsPay');
    if (chart.kind !== 'bar') {
      throw new Error('monthlyRouteIncomeVsPay should be a bar chart');
    }
    expect(chart.series.map((s) => s.nameKey)).toEqual([
      'reports.series.routeIncome',
      'reports.series.driverPay',
    ]);
    expect(chart.series[0].points.map((p) => p.value)).toEqual([400, 500, 0]);
    expect(chart.series[1].points.map((p) => p.value)).toEqual([100, 200, 0]);
  });

  it('ranks drivers by route income, labelled by id', () => {
    const chart = chartByKey(result.charts, 'driverContribution');
    if (chart.kind !== 'bar') {
      throw new Error('driverContribution should be a bar chart');
    }
    // The dataset carries no drivers table, so a pure module can only name a
    // driver by the id the route stores.
    expect(chart.series[0].points).toEqual([
      { label: '2', value: 500 },
      { label: '1', value: 400 },
    ]);
  });

  it('splits the donut by route type and keeps it summing to routeIncomeTotal', () => {
    const chart = chartByKey(result.charts, 'routeTypeDistribution');
    if (chart.kind !== 'donut') {
      throw new Error('routeTypeDistribution should be a donut');
    }
    expect(chart.slices).toEqual([
      { label: 'reports.slices.freight', value: 500 },
      { label: 'reports.slices.trip', value: 400 },
    ]);
    expect(sliceTotal(chart.slices)).toBe(
      widgetByKey(result.widgets, 'routeIncomeTotal').value,
    );
  });
});

describe('buildRouteReport — distance precedence', () => {
  it('prefers the typed distance over the odometer pair', () => {
    // 1200 -> 1700 would say 500, but the user entered 300 for this route. Their
    // own figure is the stronger evidence.
    const result = buildRouteReport(
      dataset({
        routes: [
          route({
            id: 1,
            distance: 300,
            startOdometer: 1200,
            endOdometer: 1700,
          }),
        ],
      }),
    );
    expect(widgetByKey(result.widgets, 'routeDistanceTotal').value).toBe(300);
  });

  it('falls back to the odometer pair when the distance field is blank', () => {
    const result = buildRouteReport(
      dataset({
        routes: [
          route({ id: 1, distance: 0, startOdometer: 1200, endOdometer: 1700 }),
        ],
      }),
    );
    expect(widgetByKey(result.widgets, 'routeDistanceTotal').value).toBe(500);
  });

  it('ignores an odometer pair that moved backwards or stood still', () => {
    // A correction (1700 -> 1200) and a duplicate reading (900 -> 900) are not
    // distances. Reporting them would subtract 200 km from the fleet's mileage.
    const result = buildRouteReport(
      dataset({
        routes: [
          route({ id: 1, distance: 300 }),
          route({
            id: 2,
            startOdometer: 1700,
            endOdometer: 1200,
          }),
          route({ id: 3, startOdometer: 900, endOdometer: 900 }),
        ],
      }),
    );
    expect(widgetByKey(result.widgets, 'routeDistanceTotal').value).toBe(300);
    // The routes still count, so the average divides by all three.
    expect(widgetByKey(result.widgets, 'routeCount').value).toBe(3);
    expect(widgetByKey(result.widgets, 'avgDistancePerRoute').value).toBe(100);
  });

  it('reports no distance at all when no route carries one', () => {
    // Three routes with neither a distance nor an odometer pair: the honest
    // answer is unknown, not 0 km, and every rate built on it is null too.
    const result = buildRouteReport(
      dataset({
        routes: [route({ id: 1, income: 400 }), route({ id: 2, income: 100 })],
        fuelLogs: [fuelLog({ id: 1 })],
      }),
    );
    expect(widgetByKey(result.widgets, 'routeCount').value).toBe(2);
    expect(widgetByKey(result.widgets, 'routeIncomeTotal').value).toBe(500);
    expect(widgetByKey(result.widgets, 'routeDistanceTotal').value).toBeNull();
    expect(widgetByKey(result.widgets, 'avgDistancePerRoute').value).toBeNull();
    expect(
      widgetByKey(result.widgets, 'routeIncomePerDistance').value,
    ).toBeNull();
    // divide() yields null on a zero denominator instead of Infinity.
    expect(
      widgetByKey(result.widgets, 'routeCostPerDistance').value,
    ).toBeNull();

    // The bars read 0 km rather than plotting an unmeasurable route as a real
    // zero-height bar: there is nothing to show, and the widget says so.
    const chart = chartByKey(result.charts, 'monthlyRouteDistance');
    if (chart.kind !== 'bar') {
      throw new Error('monthlyRouteDistance should be a bar chart');
    }
    expect(chart.series[0].points.map((p) => p.value)).toEqual([0, 0, 0]);
  });

  it('dates a route by startDate, then endDate, then createdAt', () => {
    // The same precedence dataset.ts uses to decide whether the route is in
    // range, so the monthly bars can never disagree with the filtered dataset.
    const result = buildRouteReport(
      dataset({
        routes: [
          route({
            id: 1,
            startDate: '2026-03-02',
            endDate: '2026-03-05',
            distance: 10,
          }),
          route({
            id: 2,
            startDate: null,
            endDate: '2026-02-11',
            distance: 20,
            createdAt: '2026-01-02 08:00:00',
          }),
          route({
            id: 3,
            startDate: null,
            endDate: null,
            distance: 30,
            createdAt: '2026-01-09 08:00:00',
          }),
        ],
      }),
    );
    const chart = chartByKey(result.charts, 'monthlyRouteDistance');
    if (chart.kind !== 'bar') {
      throw new Error('monthlyRouteDistance should be a bar chart');
    }
    // 30 in January (createdAt), 20 in February (endDate), 10 in March
    // (startDate): the first date a route actually has is the one it is filed
    // under.
    expect(chart.series[0].points).toEqual([
      { label: '2026-01', value: 30 },
      { label: '2026-02', value: 20 },
      { label: '2026-03', value: 10 },
    ]);
  });
});

describe('buildRouteReport — unbounded bounds', () => {
  it('keeps the totals and buckets months from the data itself', () => {
    // No per-day figure is derived from the range anywhere in this tab -- an
    // all-time total over an unknown span has no defensible day denominator, so
    // the module never invents one. What an unbounded range must not do is pad
    // the bars with months nobody asked about.
    const result = buildRouteReport(
      dataset({
        bounds: null,
        routes: [
          route({ id: 1, distance: 300, income: 400, driverPay: 100 }),
          route({
            id: 2,
            startDate: '2026-02-10',
            distance: 100,
            income: 200,
            createdAt: '2026-02-10 08:00:00',
          }),
        ],
      }),
    );
    expect(widgetByKey(result.widgets, 'routeDistanceTotal').value).toBe(400);
    expect(widgetByKey(result.widgets, 'routeIncomeTotal').value).toBe(600);

    const chart = chartByKey(result.charts, 'monthlyRouteDistance');
    if (chart.kind !== 'bar') {
      throw new Error('monthlyRouteDistance should be a bar chart');
    }
    expect(chart.series[0].points).toEqual([
      { label: '2026-01', value: 300 },
      { label: '2026-02', value: 100 },
    ]);
  });
});

describe('buildRouteReport — all vehicles across units', () => {
  /**
   * A km van with a 300 km trip and an hour-meter generator with 50 hours of
   * work. Adding 50 hours to 300 km produces a number with no interpretation, so
   * every per-distance widget must refuse a headline and answer per unit group.
   */
  const result = buildRouteReport(
    dataset({
      scope: { kind: 'all' },
      vehicles: [
        { id: 1, name: 'Vito', odometerUnit: 'km' },
        { id: 2, name: 'Generator', odometerUnit: 'hours' },
      ],
      routes: [
        route({ id: 1, distance: 300, income: 400, driverPay: 100 }),
        route({
          id: 2,
          vehicleId: 2,
          routeType: 'freight',
          distance: 50,
          income: 100,
          driverPay: 0,
        }),
      ],
      fuelLogs: [fuelLog({ id: 1, vehicleId: 1 })],
      expenses: [expense({ id: 1, vehicleId: 1 })],
    }),
  );

  it('reports no blended distance across km and hours', () => {
    const widget = widgetByKey(result.widgets, 'routeDistanceTotal');
    expect(widget.value).toBeNull();
    expect(widget.byUnit).toEqual([
      { unit: 'km', value: 300, vehicleCount: 1 },
      { unit: 'hours', value: 50, vehicleCount: 1 },
    ]);
  });

  it('reports a per-unit income rate instead of one blended rate', () => {
    const widget = widgetByKey(result.widgets, 'routeIncomePerDistance');
    expect(widget.value).toBeNull();
    // 500 of route income over each group's own distance.
    expect(widget.byUnit).toEqual([
      { unit: 'km', value: 500 / 300, vehicleCount: 1 },
      { unit: 'hours', value: 500 / 50, vehicleCount: 1 },
    ]);
  });

  it('reports a per-unit operating cost rate', () => {
    const widget = widgetByKey(result.widgets, 'routeCostPerDistance');
    expect(widget.value).toBeNull();
    // 170 of spend (fuel 70 + expense 100) against each group's distance.
    expect(widget.byUnit).toEqual([
      { unit: 'km', value: 170 / 300, vehicleCount: 1 },
      { unit: 'hours', value: 170 / 50, vehicleCount: 1 },
    ]);
  });

  it("divides the average distance by each group's own route count", () => {
    const widget = widgetByKey(result.widgets, 'avgDistancePerRoute');
    expect(widget.value).toBeNull();
    // One route in each group, so each average is that group's own distance --
    // not 350 km, which would be the fleet average with hours folded in.
    expect(widget.byUnit).toEqual([
      { unit: 'km', value: 300, vehicleCount: 1 },
      { unit: 'hours', value: 50, vehicleCount: 1 },
    ]);
  });

  it('sums money across units without a breakdown', () => {
    // Money is money: the generator's 100 is as additive as the van's 400.
    expect(widgetByKey(result.widgets, 'routeIncomeTotal').value).toBe(500);
    expect(widgetByKey(result.widgets, 'routeDriverPayTotal').value).toBe(100);
    expect(widgetByKey(result.widgets, 'routeNetTotal').value).toBe(400);
    expect(widgetByKey(result.widgets, 'routeCount').value).toBe(2);
    expect(
      widgetByKey(result.widgets, 'routeIncomeTotal').byUnit,
    ).toBeUndefined();
  });
});

describe('buildRouteReport — driver attribution', () => {
  it('keeps a route with no driver visible under the fallback label', () => {
    // The income was earned whether or not the user named the driver, so it is
    // kept rather than dropped -- otherwise the ranking would quietly disagree
    // with routeIncomeTotal.
    const result = buildRouteReport(
      dataset({
        routes: [
          route({ id: 1, income: 400, driverId: 1 }),
          route({ id: 2, income: 100, driverId: null }),
        ],
      }),
    );
    const chart = chartByKey(result.charts, 'driverContribution');
    if (chart.kind !== 'bar') {
      throw new Error('driverContribution should be a bar chart');
    }
    expect(chart.series[0].points).toEqual([
      { label: '1', value: 400 },
      { label: UNATTRIBUTED_DRIVER, value: 100 },
    ]);
    expect(
      chart.series[0].points.reduce((total, point) => total + point.value, 0),
    ).toBe(widgetByKey(result.widgets, 'routeIncomeTotal').value);
  });

  it('caps the driver ranking at six bars', () => {
    const routes = Array.from({ length: 8 }, (_, index) =>
      route({
        id: index + 1,
        income: (index + 1) * 10,
        driverId: index + 1,
      }),
    );
    const result = buildRouteReport(dataset({ routes }));
    const chart = chartByKey(result.charts, 'driverContribution');
    if (chart.kind !== 'bar') {
      throw new Error('driverContribution should be a bar chart');
    }
    expect(chart.series[0].points).toHaveLength(6);
    expect(chart.series[0].points[0]).toEqual({ label: '8', value: 80 });
  });
});

describe('buildRouteReport — boundary cases', () => {
  it('treats a recorded zero as a real zero, not as missing data', () => {
    // A route logged for nothing is something the user recorded. Null would claim
    // we do not know what it earned, which is a different and less useful
    // statement.
    const result = buildRouteReport(
      dataset({
        routes: [route({ id: 1, distance: 0, income: 0, driverPay: 0 })],
      }),
    );
    expect(widgetByKey(result.widgets, 'routeIncomeTotal').value).toBe(0);
    expect(widgetByKey(result.widgets, 'routeDriverPayTotal').value).toBe(0);
    expect(widgetByKey(result.widgets, 'routeNetTotal').value).toBe(0);
    // Distance is still unknown: nothing was driven, which is not 0 km covered.
    expect(widgetByKey(result.widgets, 'routeDistanceTotal').value).toBeNull();

    // A zero slice is dropped: a donut needs a whole, and a legend entry reading
    // "Trip - 0" tells the user nothing they cannot already see.
    const byType = chartByKey(result.charts, 'routeTypeDistribution');
    if (byType.kind !== 'donut') {
      throw new Error('routeTypeDistribution should be a donut');
    }
    expect(byType.slices).toEqual([]);
  });

  it('reports a null net when no route was logged, costs notwithstanding', () => {
    // "-220 with no routes" would read as a real loss on a report that simply
    // never recorded a trip.
    const result = buildRouteReport(
      dataset({ expenses: [expense({ id: 1, amount: 220 })] }),
    );
    expect(widgetByKey(result.widgets, 'routeNetTotal').value).toBeNull();
    expect(widgetByKey(result.widgets, 'routeIncomeTotal').value).toBeNull();
    expect(
      widgetByKey(result.widgets, 'routeCostPerDistance').value,
    ).toBeNull();
  });

  it('does not subtract driver pay from the operating cost rate', () => {
    // Driver pay is per route and already lives in routeNetTotal. Charging it to
    // the cost rate as well would bill the same 100 twice.
    const result = buildRouteReport(
      dataset({
        routes: [route({ id: 1, distance: 100, income: 200, driverPay: 100 })],
        fuelLogs: [fuelLog({ id: 1, cost: 70 })],
      }),
    );
    expect(widgetByKey(result.widgets, 'routeNetTotal').value).toBe(100);
    expect(
      widgetByKey(result.widgets, 'routeCostPerDistance').value,
    ).toBeCloseTo(70 / 100, 10);
  });
});
