/**
 * Route report — the trips, the freight, and what they left behind.
 *
 * This tab answers the questions a driver-owner actually asks of a route log:
 * how far did the fleet go, what did each trip earn, what did it cost to run,
 * and who did the work.
 *
 * DISTANCE PRECEDENCE: THE ROOM, THEN THE ODOMETER
 * -----------------------------------------------
 * A route carries two possible distances. `distance` is what the user typed on
 * the form, and the schema reads a NULL column as 0, so a positive `distance` is
 * a real measurement and wins. A zero means the field was left blank, and the
 * odometer pair (`endOdometer - startOdometer`) is the derived answer. The odometer
 * pair is only a fallback: it is the difference between two typed numbers, so it
 * is weaker evidence than a distance entered once. A pair that did not move
 * forward -- an odometer correction, or the same reading written twice -- yields
 * null rather than a negative distance, and a route with neither source simply
 * contributes nothing to the distance totals instead of a fake zero.
 *
 * A ROUTE'S DATE IS THE FIRST ONE IT HAS
 * -------------------------------------
 * `startDate` may be null on a route that only records an end date and vice
 * versa, so the monthly charts bucket on `startDate`, else `endDate`, else
 * `createdAt` -- the same precedence `dataset.ts` uses to decide whether a route
 * is in range at all. Two tabs of one report must not disagree about which month
 * a route belongs to.
 *
 * DISTANCE IS NEVER SUMMED ACROSS UNITS
 * -------------------------------------
 * Every per-distance figure here -- total, average per route, income per
 * distance, cost per distance -- is produced per unit group via `unitGroups()` +
 * `breakdown()`. Kilometres must never be added to miles, and hour-meter
 * equipment (tractors, generators) is not a distance at all. With more than one
 * unit group there is no honest single headline number, so `value` is null and
 * the `byUnit` rows carry the answer.
 *
 * COST PER DISTANCE BLENDS THE WHOLE OPERATING BILL
 * -------------------------------------------------
 * There is no cost column on a route, so the denominator's other side is the
 * same disjoint fuel + expense + service total the general report uses, over the
 * SAME scoped vehicles and date window. That makes it a fleet operating rate
 * ("what does a kilometre cost to run"), NOT a per-trip cost: it includes fuel,
 * purchases and workshop time for the whole period, and includes costs incurred
 * on days with no route at all. It is deliberately not `net` -- driver pay is
 * per route and is already in `routeNetTotal`, so charging it here as well would
 * bill the same euro twice.
 *
 * DRIVERS ARE IDENTIFIED BY ID
 * ----------------------------
 * `Route.driverId` is a foreign key and `ReportDataset` carries no drivers
 * table, so a driver NAME is not available to a pure module: attributed routes
 * are labelled by id and the UI (which already holds `drivers` for the route
 * screen) resolves the name. Routes with no driver at all keep their income
 * visible under `UNATTRIBUTED_DRIVER` rather than disappearing, so the ranking
 * still adds up to `routeIncomeTotal`.
 */
import {
  breakdown,
  divide,
  groupTotals,
  monthBuckets,
  monthKey,
  ranked,
  sum,
  unitGroups,
} from './series';
import type {
  ChartSpec,
  OdometerUnit,
  ReportDataset,
  ReportResult,
  UnitBreakdown,
  Widget,
} from './types';

/** The row shape `ReportDataset` already carries, so no db import is needed. */
type RouteRow = ReportDataset['routes'][number];

/** Donut label per stored route type. The column is a closed two-value union. */
const ROUTE_TYPE_LABEL_KEYS: Record<RouteRow['routeType'], string> = {
  trip: 'reports.slices.trip',
  freight: 'reports.slices.freight',
};

/**
 * Donut / bar label for a route driven by nobody.
 *
 * Exported so the i18n layer can localise it like any other slice label, and
 * named so the fallback is visible in the report's output rather than a stray
 * empty legend entry. The income was earned either way, so it is kept rather
 * than dropped.
 */
