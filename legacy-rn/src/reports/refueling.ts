import { dashboardEfficiency } from '@/utils/dashboard-efficiency';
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
 * A CHARGE IS A FILL WITH A DIFFERENT FUEL
 * ----------------------------------------
 * An EV log carries the same three numbers a tank does -- energy in, money out,
 * price paid -- so the electric panel is built with the same helpers. Two things
 * differ and both are load-bearing:
 *
 *   - `avgChargingEfficiency` is DISTANCE PER kWh, so a HIGHER figure is
 *     better; the tank widgets above measure the opposite, and a UI that shares
 *     their formatting must not also share their "lower is better" colouring.
 *   - a session with no energy is not a free session. `chargingKwh` of 0 or null
 *     contributes no efficiency, no rate and no energy, and never an Infinity.
 *
 * Charging efficiency is per-distance, so it is split per unit group like every
 * other distance figure: km/kWh and h/kWh are different quantities and a mean of
 * the two would be meaningless.
 *
 * THE PRICE OF A CHARGE HAS ONE PRECEDENCE, NOT TWO
 * -------------------------------------------------
 * `chargingCostPerKwh` wins when the user entered one, because it survives an
 * edit to `cost` or to the session size; otherwise the rate is derived from
 * cost over energy, exactly as `priceOf` does for a liquid fill. An unpriceable
 * charge is skipped rather than counted as 0.
 *
 * BATTERY WEAR IS CLAMPED AT ZERO
 * -------------------------------
 * A pack whose measured capacity has RISEN -- a replaced cell, a re-calibrated
 * meter -- is not "negative wear", and a figure below zero would read as a fault.
 * The legacy screen already printed a flat 0 for that case, so the clamp is kept
 * here with the real number behind it. A pack with no end reading, or a baseline
 * of 0, has an unknown loss and reports null.
 *
 * PLANT AND EQUIPMENT ARE METERED IN HOURS
 * ----------------------------------------
 * A generator, tractor or boat has no kilometres, so the hour-meter widgets only
 * exist for the `hours` unit group; a km or mi group gets null rather than money
 * divided by distance. Samples come from BOTH fuel logs and service records --
 * a service is what drives the hour counter on most plant -- and every span is
 * differenced within ONE machine before the group sums spans and money.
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

// ---------------------------------------------------------------- electric ----

/** `home` | `public` | null, taken from the row shape already imported. */
type ChargingLocation = FuelLog['chargingLocation'];

/** A charge, plus the distance it carried the vehicle when that is knowable. */
type ChargeSample = {
  vehicleId: number;
  date: string;
  kwh: number;
  cost: number;
  /** Odometer gap since this vehicle's previous log. Null on the first log. */
  distance: number | null;
  rate: number | null;
  location: ChargingLocation | null;
};

/**
 * A log that actually put energy into a battery.
 *
 * Written as a type guard so the sample builder can read `chargingKwh` as the
 * number it has just proved it is: an electric session logged without an energy
 * figure has no volume, so it has no efficiency to report.
 */
function isChargeLog(log: FuelLog): log is FuelLog & { chargingKwh: number } {
  return (
    log.fuelType === 'Electric' &&
    log.chargingKwh != null &&
    log.chargingKwh > 0
  );
}

/**
 * Price per kWh for one charge.
 *
 * One precedence, matching `priceOf` for a liquid fill: the rate the user entered
 * wins, because it survives an edit to `cost` or to the session size, and cost
 * over energy is the fallback. A charge with neither is SKIPPED by the caller
 * rather than counted as 0, which would drag the average towards nothing and
 * make the home-vs-public comparison meaningless.
 */
function chargeRateOf(log: FuelLog): number | null {
  if (log.chargingCostPerKwh != null && log.chargingCostPerKwh > 0) {
    return log.chargingCostPerKwh;
  }
  if (log.cost > 0 && log.chargingKwh != null && log.chargingKwh > 0) {
    return divide(log.cost, log.chargingKwh);
  }
  return null;
}

