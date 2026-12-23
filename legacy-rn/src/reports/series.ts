/**
 * Reports Center — shared pure helpers.
 *
 * Everything here is a plain function over plain data: no DB, no React, no
 * i18n, no locale. The report modules compose these so that "what counts as
 * the current month", "how do I split kilometres from miles" and "how do I sum
 * a category" are each defined exactly once.
 *
 * The unit-splitting helpers are the important ones. Under an All-vehicles
 * scope a single blended "cost per km" would be arithmetically meaningless when
 * some vehicles log miles and some log hours, so distance and rate metrics are
 * always produced per unit group.
 */
import type {
  DateBounds,
  OdometerUnit,
  ReportDataset,
  UnitBreakdown,
  VehicleScope,
} from './types';

// ------------------------------------------------------------------ scope ----

/** The vehicle ids a scope covers. Empty means every vehicle. */
export function scopedVehicleIds(dataset: ReportDataset): number[] {
  return dataset.scope.kind === 'vehicle'
    ? [dataset.scope.id]
    : dataset.vehicles.map((v) => v.id);
}

/** The measurement unit of a vehicle, or null if it is not in the dataset. */
export function unitOf(
  dataset: ReportDataset,
  vehicleId: number,
): OdometerUnit | null {
  return dataset.vehicles.find((v) => v.id === vehicleId)?.odometerUnit ?? null;
}

/**
 * Groups the scoped vehicles by measurement unit.
 *
 * Only units actually present in scope are returned, so a fleet of km-only cars
 * never shows an empty "miles" row.
 */
export function unitGroups(
  dataset: ReportDataset,
): { unit: OdometerUnit; vehicleIds: number[] }[] {
  const ids = scopedVehicleIds(dataset);
  const byUnit = new Map<OdometerUnit, number[]>();
  for (const id of ids) {
    const unit = unitOf(dataset, id);
    if (!unit) {
      continue;
    }
    const list = byUnit.get(unit);
    if (list) {
      list.push(id);
    } else {
      byUnit.set(unit, [id]);
    }
  }
  // Fixed order so the UI does not reshuffle between renders.
  return (['km', 'mi', 'hours'] as const)
    .filter((unit) => byUnit.has(unit))
    .map((unit) => ({ unit, vehicleIds: byUnit.get(unit)! }));
}

/**
 * Builds a per-unit breakdown from a per-unit calculator.
 *
 * Under a single-vehicle scope the caller usually wants one plain number, so
 * `singleUnit` lets the report collapse the group into `value` and skip the
 * `byUnit` array entirely.
 */
export function breakdown(
  groups: { unit: OdometerUnit; vehicleIds: number[] }[],
  calculate: (unit: OdometerUnit, vehicleIds: number[]) => number | null,
  opts: { singleUnit: boolean },
): { value: number | null; byUnit?: UnitBreakdown[] } {
  const computed = groups.map((group) => ({
    unit: group.unit,
    vehicleCount: group.vehicleIds.length,
    value: calculate(group.unit, group.vehicleIds),
  }));

  if (opts.singleUnit && computed.length === 1) {
    return { value: computed[0].value };
  }
  // With several unit groups there is no single honest headline number, so
  // `value` is null and the UI renders the breakdown rows instead.
  if (computed.length !== 1) {
    return { value: null, byUnit: computed };
  }
  return { value: computed[0].value, byUnit: computed };
}

// ------------------------------------------------------------------ months ----

/** `YYYY-MM` for an ISO date string. */
export function monthKey(iso: string): string {
  return iso.slice(0, 7);
}

/**
 * Every `YYYY-MM` bucket a report should render, in chronological order.
 *
 * A bounded range is padded so gaps show as real zero-height bars rather than
 * silently disappearing -- a missing month is information. An unbounded range
 * derives its span from the data itself.
 */
export function monthBuckets(
  bounds: DateBounds | null,
  observed: string[],
  cap = 24,
): string[] {
  const keys: string[] = [];
  const seen = new Set<string>();

  const push = (iso: string | null) => {
    if (!iso || iso.length < 7) {
      return;
    }
    const key = monthKey(iso);
    if (!seen.has(key)) {
      seen.add(key);
      keys.push(key);
    }
  };

  if (bounds) {
    // Walk from the first to the last month of the range.
    const startYear = Number(bounds.from.slice(0, 4));
    const startMonth = Number(bounds.from.slice(5, 7));
    const endYear = Number(bounds.to.slice(0, 4));
    const endMonth = Number(bounds.to.slice(5, 7));
    let year = startYear;
    let month = startMonth;
    while (year < endYear || (year === endYear && month <= endMonth)) {
      push(`${year}-${String(month).padStart(2, '0')}-01`);
      month += 1;
      if (month > 12) {
        month = 1;
        year += 1;
      }
    }
  } else {
    for (const iso of observed) {
      push(iso);
    }
    keys.sort();
  }

  keys.sort();
  // A very long history must not render thousands of bars.
  return keys.slice(Math.max(0, keys.length - cap));
}

