/**
 * Refueling report.
 *
 * Everything a driver wants to know about the tank: what it cost, how much went
 * in, what it burned, and how far that gets you.
 *
 * THE THREE UNKNOWNS ARE NULL, NOT ZERO
 * -------------------------------------
 * "Average fuel price" over zero priced refuels is unknown, not 0. "Efficiency"
 * over zero refuels is unknown, not 0 km/L. So every widget here is produced
 * with `mean()` / `divide()` / `extreme()`, which return null on an empty input,
 * and the UI renders an em dash.
 *
 * EFFICIENCY IS DISTANCE PER REFUEL, NOT PER LOG
 * ----------------------------------------------
 * A fuel log's odometer is the reading taken AT the fill, so the distance a
 * tank covered is the gap back to the PREVIOUS fill of the SAME vehicle.
 * Pairing logs across vehicles would produce a nonsense figure for a fleet, so
 * the series is rebuilt per vehicle (sorted by date, ties by id) and only
 * `liters > 0` fills contribute -- a zero-volume log has no efficiency to
 * report and must never produce an Infinity.
 *
 * PER-DISTANCE FIGURES ARE SPLIT BY UNIT
 * --------------------------------------
 * Efficiency, distance between refuels and remaining range are all
 * distance-based, so under an All-vehicles scope they carry a `byUnit`
 * breakdown via `unitGroups()` + `breakdown()` and a null headline. Kilometres
 * are never added to miles, and hour-meter equipment is not a distance at all.
 *
 * FILL UNITS ARE NOT CONVERTED HERE
 * --------------------------------
 * `liters` is stored in BASE units (writes run the user's fill unit through
 * `toBaseLiters`, see `src/utils/format.ts`), so summing it and calling the
 * result a volume is already correct. The `fill_unit_at_write` column exists
 * only to support the repair multiplier for legacy rows; re-applying it here
 * would double-convert every value. Converting for DISPLAY is the caller's job,
 * which is exactly why this module does no formatting at all.
 */
import {
  breakdown,
  byDateAsc,
  consecutiveDistances,
  daysBetween,
  divide,
  mean,
  monthBuckets,
  monthKey,
  sum,
  unitGroups,
} from './series';
import type { FuelLog } from '@/db/fuelLogs';
import type {
  ChartSpec,
  LinePoint,
  OdometerUnit,
  ReportDataset,
  ReportResult,
  UnitBreakdown,
  Widget,
} from './types';

/**
 * Fuel price per unit for one log.
 *
 * Prefers the stored `pricePerLiter` because it is the figure the user entered
 * and it survives an edit to `cost` or to the fill unit. Falls back to
 * cost / volume. A log with neither is SKIPPED rather than counted as a
 * 0-priced refill, which would drag the average towards nothing.
 */
function priceOf(log: FuelLog): number | null {
  if (log.pricePerLiter != null && log.pricePerLiter > 0) {
    return log.pricePerLiter;
  }
  const derived = divide(log.cost, log.liters);
  // A derived price of 0 means "nothing was paid for anything", which is a
  // missing price, not a free refill. `divide` cannot tell those apart.
  return derived != null && derived > 0 ? derived : null;
}

/** A fill, plus the distance it covered when that distance is knowable. */
type RefuelSample = {
  vehicleId: number;
  date: string;
  liters: number;
  cost: number;
  fuelType: string | null;
  station: string | null;
  price: number | null;
  /** Odometer gap from this vehicle's previous fill. Null on the first fill. */
  distance: number | null;
};

/**
 * Pairs each fill with the distance since the previous fill of the same vehicle.
 *
 * Built per vehicle, sorted by date then id, so two fills on the same day still
 * pair deterministically. `consecutiveDistances` owns the forward-only rule: a
 * gap that is zero or negative (an odometer correction, a typo, a fuel log added
 * out of order) yields no distance, and the fill that follows it therefore has
 * none either.
 */
