/**
 * Income report — money in.
 *
 * This tab is the other side of the ledger: what the fleet earned, how fast it
 * earns, and which sources pay for it.
 *
 * ONE ROW IS ONE EARNING
 * -----------------------
 * `incomes` holds one row per earning, so `incomeTotal` is a plain sum of
 * `row.amount` with no dedupe, no averaging and no per-unit splitting: money is
 * money and does not need kilometres to be comparable.
 *
 * A PER-DAY AVERAGE NEEDS A RANGE TO DIVIDE BY
 * ---------------------------------------------
 * `rangeDayCount()` returns null for an unbounded "all time" selection, and a
 * total over an unknown span has no defensible per-day denominator: dividing by
 * the days since 1970, or by the days spanned by the rows that happen to be
 * loaded, would both invent a number. `incomePerDay` is null there, and the UI
 * renders an em dash instead of a meaningless "1.2/day".
 *
 * THE CATEGORY FIELD IS `source`
 * ------------------------------
 * `Income` has no `category`: the equivalent column is `source` (the schema even
 * defaults it to "Other" on read). Attributing by anything else would put every
 * earning in one blank bucket. A blank `source` is skipped rather than lumped
 * into a synthetic label — the schema guarantees the column is populated, so a
 * blank means an unattributable row, and hiding that behind a made-up label is
 * worse than the donut not quite matching the total.
 */
import {
  divide,
  groupTotals,
  monthBuckets,
  monthKey,
  ranked,
  rangeDayCount,
  sum,
} from './series';
import type { ChartSpec, ReportDataset, ReportResult, Widget } from './types';

/** The row shape `ReportDataset` already carries, so no db import is needed. */
type IncomeRow = ReportDataset['incomes'][number];

// ------------------------------------------------------------------ totals ----

/**
 * Sum, or null when there is nothing to sum.
 *
 * Distinguishes "no income logged" (null) from "an earning logged as 0", which a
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

// -------------------------------------------------------------- attribution ----

/**
 * The source an earning is charged to.
 *
 * `source` is the income's category column. Returns null for a blank value, which
 * tells the caller to skip the row — see the header note on why no synthetic
 * bucket is invented.
 */
function sourceOf(income: IncomeRow): string | null {
  const source = (income.source ?? '').trim();
  return source === '' ? null : source;
}

/** Label -> income total, skipping rows with nothing to attribute them to. */
function sourceTotals(incomes: IncomeRow[]): Map<string, number> {
  return groupTotals(incomes, sourceOf, (income) => income.amount);
}

/**
 * Every source total, largest first, with no cap.
 *
 * `ranked()` owns the ordering rule (descending, ties by label) so the donut
 * never reshuffles between renders; passing the map's own size as the limit is
 * how a "top N" ranking becomes a complete listing.
 */
function descending(
  totals: Map<string, number>,
): { label: string; value: number }[] {
  return ranked(totals, totals.size);
}

// ------------------------------------------------------------------ report ----

export function buildIncomeReport(dataset: ReportDataset): ReportResult {
  const incomeTotal = totalOrNull(dataset.incomes.map((row) => row.amount));

  // Null for an unbounded range: there is no defensible day count to divide by.
  const incomePerDay = ratio(incomeTotal, rangeDayCount(dataset.bounds));

  const widgets: Widget[] = [
    { key: 'incomeTotal', kind: 'money', value: incomeTotal },
    { key: 'incomePerDay', kind: 'money', value: incomePerDay },
  ];

  // ---------------------------------------------------------------- charts ----

  const buckets = monthBuckets(
    dataset.bounds,
    dataset.incomes.map((row) => row.date),
  );
  const monthlyIncome = new Map<string, number>();
  for (const income of dataset.incomes) {
    const key = monthKey(income.date);
    monthlyIncome.set(key, (monthlyIncome.get(key) ?? 0) + income.amount);
  }

  const monthlyIncomeTrend: ChartSpec = {
    key: 'monthlyIncomeTrend',
    kind: 'bar',
    series: [
      {
        nameKey: 'reports.series.income',
        points: buckets.map((key) => ({
          label: monthLabel(key),
          value: monthlyIncome.get(key) ?? 0,
        })),
      },
    ],
  };

  const totals = sourceTotals(dataset.incomes);

  // Zero-value slices are dropped: a donut needs a whole, and a legend entry
  // reading "Charter - 0" tells the user nothing they cannot already see.
  const incomeByCategory: ChartSpec = {
    key: 'incomeByCategory',
    kind: 'donut',
    slices: descending(totals).filter((slice) => slice.value > 0),
  };

  return { widgets, charts: [monthlyIncomeTrend, incomeByCategory] };
}
