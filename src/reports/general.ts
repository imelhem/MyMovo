/**
 * General report — the money picture.
 *
 * This tab answers three questions: how much came in, how much it cost to keep
 * the fleet running, and how far that spend carried the vehicles.
 *
 * THE THREE COST BUCKETS ARE DISJOINT
 * -----------------------------------
 * Fuel lives in `fuel_logs`, everything else the user buys lives in `expenses`
 * and workshop time lives in `maintenance_records`. They are separate tables
 * with separate write paths, so `expenseTotal + fuelTotal + serviceTotal` is
 * total operating spend with no double counting. `expenseTotal` is deliberately
 * ONLY `expenses.amount`: mixing fuel into it would double count against
 * `fuel_logs.cost` and quietly inflate `costTotal`.
 *
 * AVERAGES MUST HAVE SOMETHING TO AVERAGE
 * ---------------------------------------
 * `mean()` and `divide()` return null rather than 0 / Infinity, and every total
 * here is null when the dataset holds no rows of that kind. A report that
 * claims "you spent 0 and drove 0 km" when nothing was logged teaches the user
 * nothing; an em dash ("—") tells the truth.
 *
 * DISTANCE IS NEVER SUMMED ACROSS UNITS
 * -------------------------------------
 * Distance comes from consecutive odometer readings per vehicle, never from a
 * vehicle's absolute odometer (an odometer is a running total, so summing two
 * of them tells you nothing about distance travelled). Under an All-vehicles
 * scope that distance is produced per unit group via `unitGroups()` +
 * `breakdown()`: kilometres must never be added to miles, and hour-meter
 * equipment (tractors, generators) is not a distance at all.
 */
import {
  breakdown,
  byDateAsc,
  consecutiveDistances,
  daysBetween,
  divide,
  monthBuckets,
  monthKey,
  scopedVehicleIds,
  sum,
  unitGroups,
} from './series';
import type {
  ChartSpec,
  LinePoint,
  ReportDataset,
  ReportResult,
  Widget,
} from './types';

// ------------------------------------------------------------------ totals ----

/**
 * Sum, or null when there is nothing to sum.
 *
 * Distinguishes "no fuel spend" (null) from "fuel spend of zero" (0), which a
 * raw `sum([])` would collapse into the same misleading answer.
 */
function totalOrNull(values: number[]): number | null {
  return values.length === 0 ? null : sum(values);
}

/** `a / b` where either side being unknown makes the whole answer unknown. */
function ratio(numerator: number | null, denominator: number | null) {
  if (numerator == null || denominator == null) {
    return null;
  }
  return divide(numerator, denominator);
}

