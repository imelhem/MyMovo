/**
 * Service report — what the workshops charged.
 *
 * This tab covers the third cost bucket: money that went out to mechanics and
 * parts rather than to fuel or to purchases.
 *
 * ONLY `totalCost` IS SPEND
 * -------------------------
 * A record stores `cost`, `partsCost` and `laborCost` alongside the
 * `totalCost` the user actually paid. Those are three views of the same money,
 * not three charges, so adding them together would bill every service for three
 * times its cost. `serviceCostTotal` is `totalCost` alone.
 *
 * A PER-DAY AVERAGE NEEDS A RANGE TO DIVIDE BY
 * ---------------------------------------------
 * `rangeDayCount()` returns null for an unbounded "all time" selection, and a
 * total over an unknown span has no defensible per-day denominator: dividing by
 * the days since 1970, or by the days spanned by the records that happen to be
 * loaded, would both invent a number. `serviceCostPerDay` is null there, and the
 * UI renders an em dash instead of a meaningless "2.7/day".
 *
 * A MULTI-TYPE RECORD IS SPLIT, NEVER DOUBLED
 * --------------------------------------------
 * A `MaintenanceRecord` stores BOTH a `serviceType` string and a `serviceTypes`
 * array of every type the visit covered ("oil + filters + brakes"). Charging the
 * full `totalCost` to each type would make the donut sum to several times the
 * total and rank "brakes" above the workshop bill; `items` carries per-type
 * amounts but the user may not have entered them. So an even split is used: it is
 * an acknowledged approximation, and it is the only one that keeps the donut
 * summing back to `serviceCostTotal`. A record with no usable type still cost
 * money, so it lands on `UNSPECIFIED_SERVICE_TYPE` — an exported constant rather
 * than an inline literal, because i18n has to be able to localise the label.
 */
import {
  divide,
  monthBuckets,
  monthKey,
  rangeDayCount,
  ranked,
  sum,
} from './series';
import type { ChartSpec, ReportDataset, ReportResult, Widget } from './types';

/** The row shape `ReportDataset` already carries, so no db import is needed. */
type MaintenanceRow = ReportDataset['services'][number];

/**
 * Donut label for a record with no usable service type.
 *
 * Exported so the i18n layer can localise it like any other slice label, and
 * named so the fallback is visible in the report's output rather than a stray
 * empty legend entry.
 */
export const UNSPECIFIED_SERVICE_TYPE = 'reports.slices.unspecifiedService';

// ------------------------------------------------------------------ totals ----

/**
 * Sum, or null when there is nothing to sum.
 *
 * Distinguishes "no service spend" (null) from "a record logged as 0", which a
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
 * The service types one record's cost is shared between.
 *
 * The `serviceTypes` array wins when it holds a usable name, so a record whose
 * single `serviceType` string was left behind by an edit still reports every
 * type the visit covered. A blank array falls back to the `serviceType` string.
 * An empty result means the record has no type at all.
 */
function serviceTypesOf(record: MaintenanceRow): string[] {
  const listed = (record.serviceTypes ?? [])
    .map((name) => (name ?? '').trim())
    .filter((name) => name !== '');
  if (listed.length > 0) {
    return listed;
  }
  const single = (record.serviceType ?? '').trim();
  return single === '' ? [] : [single];
}

/**
 * Label -> service cost, splitting a multi-type record evenly between its types.
 *
 * `share` is `totalCost / types.length`, so the sums below always add back up to
 * `serviceCostTotal` -- the donut and the headline widget can never disagree.
 * Records with no usable type are charged in full to `UNSPECIFIED_SERVICE_TYPE`
 * rather than dropped, because the money was spent either way.
 */
function totalsByServiceType(records: MaintenanceRow[]): Map<string, number> {
  const totals = new Map<string, number>();
  for (const record of records) {
    const types = serviceTypesOf(record);
    const keys = types.length > 0 ? types : [UNSPECIFIED_SERVICE_TYPE];
    const share = record.totalCost / keys.length;
    for (const key of keys) {
      totals.set(key, (totals.get(key) ?? 0) + share);
    }
  }
  return totals;
}

/**
 * Every service-type total, largest first, with no cap.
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

export function buildServiceReport(dataset: ReportDataset): ReportResult {
  // `totalCost` ONLY: `cost`, `partsCost` and `laborCost` are views of the same
  // invoice, so adding them would bill every service for three times its cost.
  const serviceCostTotal = totalOrNull(
    dataset.services.map((record) => record.totalCost),
  );

  // Null for an unbounded range: there is no defensible day count to divide by.
  const serviceCostPerDay = ratio(
    serviceCostTotal,
    rangeDayCount(dataset.bounds),
  );

  const widgets: Widget[] = [
    { key: 'serviceCostTotal', kind: 'money', value: serviceCostTotal },
    { key: 'serviceCostPerDay', kind: 'money', value: serviceCostPerDay },
  ];

  // ---------------------------------------------------------------- charts ----

  const buckets = monthBuckets(
    dataset.bounds,
    dataset.services.map((record) => record.date),
  );
  const monthlyCost = new Map<string, number>();
  for (const record of dataset.services) {
    const key = monthKey(record.date);
    monthlyCost.set(key, (monthlyCost.get(key) ?? 0) + record.totalCost);
  }

  const monthlyServiceCost: ChartSpec = {
    key: 'monthlyServiceCost',
    kind: 'bar',
    series: [
      {
        nameKey: 'reports.series.serviceCost',
        points: buckets.map((key) => ({
          label: monthLabel(key),
          value: monthlyCost.get(key) ?? 0,
        })),
      },
    ],
  };

  // Zero-value slices are dropped: a donut needs a whole, and a legend entry
  // reading "Tyres - 0" tells the user nothing they cannot already see.
  const costByServiceType: ChartSpec = {
    key: 'costByServiceType',
    kind: 'donut',
    slices: descending(totalsByServiceType(dataset.services)).filter(
      (slice) => slice.value > 0,
    ),
  };

  return { widgets, charts: [monthlyServiceCost, costByServiceType] };
}