export const UNATTRIBUTED_DRIVER = 'reports.slices.unattributedDriver';

// ------------------------------------------------------------------ totals ----

/**
 * Sum, or null when there is nothing to sum.
 *
 * Distinguishes "no routes logged" (null) from "a route logged as 0", which a
 * raw `sum([])` would collapse into the same misleading answer.
 */
function totalOrNull(values: number[]): number | null {
  return values.length === 0 ? null : sum(values);
}

/** `a / b` where either side being unknown makes the whole answer unknown. */
function ratio(
  numerator: number | null,
  denominator: number | null,
): number | null {
  if (numerator == null || denominator == null) {
    return null;
  }
  return divide(numerator, denominator);
}

/**
 * Bar-chart label for a month bucket.
 *
 * Deliberately the raw `YYYY-MM` key: a short month NAME needs a locale, and
 * `Intl`/`toLocaleString` in a pure module would make the output depend on the
 * device locale (and on Node's ICU data under Jest). The UI receives the key and
 * renders the label it wants.
 */
function monthLabel(key: string): string {
  return key;
}

/** The month bucket a route belongs to. */
function keyOf(date: string): string {
  return monthKey(date);
}

/**
 * The date a route is dated by: `startDate`, else `endDate`, else `createdAt`.
 *
 * Same precedence as `dataset.ts`'s range filter, so the monthly buckets and the
 * in-range selection can never disagree.
 */
function effectiveDate(route: RouteRow): string {
  return route.startDate ?? route.endDate ?? route.createdAt;
}

/** What one route left after the driver was paid. */
function netOf(route: RouteRow): number {
  // Mirrors `routeNet` in `src/db/routes.ts`. Re-implemented rather than
  // imported: this module may only reach for `./series` and `./types`, and a
  // one-line subtraction is not worth a runtime dependency on the db layer.
  return route.income - route.driverPay;
}

/**
 * Distance covered by one route.
 *
 * Precedence is documented in the header: a positive `distance` wins, the
 * odometer pair is the fallback, and a pair that did not move forward is not a
 * distance at all.
 */
function distanceOf(route: RouteRow): number | null {
  if (Number.isFinite(route.distance) && route.distance > 0) {
    return route.distance;
  }
  const start = route.startOdometer;
  const end = route.endOdometer;
  if (start == null || end == null) {
    return null;
  }
  const delta = end - start;
  return delta > 0 ? delta : null;
}

// ------------------------------------------------------------------ samples ----

/**
 * A route reduced to the fields this report needs.
 *
 * Carrying the derived distance, the effective date and the net alongside the
 * row means every widget and every chart bucket reads the same values, so the
 * headline totals can never drift from the monthly bars.
 */
type RouteSample = {
  vehicleId: number;
  date: string;
  distance: number | null;
  income: number;
  driverPay: number;
  net: number;
  routeType: RouteRow['routeType'];
  driverId: number | null;
};

function routeSamples(routes: RouteRow[]): RouteSample[] {
  return routes.map((route) => ({
    vehicleId: route.vehicleId,
    date: effectiveDate(route),
    distance: distanceOf(route),
    income: route.income,
    driverPay: route.driverPay,
    net: netOf(route),
    routeType: route.routeType,
    driverId: route.driverId,
  }));
}

/** Total distance for one unit group, or null when nothing could be measured. */
function groupDistance(
  samples: RouteSample[],
  vehicleIds: number[],
): number | null {
  const scoped = new Set(vehicleIds);
  return totalOrNull(
    samples
      .filter((sample) => scoped.has(sample.vehicleId))
      .map((sample) => sample.distance)
      .filter((distance): distance is number => distance != null),
  );
}

/** Routes driven by one unit group's vehicles. */
function groupRouteCount(
  samples: RouteSample[],
  vehicleIds: number[],
): number | null {
  const scoped = new Set(vehicleIds);
  const count = samples.filter((sample) => scoped.has(sample.vehicleId)).length;
  return count === 0 ? null : count;
}

