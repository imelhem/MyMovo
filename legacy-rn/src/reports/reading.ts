/**
 * Reading report — the meter log.
 *
 * A `Reading` is an odometer (or hour-meter) observation captured at a date of
 * the user's choosing, NOT necessarily tied to a refuel or a service. So this
 * tab treats it as what it is: a periodic snapshot of a running meter, and the
 * questions that invites. How often is the fleet checked, how far does it go
 * between checks, and what does the meter say now.
 *
 * EVERYTHING IS A DIFFERENCE BETWEEN TWO READINGS OF ONE VEHICLE
 * -------------------------------------------------------------
 * A meter reading is an ABSOLUTE running total, so it is never added up:
 * summing two vans' 45,000 km odometers describes no distance anyone drove. The
 * intervals, the distances per interval and the change since the previous
 * reading are therefore all built per vehicle, ordered by date then id
 * (`byDateAsc`), and only from gaps between consecutive readings of the SAME
 * vehicle.
 *
 * A METER THAT WENT BACKWARDS IS NOT A NEGATIVE DISTANCE
 * ------------------------------------------------------
 * `consecutiveDistances` keeps only FORWARD movement, so an odometer
 * correction, a typo or a duplicate entry contributes no distance instead of
 * poisoning every average with a negative. `changeVsPrevious` is the deliberate
 * exception: it is a change of state, not a distance, so a correction shows up
 * as the negative it really was and the user can see the correction happened.
 *
 * INTERVALS ARE POOLED ACROSS VEHICLES
 * -----------------------------------
 * A day is a day and needs no unit splitting, so `avgIntervalDays` averages the
 * pooled intervals of every scoped vehicle: one figure describing the fleet's
 * check cadence, weighted by how many gaps each vehicle contributed. It is NOT a
 * per-vehicle figure and should not be read as one.
 *
 * ABSOLUTE READINGS ARE NEVER SUMMED ACROSS VEHICLES
 * ---------------------------------------------------
 * `latestReading`, `minReading`, `maxReading` and `changeVsPrevious` are
 * positions on a meter, not increments, so two vehicles' readings cannot be added
 * into one number. They are produced per unit group via `unitGroups()` +
 * `breakdown()`: within a group the figure is the most recent reading on the
 * axis (or the smallest / largest value on it), never a total. Kilometres must
 * never be added to miles, and hour-meter equipment is not a distance at all.
 * With more than one unit group there is no honest headline number, so `value`
 * is null and the `byUnit` rows carry the answer.
 *
 * ONE LINE, AND ONLY FOR ONE VEHICLE
 * ----------------------------------
 * `readingTrend` needs a single y-axis, and two vehicles' meters cannot share
 * one without being summed or averaged -- both are lies. So a multi-vehicle scope
 * returns no points at all and the UI falls back to its empty state, rather than
 * inventing a "fleet average odometer". Same rule, same reason as the general
 * report's odometer trend.
 */
import {
  breakdown,
  byDateAsc,
  consecutiveDistances,
  daysBetween,
  mean,
  monthBuckets,
  monthKey,
  scopedVehicleIds,
  unitGroups,
} from './series';
import type {
  ChartSpec,
  LinePoint,
  OdometerUnit,
  ReportDataset,
  ReportResult,
  UnitBreakdown,
  Widget,
} from './types';

/** The row shape `ReportDataset` already carries, so no db import is needed. */
type ReadingRow = ReportDataset['readings'][number];

// ------------------------------------------------------------------ values ----