// --------------------------------------------------------------- predicates ----

/** Inclusive ISO date containment. Records store `YYYY-MM-DD`. */
export function inRange(
  iso: string | null | undefined,
  bounds: DateBounds | null,
): boolean {
  if (!bounds) {
    return true;
  }
  if (!iso || iso.length < 10) {
    return false;
  }
  return iso.slice(0, 10) >= bounds.from && iso.slice(0, 10) <= bounds.to;
}

/** Inclusive containment for date-or-null fields, e.g. a route's end date. */
export function inRangeCoalesce(
  values: (string | null | undefined)[],
  bounds: DateBounds | null,
): boolean {
  if (!bounds) {
    return true;
  }
  for (const value of values) {
    if (value && value.length >= 10) {
      const day = value.slice(0, 10);
      if (day >= bounds.from && day <= bounds.to) {
        return true;
      }
    }
  }
  return false;
}

// ------------------------------------------------------------------- totals ----

export function sum(values: number[]): number {
  return values.reduce((total, value) => total + value, 0);
}

/** Sum that ignores null/NaN, for optional columns. */
export function sumDefined(values: (number | null | undefined)[]): number {
  return sum(
    values.filter(
      (value): value is number =>
        typeof value === 'number' && Number.isFinite(value),
    ),
  );
}

/**
 * Groups records into a label -> total map.
 *
 * `label` receives the record so callers can pick a display value and skip rows
 * with nothing meaningful to attribute (e.g. an expense with no category).
 */
export function groupTotals<T>(
  records: T[],
  label: (record: T) => string | null,
  value: (record: T) => number,
): Map<string, number> {
  const totals = new Map<string, number>();
  for (const record of records) {
    const key = label(record);
    if (key == null || key.trim() === '') {
      continue;
    }
    totals.set(key, (totals.get(key) ?? 0) + value(record));
  }
  return totals;
}

/** Descending by total, ties broken by label so output is deterministic. */
export function ranked(
  totals: Map<string, number>,
  limit = 6,
): { label: string; value: number }[] {
  return [...totals.entries()]
    .sort((a, b) => b[1] - a[1] || a[0].localeCompare(b[0]))
    .slice(0, limit)
    .map(([label, value]) => ({ label, value }));
}

/**
 * Mean, or null when there is nothing to average.
 *
 * Returning null rather than 0 matters: "average fuel price" over zero refuels
 * is unknown, not zero, and the UI shows an em dash for it.
 */
export function mean(values: number[]): number | null {
  const usable = values.filter((value) => Number.isFinite(value));
  return usable.length === 0 ? null : sum(usable) / usable.length;
}

/** Safe division that yields null instead of Infinity or NaN. */
export function divide(numerator: number, denominator: number): number | null {
  if (!Number.isFinite(numerator) || !Number.isFinite(denominator)) {
    return null;
  }
  if (denominator === 0) {
    return null;
  }
  const result = numerator / denominator;
  return Number.isFinite(result) ? result : null;
}

/** Whole-day difference, tolerant of missing time components. */
export function daysBetween(from: string, to: string): number | null {
  if (!from || !to || from.length < 10 || to.length < 10) {
    return null;
  }
  const a = Date.parse(`${from.slice(0, 10)}T00:00:00Z`);
  const b = Date.parse(`${to.slice(0, 10)}T00:00:00Z`);
  if (!Number.isFinite(a) || !Number.isFinite(b)) {
    return null;
  }
  return Math.round((b - a) / 86_400_000);
}

/** Inclusive day count of a bounded range, used for per-day averages. */
export function rangeDayCount(bounds: DateBounds | null): number | null {
  if (!bounds) {
    return null;
  }
  const days = daysBetween(bounds.from, bounds.to);
  return days == null ? null : days + 1;
}

/**
 * Distances between consecutive records of the same vehicle.
 *
 * `value` is the odometer reading. Only forward movement counts: an odometer
 * correction, a typo or a refuel recorded before a long trip must not produce
 * a negative -- and therefore absurd -- distance.
 */
export function consecutiveDistances<T extends { value: number }>(
  records: T[],
): number[] {
  const distances: number[] = [];
  for (let i = 1; i < records.length; i += 1) {
    const delta = records[i].value - records[i - 1].value;
    if (delta > 0) {
      distances.push(delta);
    }
  }
  return distances;
}

/** Sorts ascending by an ISO date, breaking ties by id for stability. */
export function byDateAsc<T extends { date: string; id: number }>(
  records: T[],
): T[] {
  return [...records].sort((a, b) =>
    a.date === b.date ? a.id - b.id : a.date.localeCompare(b.date),
  );
}

export function scopeLabel(scope: VehicleScope): string {
  return scope.kind === 'vehicle' ? String(scope.id) : 'all';
}