/**
 * Total operating spend for the scoped vehicles, over the same date window.
 *
 * The three buckets are the disjoint ones the general report documents: fuel
 * (`fuel_logs.cost`), purchases (`expenses.amount`) and workshop time
 * (`services.totalCost`). Null only when not one of them has a row in range, so
 * a genuinely empty bucket contributes 0 to the rate rather than voiding it.
 */
function operatingCostTotal(dataset: ReportDataset): number | null {
  const fuelTotal = totalOrNull(dataset.fuelLogs.map((log) => log.cost));
  const expenseTotal = totalOrNull(dataset.expenses.map((row) => row.amount));
  const serviceTotal = totalOrNull(
    dataset.services.map((row) => row.totalCost),
  );
  return totalOrNull([
    ...(fuelTotal != null ? [fuelTotal] : []),
    ...(expenseTotal != null ? [expenseTotal] : []),
    ...(serviceTotal != null ? [serviceTotal] : []),
  ]);
}

// -------------------------------------------------------------- attribution ----

/**
 * Label -> route income per driver.
 *
 * Label is the driver id, or the exported fallback when the route names no
 * driver; see the header note on why a name is not available here.
 */
function driverTotals(samples: RouteSample[]): Map<string, number> {
  return groupTotals(
    samples,
    (sample) =>
      sample.driverId == null ? UNATTRIBUTED_DRIVER : String(sample.driverId),
    (sample) => sample.income,
  );
}

/** Label -> route income per route type. */
function routeTypeTotals(samples: RouteSample[]): Map<string, number> {
  return groupTotals(
    samples,
    (sample) => ROUTE_TYPE_LABEL_KEYS[sample.routeType],
    (sample) => sample.income,
  );
}

/**
 * Every total, largest first, with no cap.
 *
 * `ranked()` owns the ordering rule (descending, ties by label) so the donut
 * never reshuffles between renders; passing the map's own size as the limit is
 * how a ranked bar chart's "top N" becomes a complete listing.
 */
function descending(
  totals: Map<string, number>,
): { label: string; value: number }[] {
  return ranked(totals, totals.size);
}

// ------------------------------------------------------------------ report ----