/** The month bucket a record belongs to. */
function keyOf(date: string): string {
  return monthKey(date);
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

// --------------------------------------------------------------- odometer ----

/**
 * Every odometer sample in scope, across all four record types that carry one.
 *
 * Readings are the dedicated table, but fuel logs, expenses and services also
 * record the odometer they were taken at. Ignoring them would understate
 * distance for a user who only logs fuel. `rank` gives a deterministic order to
 * records that share a date, since ids from different tables are unrelated.
 */
type OdometerSample = {
  vehicleId: number;
  date: string;
  rank: number;
  id: number;
  value: number;
};

function odometerSamples(dataset: ReportDataset): OdometerSample[] {
  const samples: OdometerSample[] = [];
  const push = (
    vehicleId: number,
    date: string,
    rank: number,
    id: number,
    value: number | null,
  ) => {
    if (value != null && Number.isFinite(value)) {
      samples.push({ vehicleId, date, rank, id, value });
    }
  };

  dataset.readings.forEach((row) =>
    push(row.vehicleId, row.date, 0, row.id, row.odometer),
  );
  dataset.fuelLogs.forEach((log) =>
    push(log.vehicleId, log.date, 1, log.id, log.odometer),
  );
  dataset.expenses.forEach((row) =>
    push(row.vehicleId, row.date, 2, row.id, row.odometer),
  );
  dataset.services.forEach((row) =>
    push(row.vehicleId, row.date, 3, row.id, row.odometer),
  );

  return samples.sort((a, b) =>
    a.date === b.date
      ? a.rank - b.rank || a.id - b.id
      : a.date.localeCompare(b.date),
  );
}

/**
 * Distance covered by one vehicle's odometer samples.
 *
 * The raw sample list is handed to `consecutiveDistances`, which already ignores
 * any gap that did not move forward -- so an odometer correction, a typo or an
 * out-of-order record contributes no distance instead of a negative one.
 */
function vehicleDistances(samples: OdometerSample[]): number[] {
  return consecutiveDistances(byDateAsc(samples));
}

/** Distance travelled per vehicle, from consecutive odometer readings. */
function distancesByVehicle(dataset: ReportDataset): Map<number, number[]> {
  const perVehicle = new Map<number, OdometerSample[]>();
  for (const sample of odometerSamples(dataset)) {
    const list = perVehicle.get(sample.vehicleId);
    if (list) {
      list.push(sample);
    } else {
      perVehicle.set(sample.vehicleId, [sample]);
    }
  }

  const distances = new Map<number, number[]>();
  for (const [vehicleId, samples] of perVehicle) {
    distances.set(vehicleId, vehicleDistances(samples));
  }
  return distances;
}

/** Total distance for one unit group, or null when nothing moved. */
function groupDistance(
  distances: Map<number, number[]>,
  vehicleIds: number[],
): number | null {
  const all = vehicleIds.flatMap((id) => distances.get(id) ?? []);
  return totalOrNull(all);
}

/**
 * Odometer over time.
 *
 * Only rendered when the scope resolves to a single vehicle. Plotting two cars
 * on one axis would have to sum or average two independent odometers, and both
 * are lies; the honest answer for a fleet is no line at all.
 */
function odometerTrendPoints(dataset: ReportDataset): LinePoint[] {
  const ids = scopedVehicleIds(dataset);
  if (ids.length !== 1) {
    return [];
  }
  const samples = odometerSamples(dataset)
    .filter((sample) => sample.vehicleId === ids[0])
    .sort((a, b) => a.date.localeCompare(b.date));
  if (samples.length === 0) {
    return [];
  }
  const firstDate = samples[0].date;
  return samples.map((sample, index) => ({
    x: daysBetween(firstDate, sample.date) ?? index,
    y: sample.value,
  }));
}

// ------------------------------------------------------------------ report ----

export function buildGeneralReport(dataset: ReportDataset): ReportResult {
  const fuelTotal = totalOrNull(dataset.fuelLogs.map((log) => log.cost));
  const expenseTotal = totalOrNull(
    dataset.expenses.map((expense) => expense.amount),
  );
  const serviceTotal = totalOrNull(
    dataset.services.map((record) => record.totalCost),
  );
  const incomeTotal = totalOrNull(dataset.incomes.map((row) => row.amount));

  // Total operating spend. Null only when not one of the three buckets has a
  // single row in range; a bucket that is genuinely empty contributes 0.
  const costTotal = totalOrNull([
    ...(fuelTotal != null ? [fuelTotal] : []),
    ...(expenseTotal != null ? [expenseTotal] : []),
    ...(serviceTotal != null ? [serviceTotal] : []),
  ]);

  // Balance needs INCOME to exist. With no income logged, "-220" would read as
  // a real loss on a report that simply never recorded any, so the honest answer
  // is "unknown". Absent costs are the other way round: no fuel, expense or
  // service row in range means nothing was spent, which is a real zero.
  const balance = incomeTotal == null ? null : incomeTotal - (costTotal ?? 0);

  const groups = unitGroups(dataset);
  const distances = distancesByVehicle(dataset);
  const isSingleVehicle = dataset.scope.kind === 'vehicle';

  const distanceBreakdown = breakdown(
    groups,
    (_unit, vehicleIds) => groupDistance(distances, vehicleIds),
    { singleUnit: isSingleVehicle },
  );

  const avgCostPerDistance = breakdown(
    groups,
    (_unit, vehicleIds) =>
      ratio(costTotal, groupDistance(distances, vehicleIds)),
    { singleUnit: isSingleVehicle },
  );

  const widgets: Widget[] = [
    { key: 'balance', kind: 'money', value: balance },
    { key: 'incomeTotal', kind: 'money', value: incomeTotal },
    { key: 'expenseTotal', kind: 'money', value: expenseTotal },
    { key: 'costTotal', kind: 'money', value: costTotal },
    { key: 'distanceTotal', kind: 'distance', ...distanceBreakdown },
    {
      key: 'avgCostPerDistance',
      kind: 'pricePerDistance',
      ...avgCostPerDistance,
    },
  ];

  // ---------------------------------------------------------------- charts ----

  const buckets = monthBuckets(dataset.bounds, [
    ...dataset.fuelLogs.map((log) => log.date),
    ...dataset.expenses.map((row) => row.date),
    ...dataset.services.map((row) => row.date),
    ...dataset.incomes.map((row) => row.date),
  ]);

  const monthlyCost = new Map<string, number>();
  const monthlyIncome = new Map<string, number>();
  const add = (map: Map<string, number>, key: string, amount: number) => {
    map.set(key, (map.get(key) ?? 0) + amount);
  };
  for (const log of dataset.fuelLogs) {
    add(monthlyCost, keyOf(log.date), log.cost);
  }
  for (const expense of dataset.expenses) {
    add(monthlyCost, keyOf(expense.date), expense.amount);
  }
  for (const record of dataset.services) {
    add(monthlyCost, keyOf(record.date), record.totalCost);
  }
  for (const income of dataset.incomes) {
    add(monthlyIncome, keyOf(income.date), income.amount);
  }

  const incomeVsExpense: ChartSpec = {
    key: 'incomeVsExpense',
    kind: 'bar',
    series: [
      {
        nameKey: 'reports.series.income',
        points: buckets.map((key) => ({
          label: monthLabel(key),
          value: monthlyIncome.get(key) ?? 0,
        })),
      },
      {
        nameKey: 'reports.series.cost',
        points: buckets.map((key) => ({
          label: monthLabel(key),
          value: monthlyCost.get(key) ?? 0,
        })),
      },
    ],
  };

  // Zero-value slices are dropped: a donut needs a whole, and a legend entry
  // reading "Fuel — 0" tells the user nothing they cannot already see.
  const costSlices = [
    { label: 'reports.slices.fuel', value: fuelTotal ?? 0 },
    { label: 'reports.slices.expense', value: expenseTotal ?? 0 },
    { label: 'reports.slices.service', value: serviceTotal ?? 0 },
  ].filter((slice) => slice.value > 0);

  const costDistribution: ChartSpec = {
    key: 'costDistribution',
    kind: 'donut',
    slices: costSlices,
  };

  const monthlyCostTrend: ChartSpec = {
    key: 'monthlyCostTrend',
    kind: 'bar',
    series: [
      {
        nameKey: 'reports.series.cost',
        points: buckets.map((key) => ({
          label: monthLabel(key),
          value: monthlyCost.get(key) ?? 0,
        })),
      },
    ],
  };

  const odometerTrend: ChartSpec = {
    key: 'odometerTrend',
    kind: 'line',
    points: odometerTrendPoints(dataset),
  };

  return {
    widgets,
    charts: [
      incomeVsExpense,
      costDistribution,
      monthlyCostTrend,
      odometerTrend,
    ],
  };
}