/**
 * Odometer gap behind every log that has one, keyed by log id.
 *
 * Rebuilt per vehicle and ordered by date then id, exactly like `refuelSamples`,
 * so two charges on one day still pair deterministically. The gap is measured
 * against whatever the meter said last, NOT against the previous charge: a charge
 * in the middle of a fuel log's gap is a real gap and hiding it would understate
 * every efficiency on an EV that also tops up with liquid fuel.
 *
 * `consecutiveDistances` DROPS any gap that does not move forward (an odometer
 * correction, a typo, a log entered out of order), so its array is SHORTER than
 * the reading list and entry `i` of the result does NOT belong to reading `i`.
 * The two are therefore walked together below, consuming a gap only at the
 * reading where the meter actually advanced.
 */
function distancesByLogId(dataset: ReportDataset): Map<number, number> {
  const perVehicle = new Map<number, FuelLog[]>();
  for (const log of dataset.fuelLogs) {
    const list = perVehicle.get(log.vehicleId);
    if (list) {
      list.push(log);
    } else {
      perVehicle.set(log.vehicleId, [log]);
    }
  }

  const distances = new Map<number, number>();
  for (const logs of perVehicle.values()) {
    const readings = byDateAsc(logs).filter(
      (log): log is FuelLog & { odometer: number } => log.odometer != null,
    );
    const gaps = consecutiveDistances(
      readings.map((log) => ({ value: log.odometer })),
    );

    let next = 0;
    let previous: number | null = null;
    for (const log of readings) {
      if (previous != null && log.odometer > previous && next < gaps.length) {
        distances.set(log.id, gaps[next]);
        next += 1;
      }
      previous = log.odometer;
    }
  }
  return distances;
}

/** Every charge in scope, paired with the distance it carried the vehicle. */
function chargeSamples(dataset: ReportDataset): ChargeSample[] {
  const distances = distancesByLogId(dataset);
  const samples: ChargeSample[] = [];
  for (const log of dataset.fuelLogs) {
    if (!isChargeLog(log)) {
      continue;
    }
    samples.push({
      vehicleId: log.vehicleId,
      date: log.date,
      kwh: log.chargingKwh,
      cost: log.cost,
      distance: distances.get(log.id) ?? null,
      rate: chargeRateOf(log),
      location: log.chargingLocation,
    });
  }
  return samples;
}

/** Distance per kWh for one charge. Null unless the distance is knowable. */
function chargingEfficiencyOf(sample: ChargeSample): number | null {
  if (sample.distance == null) {
    return null;
  }
  return divide(sample.distance, sample.kwh);
}

/** Usable charging efficiencies, in charge order. Higher is better here. */
function chargingEfficienciesOf(samples: ChargeSample[]): number[] {
  return samples
    .map(chargingEfficiencyOf)
    .filter((value): value is number => value != null);
}

/** The priced charges only, so an unpriceable session cannot average in as 0. */
function ratesOf(samples: ChargeSample[]): number[] {
  return samples
    .map((sample) => sample.rate)
    .filter((value): value is number => value != null);
}

/** One point per charge: the distance covered, and what that bought. */
function orderedChargingEfficiencyPoints(samples: ChargeSample[]): LinePoint[] {
  const points: LinePoint[] = [];
  const ordered = [...samples].sort((a, b) =>
    a.date === b.date
      ? a.vehicleId - b.vehicleId
      : a.date.localeCompare(b.date),
  );
  for (const sample of ordered) {
    if (sample.distance == null) {
      continue;
    }
    const efficiency = chargingEfficiencyOf(sample);
    if (efficiency == null) {
      continue;
    }
    points.push({ x: sample.distance, y: efficiency });
  }
  return points;
}

// ----------------------------------------------------------------- battery ----

/** A pack reading: usable capacity, measured at a known odometer. */
type BatteryReading = {
  odometer: number;
  capacityKwh: number;
};

/**
 * Every usable pack reading in scope, ordered by odometer.
 *
 * Both halves are required. A capacity with no odometer cannot be placed on the
 * health curve, and an odometer with no capacity says nothing about the pack;
 * dropping either would silently invent a second data point. Odometer order is
 * what makes "first" a baseline and "last" the latest test, so ties break by
 * date and then id to keep the curve deterministic.
 */