export function buildRouteReport(dataset: ReportDataset): ReportResult {
  const samples = routeSamples(dataset.routes);
  const groups = unitGroups(dataset);
  const isSingleVehicle = dataset.scope.kind === 'vehicle';

  // Money is money: no unit split, and no `byUnit` rows on these three.
  const routeIncomeTotal = totalOrNull(samples.map((sample) => sample.income));
  const routeDriverPayTotal = totalOrNull(
    samples.map((sample) => sample.driverPay),
  );
  // Null with no routes at all: "net 0" over an empty log would read as a real
  // result on a report that simply never recorded a trip.
  const routeNetTotal = totalOrNull(samples.map((sample) => sample.net));
  const costTotal = operatingCostTotal(dataset);

  /** Runs a per-unit calculator and returns the widget's value plus rows. */
  const perUnit = (
    calculate: (unit: OdometerUnit, vehicleIds: number[]) => number | null,
  ): { value: number | null; byUnit?: UnitBreakdown[] } =>
    breakdown(groups, calculate, { singleUnit: isSingleVehicle });

  const routeDistanceTotal = perUnit((_unit, vehicleIds) =>
    groupDistance(samples, vehicleIds),
  );

  // Divided by the routes OF THAT GROUP, not by the fleet's route count: an
  // hour-meter's trips would otherwise drag a van's average distance down.
  const avgDistancePerRoute = perUnit((_unit, vehicleIds) =>
    ratio(
      groupDistance(samples, vehicleIds),
      groupRouteCount(samples, vehicleIds),
    ),
  );

  // Fleet money over the group's distance, mirroring how the general report
  // divides one fleet-wide cost total by a single unit group's distance.
  const routeIncomePerDistance = perUnit((_unit, vehicleIds) =>
    ratio(routeIncomeTotal, groupDistance(samples, vehicleIds)),
  );

  const routeCostPerDistance = perUnit((_unit, vehicleIds) =>
    ratio(costTotal, groupDistance(samples, vehicleIds)),
  );

  const widgets: Widget[] = [
    { key: 'routeDistanceTotal', kind: 'distance', ...routeDistanceTotal },
    {
      key: 'routeCount',
      kind: 'count',
      value: samples.length === 0 ? null : samples.length,
    },
    { key: 'avgDistancePerRoute', kind: 'distance', ...avgDistancePerRoute },
    { key: 'routeIncomeTotal', kind: 'money', value: routeIncomeTotal },
    { key: 'routeDriverPayTotal', kind: 'money', value: routeDriverPayTotal },
    { key: 'routeNetTotal', kind: 'money', value: routeNetTotal },
    {
      key: 'routeIncomePerDistance',
      kind: 'pricePerDistance',
      ...routeIncomePerDistance,
    },
    {
      key: 'routeCostPerDistance',
      kind: 'pricePerDistance',
      ...routeCostPerDistance,
    },
  ];

  // ---------------------------------------------------------------- charts ----

  const buckets = monthBuckets(
    dataset.bounds,
    samples.map((sample) => sample.date),
  );

  const monthlyDistance = new Map<string, number>();
  const monthlyIncome = new Map<string, number>();
  const monthlyPay = new Map<string, number>();
  const add = (map: Map<string, number>, key: string, amount: number) => {
    map.set(key, (map.get(key) ?? 0) + amount);
  };
  for (const sample of samples) {
    const key = keyOf(sample.date);
    // A route whose distance is unknowable is left out of the bars rather than
    // plotted as 0 km, which would read as "this trip did not move".
    if (sample.distance != null) {
      add(monthlyDistance, key, sample.distance);
    }
    add(monthlyIncome, key, sample.income);
    add(monthlyPay, key, sample.driverPay);
  }

  const monthlyRouteDistance: ChartSpec = {
    key: 'monthlyRouteDistance',
    kind: 'bar',
    series: [
      {
        nameKey: 'reports.series.routeDistance',
        points: buckets.map((key) => ({
          label: monthLabel(key),
          value: monthlyDistance.get(key) ?? 0,
        })),
      },
    ],
  };

  const monthlyRouteIncomeVsPay: ChartSpec = {
    key: 'monthlyRouteIncomeVsPay',
    kind: 'bar',
    series: [
      {
        nameKey: 'reports.series.routeIncome',
        points: buckets.map((key) => ({
          label: monthLabel(key),
          value: monthlyIncome.get(key) ?? 0,
        })),
      },
      {
        nameKey: 'reports.series.driverPay',
        points: buckets.map((key) => ({
          label: monthLabel(key),
          value: monthlyPay.get(key) ?? 0,
        })),
      },
    ],
  };

  // Top 6 only: a ranked bar chart of a whole roster is unreadable, and the
  // donut below carries the full picture of the route mix.
  const driverContribution: ChartSpec = {
    key: 'driverContribution',
    kind: 'bar',
    series: [
      {
        nameKey: 'reports.series.routeIncome',
        points: ranked(driverTotals(samples), 6),
      },
    ],
  };

  // Zero-value slices are dropped: a donut needs a whole, and a legend entry
  // reading "Freight - 0" tells the user nothing they cannot already see.
  const routeTypeDistribution: ChartSpec = {
    key: 'routeTypeDistribution',
    kind: 'donut',
    slices: descending(routeTypeTotals(samples)).filter(
      (slice) => slice.value > 0,
    ),
  };

  return {
    widgets,
    charts: [
      monthlyRouteDistance,
      monthlyRouteIncomeVsPay,
      driverContribution,
      routeTypeDistribution,
    ],
  };
}