function refuelSamples(dataset: ReportDataset): RefuelSample[] {
  const perVehicle = new Map<number, FuelLog[]>();
  for (const log of dataset.fuelLogs) {
    const list = perVehicle.get(log.vehicleId);
    if (list) {
      list.push(log);
    } else {
      perVehicle.set(log.vehicleId, [log]);
    }
  }

  const samples: RefuelSample[] = [];
  for (const logs of perVehicle.values()) {
    const withOdometer = byDateAsc(logs).filter(
      (log): log is FuelLog & { odometer: number } => log.odometer != null,
    );
    const distances = consecutiveDistances(
      withOdometer.map((log) => ({ value: log.odometer })),
    );

    // `distances[i]` is the gap INTO `withOdometer[i + 1]`, so the first fill
    // of a vehicle never gets a distance.
    const distanceByLogId = new Map<number, number>();
    distances.forEach((distance, index) => {
      distanceByLogId.set(withOdometer[index + 1].id, distance);
    });

    for (const log of byDateAsc(logs)) {
      samples.push({
        vehicleId: log.vehicleId,
        date: log.date,
        liters: log.liters,
        cost: log.cost,
        fuelType: log.fuelType,
        station: log.station,
        price: priceOf(log),
        distance: distanceByLogId.get(log.id) ?? null,
      });
    }
  }
  return samples;
}

/** Distance per unit for one fill. Null unless distance AND volume exist. */
function efficiencyOf(sample: RefuelSample): number | null {
  if (sample.distance == null || sample.liters <= 0) {
    return null;
  }
  return divide(sample.distance, sample.liters);
}

/** Min / max that return null rather than Infinity / -Infinity on empty input. */
function extreme(
  values: number[],
  pick: (values: number[]) => number,
): number | null {
  const usable = values.filter((value) => Number.isFinite(value));
  return usable.length === 0 ? null : pick(usable);
}

/** Usable efficiencies, in fill order, for one set of samples. */
function efficienciesOf(samples: RefuelSample[]): number[] {
  return samples
    .map(efficiencyOf)
    .filter((value): value is number => value != null);
}

/** Usable distances, in fill order, for one set of samples. */
function distancesOf(samples: RefuelSample[]): number[] {
  return samples
    .map((sample) => sample.distance)
    .filter((value): value is number => value != null);
}

/** The most recent sample. Same-date ties keep the first, which is deterministic. */
function latestOf(samples: RefuelSample[]): RefuelSample | null {
  let latest: RefuelSample | null = null;
  for (const sample of samples) {
    if (latest == null || sample.date > latest.date) {
      latest = sample;
    }
  }
  return latest;
}

/** The most recent fill that actually has a usable efficiency figure. */
function latestEfficiencyOf(samples: RefuelSample[]): number | null {
  let latest: { date: string; efficiency: number } | null = null;
  for (const sample of samples) {
    const efficiency = efficiencyOf(sample);
    if (efficiency == null) {
      continue;
    }
    if (latest == null || sample.date > latest.date) {
      latest = { date: sample.date, efficiency };
    }
  }
  return latest?.efficiency ?? null;
}

/** Raw `YYYY-MM` label; the UI localises it. See general.ts for why. */
function monthLabel(key: string): string {
  return key;
}

