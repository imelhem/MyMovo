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
 *
 * `incomePerTrip` IS A LEGACY QUIRK, REPRODUCED ON PURPOSE
 * --------------------------------------------------------
 * The legacy screen computed "income per trip" as ALL income divided by the
 * number of earnings that are attached to a route. The NUMERATOR is never
 * narrowed to trip income, so a fleet that logs charter hire alongside trip
 * earnings reports the charter money spread across its trips too. That is
 * arguably wrong, but it is the figure the user has been reading, so it is
 * reproduced exactly rather than silently "fixed" into a different metric; a
 * renamed `incomePerTrip` would not be comparable with any past report. The
 * narrow version would be a separate `incomePerRouteIncome` widget if anyone
 * ever wants it.
 *
 * `netAfterCosts` IS SIGNED AND NEVER CLAMPED
 * ------------------------------------------
 * Income minus fuel, purchases, workshop time and driver pay. A period that
 * costs more than it earns is a real and important answer (that is precisely
 * when an owner needs to see it), so the figure is allowed to go negative and
 * the UI colours it. Clamping at 0 would report a profitable fleet for a losing
 * one. Null is reserved for "no income row at all", where there is nothing to
 * net against.
 *
 * DRIVERS ARE RESOLVED TO NAMES WHERE THE TABLE ALLOWS IT
 * ------------------------------------------------------
 * `ReportDataset` carries `drivers` for exactly this tab, so `driverIncome` is
 * labelled with the driver's name. A `driverId` with no matching driver row (a
 * deleted driver, a foreign key from imported data) falls back to a literal em
 * dash: dropping the row would make the bars stop summing to the income total,
 * which is a worse lie than a visible "someone unnamed earned this".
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

/** The row shape `ReportDataset` already carries, so no db import is needed. */
type RouteRow = ReportDataset['routes'][number];

/**
 * Bar label for an income whose `driverId` matches no driver row.
 *
 * A bare em dash rather than an i18n key: this is the same placeholder the legacy
 * screen rendered for an unresolvable driver, and unlike a category label it is
 * not a thing in the data that needs translating — it is the absence of a name.
 */
const UNRESOLVED_DRIVER = '—';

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

// ------------------------------------------------------------------- trips ----

/**
 * How many earnings are attached to a route.
 *
 * This is the legacy per-trip DENOMINATOR and nothing else. An earning with a
 * null `routeId` — a charter hire, a refund, anything booked without a trip —
 * does not count, but it does still contribute to the numerator: see the header
 * note on why that asymmetry is reproduced rather than corrected.
 */
function tripIncomeCount(incomes: IncomeRow[]): number {
  return incomes.filter((income) => income.routeId != null).length;
}

/**
 * Fuel + purchases + workshop time, the three disjoint operating buckets.
 *
 * A plain 0 rather than null for an empty bucket: this is an ADDITION to the
 * income total, and a missing bucket genuinely contributed nothing. Voiding the
 * whole net figure because no fuel was logged would be the wrong answer.
 */
function operatingCostTotal(dataset: ReportDataset): number {
  return (
    sum(dataset.fuelLogs.map((log) => log.cost)) +
    sum(dataset.expenses.map((row) => row.amount)) +
    sum(dataset.services.map((record) => record.totalCost))
  );
}

/** What the drivers were paid across every route in scope. */
function driverPayTotal(routes: RouteRow[]): number {
  return sum(routes.map((route) => route.driverPay));
}

/**
 * The date a route is dated by: `startDate`, else `endDate`, else `createdAt`.
 *
 * Same precedence the route report and `dataset.ts` use, so the monthly bars here
 * can never put a trip in a different month than the Routes tab does.
 */
function effectiveDate(route: RouteRow): string {
  return route.startDate ?? route.endDate ?? route.createdAt;
}

// ----------------------------------------------------------------- drivers ----