/** Min / max that return null rather than Infinity / -Infinity on empty input. */
function extreme(
  values: number[],
  pick: (values: number[]) => number,
): number | null {
  const usable = values.filter((value) => Number.isFinite(value));
  return usable.length === 0 ? null : pick(usable);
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

// ----------------------------------------------------------------- readings ----

/**
 * The scope's readings, grouped per vehicle and ordered by date then id.
 *
 * Grouping is not an optimisation: an interval only exists BETWEEN two readings
 * of the same vehicle, so pairing one van's first reading with a generator's
 * would manufacture a gap that never happened.
 */
function readingsByVehicle(readings: ReadingRow[]): Map<number, ReadingRow[]> {
  const perVehicle = new Map<number, ReadingRow[]>();
  for (const row of readings) {
    const list = perVehicle.get(row.vehicleId);
    if (list) {
      list.push(row);
    } else {
      perVehicle.set(row.vehicleId, [row]);
    }
  }

  // `byDateAsc` returns a copy, so the ordered map is rebuilt rather than the
  // map's arrays being sorted in place.
  const ordered = new Map<number, ReadingRow[]>();
  for (const [vehicleId, rows] of perVehicle) {
    ordered.set(vehicleId, byDateAsc(rows));
  }
  return ordered;
}

/** One vehicle's gaps between consecutive readings. */
type Interval = {
  /** The LATER reading's date: where the gap lands on a time axis. */
  endDate: string;
  /** The later reading's id, so same-day gaps still order deterministically. */
  endId: number;
  days: number;
};

/**
 * The day gaps between one vehicle's consecutive readings.
 *
 * A pair logged on the SAME day is one observation, not a zero-length gap, so it
 * is dropped: including a 0 would drag the cadence average down with a number
 * that measures the user's data entry habit rather than their check interval.
 */
function intervalsOf(rows: ReadingRow[]): Interval[] {
  const ordered = byDateAsc(rows);
  const intervals: Interval[] = [];
  for (let i = 1; i < ordered.length; i += 1) {
    const days = daysBetween(ordered[i - 1].date, ordered[i].date);
    if (days != null && days > 0) {
      intervals.push({ endDate: ordered[i].date, endId: ordered[i].id, days });
    }
  }
  return intervals;
}

/** Pooled intervals in the order they happened, ties broken by reading id. */
function inIntervalOrder(intervals: Interval[]): Interval[] {
  return [...intervals].sort((a, b) =>
    a.endDate === b.endDate
      ? a.endId - b.endId
      : a.endDate.localeCompare(b.endDate),
  );
}

/**
 * Forward-only distance covered by one vehicle's readings.
 *
 * `consecutiveDistances` owns the rule that a backwards or repeated meter
 * contributes nothing rather than a negative -- see the header note.
 */
function distancesOf(rows: ReadingRow[]): number[] {
  return consecutiveDistances(rows.map((row) => ({ value: row.odometer })));
}

/**
 * That vehicle's most recent move: latest reading minus the one before it.
 *
 * Null until the vehicle has been read twice: a single reading is a point, not a
 * change. The difference is signed on purpose -- see the header.
 */
function latestChangeOf(rows: ReadingRow[]): number | null {
  if (rows.length < 2) {
    return null;
  }
  const ordered = byDateAsc(rows);
  const latest = ordered[ordered.length - 1];
  const previous = ordered[ordered.length - 2];
  return latest.odometer - previous.odometer;
}

/**
 * Reading value over time.
 *
 * Only rendered when the scope resolves to a single vehicle, for the reason in
 * the header. `x` is days since the first reading, so the axis is real elapsed
 * time rather than a row counter.
 */
function readingTrendPoints(dataset: ReportDataset): LinePoint[] {
  const ids = scopedVehicleIds(dataset);
  if (ids.length !== 1) {
    return [];
  }
  const rows = byDateAsc(
    dataset.readings.filter(
      (row) => row.vehicleId === ids[0] && Number.isFinite(row.odometer),
    ),
  );
  if (rows.length === 0) {
    return [];
  }
  const firstDate = rows[0].date;
  return rows.map((row, index) => ({
    x: daysBetween(firstDate, row.date) ?? index,
    y: row.odometer,
  }));
}

// ------------------------------------------------------------------ report ----

export function buildReadingReport(dataset: ReportDataset): ReportResult {
  const perVehicle = readingsByVehicle(dataset.readings);
  const groups = unitGroups(dataset);
  const isSingleVehicle = dataset.scope.kind === 'vehicle';

  /** One unit group's readings, ordered by date across all of its vehicles. */
  const rowsFor = (vehicleIds: number[]): ReadingRow[] =>
    byDateAsc(
      vehicleIds.flatMap((id) =>
        (perVehicle.get(id) ?? []).filter((row) =>
          Number.isFinite(row.odometer),
        ),
      ),
    );

  /** Runs a per-unit calculator and returns the widget's value plus rows. */
  const perUnit = (
    calculate: (unit: OdometerUnit, vehicleIds: number[]) => number | null,
  ): { value: number | null; byUnit?: UnitBreakdown[] } =>
    breakdown(groups, calculate, { singleUnit: isSingleVehicle });

  // The reading on the axis that was most recently updated, NOT a total of every
  // meter: with two vans in one group the answer is whichever was read last.
  const latestReading = perUnit((_unit, vehicleIds) => {
    const rows = rowsFor(vehicleIds);
    return rows.length === 0 ? null : rows[rows.length - 1].odometer;
  });

  const minReading = perUnit((_unit, vehicleIds) =>
    extreme(
      rowsFor(vehicleIds).map((row) => row.odometer),
      (values) => Math.min(...values),
    ),
  );

  const maxReading = perUnit((_unit, vehicleIds) =>
    extreme(
      rowsFor(vehicleIds).map((row) => row.odometer),
      (values) => Math.max(...values),
    ),
  );

  // Mean of the pooled per-vehicle distances, so a unit group with one vehicle
  // reads as that vehicle's average gap and a group with several reads as their
  // pooled one.
  const distancePerInterval = perUnit((_unit, vehicleIds) =>
    mean(vehicleIds.flatMap((id) => distancesOf(perVehicle.get(id) ?? []))),
  );

  // A mean of each vehicle's most recent change, never a sum: two meters' deltas
  // do not add up to anything. Vehicles read only once contribute nothing, so the
  // figure describes the moves that could actually be observed.
  const changeVsPrevious = perUnit((_unit, vehicleIds) =>
    mean(
      vehicleIds
        .map((id) => latestChangeOf(perVehicle.get(id) ?? []))
        .filter((change): change is number => change != null),
    ),
  );

  // Days are days, so the cadence is one pooled figure across the whole scope --
  // no unit split, and no `byUnit` rows. See the header for what "pooled" means.
  const pooledIntervals = scopedVehicleIds(dataset).flatMap((id) =>
    intervalsOf(perVehicle.get(id) ?? []),
  );
  const avgIntervalDays = mean(pooledIntervals.map((entry) => entry.days));

  const widgets: Widget[] = [
    {
      key: 'readingCount',
      kind: 'count',
      value: dataset.readings.length === 0 ? null : dataset.readings.length,
    },
    { key: 'latestReading', kind: 'distance', ...latestReading },
    { key: 'avgIntervalDays', kind: 'days', value: avgIntervalDays },
    { key: 'distancePerInterval', kind: 'distance', ...distancePerInterval },
    { key: 'minReading', kind: 'distance', ...minReading },
    { key: 'maxReading', kind: 'distance', ...maxReading },
    { key: 'changeVsPrevious', kind: 'distance', ...changeVsPrevious },
  ];

  // ---------------------------------------------------------------- charts ----

  // The earliest observed date anchors the time axis of both lines, so a reading
  // and the interval that ended on it share one scale. Null when nothing was
  // read, which leaves the lines empty.
  const firstDate = byDateAsc(dataset.readings)[0]?.date ?? null;
  const orderedIntervals = inIntervalOrder(pooledIntervals);

  const readingTrend: ChartSpec = {
    key: 'readingTrend',
    kind: 'line',
    points: readingTrendPoints(dataset),
  };

  const observedDates = dataset.readings.map((row) => row.date);
  const buckets = monthBuckets(dataset.bounds, observedDates);

  const monthlyCounts = new Map<string, number>();
  for (const date of observedDates) {
    const key = monthKey(date);
    monthlyCounts.set(key, (monthlyCounts.get(key) ?? 0) + 1);
  }

  const readingsPerMonth: ChartSpec = {
    key: 'readingsPerMonth',
    kind: 'bar',
    series: [
      {
        nameKey: 'reports.series.readings',
        points: buckets.map((key) => ({
          label: monthLabel(key),
          value: monthlyCounts.get(key) ?? 0,
        })),
      },
    ],
  };

  // Pooled across vehicles, exactly like `avgIntervalDays`: each point is one
  // measured gap between two readings of the same vehicle, placed at the day it
  // ended. What the line shows is the fleet's check cadence over time, not any
  // single vehicle's mileage.
  const intervalTrend: ChartSpec = {
    key: 'intervalTrend',
    kind: 'line',
    points: orderedIntervals.map((entry, index) => ({
      x:
        (firstDate == null ? null : daysBetween(firstDate, entry.endDate)) ??
        index,
      y: entry.days,
    })),
  };

  return {
    widgets,
    charts: [readingTrend, readingsPerMonth, intervalTrend],
  };
}