function batteryReadings(dataset: ReportDataset): BatteryReading[] {
  return dataset.fuelLogs
    .filter(
      (
        log,
      ): log is FuelLog & { odometer: number; batteryCapacityKwh: number } =>
        log.batteryCapacityKwh != null &&
        log.batteryCapacityKwh > 0 &&
        log.odometer != null,
    )
    .sort(
      (a, b) =>
        a.odometer - b.odometer ||
        (a.date === b.date ? a.id - b.id : a.date.localeCompare(b.date)),
    )
    .map((log) => ({
      odometer: log.odometer,
      capacityKwh: log.batteryCapacityKwh,
    }));
}

/**
 * Fraction of the baseline capacity that is gone, floored at zero.
 *
 * A change needs two points. One reading is a capacity, not a wear figure, and
 * differencing it against itself would report a beautifully confident 0% on a
 * pack nobody has ever re-tested. A baseline of 0 cannot be divided by either,
 * so both leave the loss unknown while `batteryBaselineKwh` and
 * `batteryLatestKwh` still report what is known.
 */
function batteryLossOf(readings: BatteryReading[]): number | null {
  if (readings.length < 2) {
    return null;
  }
  const baseline = readings[0].capacityKwh;
  const latest = readings[readings.length - 1].capacityKwh;
  if (baseline <= 0) {
    return null;
  }
  // Math.max, not a filter: an IMPROVED pack reports exactly 0 loss, matching
  // the flat 0 the legacy screen printed for a capacity that went up.
  return Math.max(0, (baseline - latest) / baseline);
}

// -------------------------------------------------------------- hour meter ----

/** A dated hours reading with the spend attached to it. */
type HourSample = {
  vehicleId: number;
  date: string;
  hours: number;
  cost: number;
};

/**
 * Hour-meter readings from fuel logs AND service records, in date order.
 *
 * Both sources matter: on most plant the hour counter moves because of fuel and
 * because of work, and counting only one of them would report a cost per hour
 * that the operator never sees. Ties break on the vehicle so two machines
 * recorded on the same day never swap places between renders.
 */
function hourSamples(
  dataset: ReportDataset,
  vehicleIds: number[],
): HourSample[] {
  const scoped = new Set(vehicleIds);
  const samples: HourSample[] = [];
  for (const log of dataset.fuelLogs) {
    if (scoped.has(log.vehicleId) && log.odometer != null) {
      samples.push({
        vehicleId: log.vehicleId,
        date: log.date,
        hours: log.odometer,
        cost: log.cost,
      });
    }
  }
  for (const record of dataset.services) {
    if (scoped.has(record.vehicleId) && record.odometer != null) {
      samples.push({
        vehicleId: record.vehicleId,
        date: record.date,
        hours: record.odometer,
        cost: record.totalCost,
      });
    }
  }
  return samples.sort((a, b) =>
    a.date === b.date
      ? a.vehicleId - b.vehicleId
      : a.date.localeCompare(b.date),
  );
}

/**
 * Hours tracked by a unit group: the sum of each machine's own span.
 *
 * A span is differenced INSIDE one machine, so a generator's 400 hours is never
 * subtracted from a tractor's 90. Only once every span is its own machine's may
 * they be added: the group is a single unit, so the sum is machine-hours rather
 * than a difference between two unrelated meters.
 */
function trackedHoursOf(samples: HourSample[]): number {
  const perVehicle = new Map<number, HourSample[]>();
  for (const sample of samples) {
    const list = perVehicle.get(sample.vehicleId);
    if (list) {
      list.push(sample);
    } else {
      perVehicle.set(sample.vehicleId, [sample]);
    }
  }

  let tracked = 0;
  for (const readings of perVehicle.values()) {
    const ordered = [...readings].sort((a, b) =>
      a.date === b.date ? a.hours - b.hours : a.date.localeCompare(b.date),
    );
    const first = ordered[0];
    const last = ordered[ordered.length - 1];
    // A machine read once has a point, not a span, and a counter that went
    // backwards is a correction: neither may subtract hours.
    tracked += Math.max(0, last.hours - first.hours);
  }
  return tracked;
}