export function buildRefuelingReport(dataset: ReportDataset): ReportResult {
  const samples = refuelSamples(dataset);
  const priced = samples
    .map((sample) => sample.price)
    .filter((value): value is number => value != null);

  const groups = unitGroups(dataset);
  const isSingleVehicle = dataset.scope.kind === 'vehicle';

  /** Samples belonging to one unit group's vehicles. */
  const samplesFor = (vehicleIds: number[]): RefuelSample[] => {
    const scoped = new Set(vehicleIds);
    return samples.filter((sample) => scoped.has(sample.vehicleId));
  };

  /** Runs a per-unit calculator and returns the widget's value plus rows. */
  const perUnit = (
    calculate: (unit: OdometerUnit, vehicleIds: number[]) => number | null,
  ): { value: number | null; byUnit?: UnitBreakdown[] } =>
    breakdown(groups, calculate, { singleUnit: isSingleVehicle });

  const avgEfficiency = perUnit((_unit, vehicleIds) =>
    mean(efficienciesOf(samplesFor(vehicleIds))),
  );

  const bestEfficiency = perUnit((_unit, vehicleIds) =>
    extreme(efficienciesOf(samplesFor(vehicleIds)), (values) =>
      Math.max(...values),
    ),
  );

  const worstEfficiency = perUnit((_unit, vehicleIds) =>
    extreme(efficienciesOf(samplesFor(vehicleIds)), (values) =>
      Math.min(...values),
    ),
  );

  const avgDistanceBetweenRefuels = perUnit((_unit, vehicleIds) =>
    mean(distancesOf(samplesFor(vehicleIds))),
  );

  /**
   * Remaining range = the MOST RECENT efficiency x the MOST RECENT fill volume:
   * how far the tank currently in the car would have carried the driver at their
   * recent rate. Either input missing means the answer is unknown, not zero, so
   * this returns null rather than pretending the tank is empty.
   */
  const estimatedRemainingRange = perUnit((_unit, vehicleIds) => {
    const scoped = samplesFor(vehicleIds);
    const latestEfficiency = latestEfficiencyOf(scoped);
    const latestVolume = latestOf(scoped)?.liters ?? null;

    if (latestEfficiency == null || latestVolume == null || latestVolume <= 0) {
      return null;
    }
    return latestEfficiency * latestVolume;
  });

  // Days between fills is unit-free (a day is a day), so it is computed once
  // across the scope rather than per unit group.
  const perVehicleDates = new Map<number, string[]>();
  for (const sample of samples) {
    const list = perVehicleDates.get(sample.vehicleId);
    if (list) {
      list.push(sample.date);
    } else {
      perVehicleDates.set(sample.vehicleId, [sample.date]);
    }
  }
  const dayGaps: number[] = [];
  for (const dates of perVehicleDates.values()) {
    const ordered = [...dates].sort();
    for (let i = 1; i < ordered.length; i += 1) {
      const gap = daysBetween(ordered[i - 1], ordered[i]);
      if (gap != null && gap > 0) {
        dayGaps.push(gap);
      }
    }
  }

  // ---------------------------------------------------------------- widgets ----

  const widgets: Widget[] = [
    {
      key: 'fuelCostTotal',
      kind: 'money',
      value: totalOrNull(samples.map((s) => s.cost)),
    },
    {
      key: 'fuelVolumeTotal',
      kind: 'volume',
      value: totalOrNull(samples.map((s) => s.liters)),
    },
    {
      key: 'refuelCount',
      kind: 'count',
      value: samples.length === 0 ? null : samples.length,
    },
    { key: 'avgFuelPrice', kind: 'pricePerVolume', value: mean(priced) },
    {
      key: 'lowestFuelPrice',
      kind: 'pricePerVolume',
      value: extreme(priced, (values) => Math.min(...values)),
    },
    {
      key: 'highestFuelPrice',
      kind: 'pricePerVolume',
      value: extreme(priced, (values) => Math.max(...values)),
    },
    { key: 'avgEfficiency', kind: 'efficiency', ...avgEfficiency },
    { key: 'bestEfficiency', kind: 'efficiency', ...bestEfficiency },
    { key: 'worstEfficiency', kind: 'efficiency', ...worstEfficiency },
    {
      key: 'avgDistanceBetweenRefuels',
      kind: 'distance',
      ...avgDistanceBetweenRefuels,
    },
    { key: 'avgDaysBetweenRefuels', kind: 'days', value: mean(dayGaps) },
    {
      key: 'estimatedRemainingRange',
      kind: 'distance',
      ...estimatedRemainingRange,
    },
    {
      key: 'monthlyFuelProjection',
      kind: 'money',
      value: projectedMonthCost(dataset),
    },
  ];

  // ----------------------------------------------------------------- charts ----

  const buckets = monthBuckets(
    dataset.bounds,
    samples.map((sample) => sample.date),
  );
  const monthlyCost = new Map<string, number>();
  const monthlyVolume = new Map<string, number>();
  for (const sample of samples) {
    const key = monthKey(sample.date);
    monthlyCost.set(key, (monthlyCost.get(key) ?? 0) + sample.cost);
    monthlyVolume.set(key, (monthlyVolume.get(key) ?? 0) + sample.liters);
  }

  const monthlyFuelCost: ChartSpec = {
    key: 'monthlyFuelCost',
    kind: 'bar',
    series: [
      {
        nameKey: 'reports.series.fuelCost',
        points: buckets.map((key) => ({
          label: monthLabel(key),
          value: monthlyCost.get(key) ?? 0,
        })),
      },
    ],
  };

  const monthlyFuelVolume: ChartSpec = {
    key: 'monthlyFuelVolume',
    kind: 'bar',
    series: [
      {
        nameKey: 'reports.series.fuelVolume',
        points: buckets.map((key) => ({
          label: monthLabel(key),
          value: monthlyVolume.get(key) ?? 0,
        })),
      },
    ],
  };

  // Priced fills only: a fill with no derivable price is skipped rather than
  // plotted as 0, which would read as "this station gave fuel away".
  const fuelPriceTrend: ChartSpec = {
    key: 'fuelPriceTrend',
    kind: 'line',
    points: orderedPricedPoints(samples),
  };

  const gasStationUsage: ChartSpec = {
    key: 'gasStationUsage',
    kind: 'donut',
    slices: sortedTotals(
      totalsBy(
        samples,
        (s) => s.station,
        (s) => s.cost,
      ),
    ),
  };

  const fuelTypeDistribution: ChartSpec = {
    key: 'fuelTypeDistribution',
    kind: 'donut',
    slices: sortedTotals(
      totalsBy(
        samples,
        (s) => s.fuelType,
        (s) => s.liters,
      ),
    ),
  };

  const fuelEfficiencyTrend: ChartSpec = {
    key: 'fuelEfficiencyTrend',
    kind: 'line',
    points: orderedEfficiencyPoints(samples),
  };

  return {
    widgets,
    charts: [
      monthlyFuelCost,
      monthlyFuelVolume,
      fuelPriceTrend,
      gasStationUsage,
      fuelTypeDistribution,
      fuelEfficiencyTrend,
    ],
  };
}