/**
 * Driver name -> income total.
 *
 * Grouping happens on the id (so two drivers who share a name are still two
 * drivers and the bars still add up), and the map key is the resolved name
 * because that is the axis label. An id with no driver row falls back to
 * `UNRESOLVED_DRIVER`: the money was earned, so the bar stays.
 *
 * An earning with NO driver at all is skipped, matching the legacy per-driver
 * report, which was built from driver-attributed income only. That is why these
 * bars can sum to less than `incomeTotal`, and it is the same choice the route
 * report's `UNATTRIBUTED_DRIVER` documents for its own donut.
 */
function driverTotals(
  incomes: IncomeRow[],
  drivers: ReportDataset['drivers'],
): Map<string, number> {
  const byId = new Map(drivers.map((driver) => [driver.id, driver.name]));
  return groupTotals(
    incomes,
    (income) => {
      if (income.driverId == null) {
        return null;
      }
      const name = (byId.get(income.driverId) ?? '').trim();
      return name === '' ? UNRESOLVED_DRIVER : name;
    },
    (income) => income.amount,
  );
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

  // ALL income over the count of trip-attached earnings. Null with no trips:
  // there is no denominator to divide by, and reporting 0 would claim each trip
  // earned nothing rather than that there were none.
  const incomePerTrip = ratio(incomeTotal, tripIncomeCount(dataset.incomes));

  // Signed on purpose and never clamped -- see the header note. Null only with no
  // income at all, where there is nothing to net costs against.
  const netAfterCosts =
    incomeTotal == null
      ? null
      : incomeTotal -
        operatingCostTotal(dataset) -
        driverPayTotal(dataset.routes);

  const widgets: Widget[] = [
    { key: 'incomeTotal', kind: 'money', value: incomeTotal },
    { key: 'incomePerDay', kind: 'money', value: incomePerDay },
    { key: 'incomePerTrip', kind: 'money', value: incomePerTrip },
    { key: 'netAfterCosts', kind: 'money', value: netAfterCosts },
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

  // A driver chart is a ranking, so it is capped rather than listing every pair
  // of shoes in the roster; the source donut above carries the complete picture.
  // Only the axis is a name here -- `nameKey` stays the generic income series key
  // because the bars are earnings, whatever they are called.
  const byDriver = driverTotals(dataset.incomes, dataset.drivers);
  const driverIncome: ChartSpec = {
    key: 'driverIncome',
    kind: 'bar',
    series: [
      {
        nameKey: 'reports.series.income',
        points: ranked(byDriver, 6),
      },
    ],
  };

  // Trip economics: what the routes earned against what the drivers were paid,
  // month by month. This is the ROUTE ledger (`route.income` / `route.driverPay`),
  // not the income rows, because it is the question the legacy section answered
  // with its trip list.
  const tripBuckets = monthBuckets(
    dataset.bounds,
    dataset.routes.map((route) => effectiveDate(route)),
  );
  const monthlyRouteIncome = new Map<string, number>();
  const monthlyDriverPay = new Map<string, number>();
  for (const route of dataset.routes) {
    const key = monthKey(effectiveDate(route));
    monthlyRouteIncome.set(
      key,
      (monthlyRouteIncome.get(key) ?? 0) + route.income,
    );
    monthlyDriverPay.set(
      key,
      (monthlyDriverPay.get(key) ?? 0) + route.driverPay,
    );
  }

  const tripEconomics: ChartSpec = {
    key: 'tripEconomics',
    kind: 'bar',
    series: [
      {
        nameKey: 'reports.series.routeIncome',
        points: tripBuckets.map((key) => ({
          label: monthLabel(key),
          value: monthlyRouteIncome.get(key) ?? 0,
        })),
      },
      {
        nameKey: 'reports.series.driverPay',
        points: tripBuckets.map((key) => ({
          label: monthLabel(key),
          value: monthlyDriverPay.get(key) ?? 0,
        })),
      },
    ],
  };

  return {
    widgets,
    charts: [monthlyIncomeTrend, incomeByCategory, driverIncome, tripEconomics],
  };
}
