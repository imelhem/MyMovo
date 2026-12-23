/**
 * Expense report — everything the fleet is bought with.
 *
 * This tab covers the middle of the three cost buckets: what the user buys that
 * is neither fuel nor workshop time. Tyres, insurance, tolls, a wash.
 *
 * FUEL AND SERVICE ARE NOT IN HERE
 * --------------------------------
 * `expenseTotal` is ONLY `expenses.amount`. Fuel lives in `fuel_logs` and
 * workshop time in `maintenance_records`; those are three separate tables with
 * three separate write paths, so the buckets are disjoint and
 * `expenseTotal + fuelTotal + serviceTotal` is total operating spend with no
 * double counting. Folding fuel into this total would count it a second time
 * against `fuel_logs.cost` and make two tabs of the same report disagree about
 * what the fleet cost to run.
 *
 * A PER-DAY AVERAGE NEEDS A RANGE TO DIVIDE BY
 * ---------------------------------------------
 * `rangeDayCount()` returns null for an unbounded "all time" selection, and a
 * total over an unknown span has no defensible per-day denominator: dividing by
 * the days since 1970, or by the days spanned by the rows that happen to be
 * loaded, would both invent a number. `expensePerDay` is null there, and the UI
 * renders an em dash instead of a meaningless "0.4/day".
 *
 * DISTANCE IS NEVER SUMMED ACROSS UNITS
 * -------------------------------------
 * Distance comes from consecutive odometer readings per vehicle, never from a
 * vehicle's absolute odometer (an odometer is a running total, so summing two
 * of them says nothing about distance travelled). Under an All-vehicles scope
 * that distance is produced per unit group via `unitGroups()` + `breakdown()`:
 * kilometres must never be added to miles, and hour-meter equipment (tractors,
 * generators) is not a distance at all. With more than one unit group there is
 * no honest single headline figure, so `expensePerKm.value` is null and the
 * `byUnit` rows carry the answer.
 *
 * A CATEGORY IS CHARGED ONCE, TO ITS PRIMARY
 * -------------------------------------------
 * An `Expense` stores BOTH a `category` string and a `categories` array of every
 * category the receipt covered. Splitting one expense's amount across all of
 * them would need the per-item amounts, which the user may not have entered, and
 * inventing them would make the donut disagree with `expenseTotal`. So the amount
 * is charged in full to the primary `category`, falling back to the first entry
 * of `categories` for a row whose primary was left blank. A row with neither is
 * SKIPPED rather than lumped into a synthetic bucket: an unattributable expense
 * is a data-entry gap, and hiding it behind a made-up label is worse than the
 * donut not quite matching the total.
 */
import {
  breakdown,
  byDateAsc,
  consecutiveDistances,
  divide,
  groupTotals,
  monthBuckets,
  monthKey,
  ranked,
  rangeDayCount,
  sum,
  unitGroups,
} from './series';
import type { ChartSpec, ReportDataset, ReportResult, Widget } from './types';

/** The row shape `ReportDataset` already carries, so no db import is needed. */
type ExpenseRow = ReportDataset['expenses'][number];

// ------------------------------------------------------------------ totals ----

/**
 * Sum, or null when there is nothing to sum.
 *
 * Distinguishes "no expenses logged" (null) from "an expense logged as 0",
 * which a raw `sum([])` would collapse into the same misleading answer.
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

// -------------------------------------------------------------- attribution ----

/**
 * The single category an expense's amount is charged to.
 *
 * Primary `category` wins; a blank primary falls back to the first usable entry
 * of `categories`. Returns null when the row has neither, which tells the caller
 * to skip it — see the header note on why no synthetic bucket is invented.
 */
function categoryOf(expense: ExpenseRow): string | null {
  const primary = (expense.category ?? '').trim();
  if (primary !== '') {
    return primary;
  }
  const first = (expense.categories ?? []).find((name) => name.trim() !== '');
  return first ? first.trim() : null;
}