/**
 * Sum, or null when there is nothing to sum.
 *
 * Keeps "no fuel spend" (null) distinct from "spend of zero" (0), which a raw
 * `sum([])` would collapse into the same misleading answer.
 */
function totalOrNull(values: number[]): number | null {
  return values.length === 0 ? null : sum(values);
}

/** Label -> total, skipping rows with nothing meaningful to attribute them to. */
function totalsBy(
  samples: RefuelSample[],
  label: (sample: RefuelSample) => string | null,
  value: (sample: RefuelSample) => number,
): Map<string, number> {
  const totals = new Map<string, number>();
  for (const sample of samples) {
    const key = label(sample);
    if (key == null || key.trim() === '') {
      continue;
    }
    totals.set(key, (totals.get(key) ?? 0) + value(sample));
  }
  return totals;
}

/** Descending by total, ties by label, so the donut order is deterministic. */
function sortedTotals(totals: Map<string, number>) {
  return [...totals.entries()]
    .map(([label, value]) => ({ label, value }))
    .sort((a, b) => b.value - a.value || a.label.localeCompare(b.label));
}

/** Samples in fill order, ties broken by vehicle so output never reshuffles. */
function inFillOrder(samples: RefuelSample[]): RefuelSample[] {
  return [...samples].sort((a, b) =>
    a.date === b.date
      ? a.vehicleId - b.vehicleId
      : a.date.localeCompare(b.date),
  );
}

/** Price per unit per priced fill, indexed so the line reads left to right. */
function orderedPricedPoints(samples: RefuelSample[]): LinePoint[] {
  const points: LinePoint[] = [];
  for (const sample of inFillOrder(samples)) {
    if (sample.price == null) {
      continue;
    }
    points.push({ x: points.length, y: sample.price });
  }
  return points;
}

/** Distance per unit per fill that has both a distance and a volume. */
function orderedEfficiencyPoints(samples: RefuelSample[]): LinePoint[] {
  const points: LinePoint[] = [];
  for (const sample of inFillOrder(samples)) {
    const efficiency = efficiencyOf(sample);
    if (efficiency == null) {
      continue;
    }
    points.push({ x: points.length, y: efficiency });
  }
  return points;
}

/**
 * Full-month fuel cost for the month the range ENDS in.
 *
 * Two rules keep this from lying:
 *
 *  1. Project only from COMPLETE months. `bounds.to` is the latest day the user
 *     asked for, and the month it falls in may still be running, so that bucket
 *     is excluded from the average. If no complete month with fuel spend is
 *     observed, the answer is null -- stretching "this month so far" over 30
 *     days on its own assumes an even refuel cadence the data does not support,
 *     and would produce a figure that shrinks every time the user opens the
 *     screen.
 *  2. Months with no fuel spend are skipped rather than averaged in as zeros;
 *     a month the user did not fuel is not evidence of a free month.
 */
function projectedMonthCost(dataset: ReportDataset): number | null {
  const bounds = dataset.bounds;
  if (!bounds) {
    // An unbounded "all time" range has no current month: its last bucket is the
    // end of history, not a month in progress, so there is nothing to project.
    return null;
  }

  const currentKey = monthKey(bounds.to.slice(0, 10));

  // Totalled per MONTH, then averaged across months. Averaging the individual
  // fills instead would weight a month with seven refuels seven times as heavily
  // as a month with one, which is not what "a typical month costs" means.
  const monthly = new Map<string, number>();
  for (const log of dataset.fuelLogs) {
    const key = monthKey(log.date);
    monthly.set(key, (monthly.get(key) ?? 0) + log.cost);
  }

  const observed = [...monthly.entries()]
    .filter(([key, total]) => key < currentKey && total > 0)
    .map(([, total]) => total);

  return mean(observed);
}