/** Spend per hour for each stretch of advancing hour-meter readings. */
function hourlyCostPoints(samples: HourSample[]): LinePoint[] {
  const points: LinePoint[] = [];
  let previous: HourSample | null = null;
  for (const sample of samples) {
    // The stretch must move the meter forward and must start on a sample that
    // cost something; `divide` then turns the spend logged at the end of the
    // stretch into a rate rather than letting a zero-length one blow up.
    if (
      previous != null &&
      sample.hours > previous.hours &&
      previous.cost > 0
    ) {
      const rate = divide(sample.cost, sample.hours - previous.hours);
      if (rate != null) {
        points.push({ x: sample.hours, y: rate });
      }
    }
    previous = sample;
  }
  return points;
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

  // ------------------------------------------------- electric, pack and plant ----

  const charges = chargeSamples(dataset);

  /** Charges belonging to one unit group's vehicles. */
  const chargesFor = (vehicleIds: number[]): ChargeSample[] => {
    const scoped = new Set(vehicleIds);
    return charges.filter((sample) => scoped.has(sample.vehicleId));
  };

  // Distance per kWh, so it is a per-unit figure: km/kWh and h/kWh are different
  // quantities and averaging them together would describe neither vehicle.
  const avgChargingEfficiency = perUnit((_unit, vehicleIds) =>
    mean(chargingEfficienciesOf(chargesFor(vehicleIds))),
  );

  const totalEnergyKwh = totalOrNull(charges.map((sample) => sample.kwh));

  // Home vs public, from the priced charges only: an unpriced session has no rate
  // to average and no place in the comparison. A side with no priced charge
  // reports null rather than 0 -- nothing was paid there, nothing is known.
  const ratedCharges = charges.filter((sample) => sample.rate != null);
  const homeCharges = ratedCharges.filter(
    (sample) => sample.location === 'home',
  );
  const publicCharges = ratedCharges.filter(
    (sample) => sample.location === 'public',
  );

  const battery = batteryReadings(dataset);
  const batteryBaseline = battery[0]?.capacityKwh ?? null;
  const batteryLatest = battery[battery.length - 1]?.capacityKwh ?? null;

  // Only equipment metered in hours has a cost per hour. A km or mi group
  // returns null here rather than dividing money by distance.
  const hourSamplesFor = (
    unit: OdometerUnit,
    vehicleIds: number[],
  ): HourSample[] => (unit === 'hours' ? hourSamples(dataset, vehicleIds) : []);

  const hoursTracked = perUnit((unit, vehicleIds) => {
    const tracked = trackedHoursOf(hourSamplesFor(unit, vehicleIds));
    // One reading is a point, not a span, so "hours tracked" stays unknown
    // rather than reporting a machine that never ran.
    return tracked > 0 ? tracked : null;
  });

  const costPerHour = perUnit((unit, vehicleIds) => {
    const samples = hourSamplesFor(unit, vehicleIds);
    const tracked = trackedHoursOf(samples);
    if (tracked <= 0) {
      return null;
    }
    // Fuel and service spend over the hours the same group ran.
    return divide(sum(samples.map((sample) => sample.cost)), tracked);
  });

  const incomePerHour = perUnit((unit, vehicleIds) => {
    const tracked = trackedHoursOf(hourSamplesFor(unit, vehicleIds));
    if (tracked <= 0) {
      return null;
    }
    const scoped = new Set(vehicleIds);
    // No earning logged is no income DATA, so the rate is unknown rather than a
    // confident zero -- the same distinction `totalOrNull` draws for a total.
    const earnings = totalOrNull(
      dataset.incomes
        .filter((income) => scoped.has(income.vehicleId))
        .map((income) => income.amount),
    );
    return earnings == null ? null : divide(earnings, tracked);
  });

  // Only the hours groups feed the hourly line, so kilometres can never share an
  // x-axis with hours.
  const hoursVehicleIds = groups
    .filter((group) => group.unit === 'hours')
    .flatMap((group) => group.vehicleIds);

  // Consumption estimates use charging intervals only, including intermediate
  // sessions without meter readings. Keep odometer units and vehicles separate.
  const electricConsumption = (pick: 'average' | 'latest' | 'best' | 'worst') =>
    breakdown(
      groups,
      (unit, vehicleIds) => {
        if (unit === 'hours') return null;
        const scoped = new Set(vehicleIds);
        const summary = dashboardEfficiency(
          dataset.fuelLogs.filter(
            (log) =>
              scoped.has(log.vehicleId) &&
              (log.chargingKwh != null || log.fuelType === 'Electric'),
          ),
          unit,
        );
        const values = summary.samples.map((sample) => 100 / sample.value);
        if (pick === 'latest')
          return summary.latest ? 100 / summary.latest.value : null;
        if (pick === 'best')
          return extreme(values, (values) => Math.min(...values));
        if (pick === 'worst')
          return extreme(values, (values) => Math.max(...values));
        return summary.average != null ? 100 / summary.average : null;
      },
      { singleUnit: false },
    );

  // ---------------------------------------------------------------- widgets ----

  const widgets: Widget[] = [
    {
      key: 'avgElectricConsumption',
      kind: 'electricConsumption',
      ...electricConsumption('average'),
    },
    {
      key: 'lastElectricConsumption',
      kind: 'electricConsumption',
      ...electricConsumption('latest'),
    },
    {
      key: 'bestElectricConsumption',
      kind: 'electricConsumption',
      ...electricConsumption('best'),
    },
    {
      key: 'worstElectricConsumption',
      kind: 'electricConsumption',
      ...electricConsumption('worst'),
    },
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
    // Electric. `avgChargingEfficiency` and `batteryLossPercent` are bare
    // ratios, so they carry no unit in the data: `efficiency` would render them
    // through the combustion L/100km conversion, which is a different quantity
    // entirely. The unit travels in the widget's label instead.
    {
      key: 'avgChargingEfficiency',
      kind: 'count',
      ...avgChargingEfficiency,
    },
    // A rate per kWh, and the contract's `pricePerVolume` would hardcode a '/L'
    // suffix to it, so the money formatter plus a labelled unit is the honest
    // rendering of the legacy "avg cost / kWh" tile.
    { key: 'chargingCostPerKwh', kind: 'money', value: mean(ratesOf(charges)) },
    { key: 'totalEnergyKwh', kind: 'volume', value: totalEnergyKwh },
    // Home vs public charging. Null on whichever side has no priced charge.
    {
      key: 'homeChargingRate',
      kind: 'money',
      value: mean(ratesOf(homeCharges)),
    },
    {
      key: 'publicChargingRate',
      kind: 'money',
      value: mean(ratesOf(publicCharges)),
    },
    {
      key: 'homeChargingSpend',
      kind: 'money',
      value: totalOrNull(homeCharges.map((sample) => sample.cost)),
    },
    {
      key: 'publicChargingSpend',
      kind: 'money',
      value: totalOrNull(publicCharges.map((sample) => sample.cost)),
    },
    // Pack health, in the fraction of the baseline that is gone: 0.04 is 4%.
    { key: 'batteryBaselineKwh', kind: 'volume', value: batteryBaseline },
    { key: 'batteryLatestKwh', kind: 'volume', value: batteryLatest },
    {
      key: 'batteryLossPercent',
      kind: 'count',
      value: batteryLossOf(battery),
    },
    // Hour-meter equipment. `hoursTracked` is a distance-kind figure because
    // hours are measured on the same counter, and `breakdown()` supplies the
    // 'hrs' suffix per unit group.
    { key: 'hoursTracked', kind: 'distance', ...hoursTracked },
    { key: 'costPerHour', kind: 'pricePerDistance', ...costPerHour },
    { key: 'incomePerHour', kind: 'pricePerDistance', ...incomePerHour },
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

  // One point per charge that carries a distance: x is how far the car went, y
  // is what that charge bought. Chronological, so the line reads forwards; the
  // legacy screen plotted these newest-first.
  const chargingEfficiencyTrend: ChartSpec = {
    key: 'chargingEfficiencyTrend',
    kind: 'line',
    points: orderedChargingEfficiencyPoints(charges),
  };

  // Pack capacity against distance covered: the flattest line is the healthy one.
  const batteryHealthTrend: ChartSpec = {
    key: 'batteryHealthTrend',
    kind: 'line',
    points: battery.map((reading) => ({
      x: reading.odometer,
      y: reading.capacityKwh,
    })),
  };

  const hourlyCostTrend: ChartSpec = {
    key: 'hourlyCostTrend',
    kind: 'line',
    points: hourlyCostPoints(hourSamples(dataset, hoursVehicleIds)),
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
      chargingEfficiencyTrend,
      batteryHealthTrend,
      hourlyCostTrend,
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