/** Label -> expense total, skipping rows with nothing to attribute them to. */
function categoryTotals(expenses: ExpenseRow[]): Map<string, number> {
  return groupTotals(expenses, categoryOf, (expense) => expense.amount);
}

/**
 * Every category total, largest first, with no cap.
 *
 * `ranked()` owns the ordering rule (descending, ties by label) so the donut
 * never reshuffles between renders; passing the map's own size as the limit is
 * how a bar chart's "top N" ranking becomes a complete listing.
 */
function descending(
  totals: Map<string, number>,
): { label: string; value: number }[] {
  return ranked(totals, totals.size);
}

// --------------------------------------------------------------- odometer ----

/**
 * Every odometer sample in scope, across all four record types that carry one.
 *
 * The same sample set, and the same tie-break order, as the general report: two
 * tabs of one report describing the same selection must not disagree about how
 * far the fleet went. `rank` orders records that share a date, since ids from
 * different tables are unrelated.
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
 * `consecutiveDistances` already ignores any gap that did not move forward, so
 * an odometer correction, a typo or an out-of-order record contributes no
 * distance instead of a negative one.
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

// ------------------------------------------------------------------ report ----

export function buildExpenseReport(dataset: ReportDataset): ReportResult {
  // `expenses.amount` ONLY: fuel (`fuel_logs.cost`) and workshop time
  // (`maintenance_records.totalCost`) are their own disjoint buckets, so this
  // total can be added to theirs without counting a euro or a dollar twice.
  const expenseTotal = totalOrNull(
    dataset.expenses.map((expense) => expense.amount),
  );

  // Null for an unbounded range: there is no defensible day count to divide by.
  const expensePerDay = ratio(expenseTotal, rangeDayCount(dataset.bounds));

  const groups = unitGroups(dataset);
  const distances = distancesByVehicle(dataset);
  const isSingleVehicle = dataset.scope.kind === 'vehicle';

  const expensePerKm = breakdown(
    groups,
    (_unit, vehicleIds) =>
      ratio(expenseTotal, groupDistance(distances, vehicleIds)),
    { singleUnit: isSingleVehicle },
  );

  const widgets: Widget[] = [
    { key: 'expenseTotal', kind: 'money', value: expenseTotal },
    { key: 'expensePerDay', kind: 'money', value: expensePerDay },
    { key: 'expensePerKm', kind: 'pricePerDistance', ...expensePerKm },
  ];

  // ---------------------------------------------------------------- charts ----

  const buckets = monthBuckets(
    dataset.bounds,
    dataset.expenses.map((expense) => expense.date),
  );
  const monthlyExpense = new Map<string, number>();
  for (const expense of dataset.expenses) {
    const key = monthKey(expense.date);
    monthlyExpense.set(key, (monthlyExpense.get(key) ?? 0) + expense.amount);
  }

  const monthlyExpenseTrend: ChartSpec = {
    key: 'monthlyExpenseTrend',
    kind: 'bar',
    series: [
      {
        nameKey: 'reports.series.expense',
        points: buckets.map((key) => ({
          label: monthLabel(key),
          value: monthlyExpense.get(key) ?? 0,
        })),
      },
    ],
  };

  const totals = categoryTotals(dataset.expenses);

  // Zero-value slices are dropped: a donut needs a whole, and a legend entry
  // reading "Tolls - 0" tells the user nothing they cannot already see.
  const expenseByCategory: ChartSpec = {
    key: 'expenseByCategory',
    kind: 'donut',
    slices: descending(totals).filter((slice) => slice.value > 0),
  };

  // Top 6 only: a ranked bar chart of thirty categories is unreadable, and the
  // donut above already carries the full list.
  const topExpenseCategories: ChartSpec = {
    key: 'topExpenseCategories',
    kind: 'bar',
    series: [
      {
        nameKey: 'reports.series.expense',
        points: ranked(totals, 6),
      },
    ],
  };

  return {
    widgets,
    charts: [monthlyExpenseTrend, expenseByCategory, topExpenseCategories],
  };
}
