/**
 * Smart maintenance schedules — the evaluation engine.
 *
 * WHY THIS IS PURE
 * -----------------
 * "Whichever comes first" is the whole difficulty of the feature: two triggers,
 * two clocks (a distance that only advances when the vehicle is driven, and a
 * calendar that advances whether it is or not). Getting that arithmetic wrong
 * produces a service that is silently never due, or one that is overdue from
 * the day it is created. So every rule below is a pure function over plain data,
 * testable with literal fixtures and no database and no clock.
 *
 * `today` and `odometer` are ALWAYS passed in. Nothing here reads the system
 * clock, so a schedule's status cannot change because a test ran on a different
 * day.
 */
import type { MaintenanceSchedule } from './maintenanceSchedules';

export type ScheduleStatus = 'normal' | 'due_soon' | 'overdue';

/**
 * Statuses. Stored lowercase; the spec names them upper case because that is how
 * they are displayed. `effectiveScheduleStatus` is authoritative and lower case.
 */
export const SCHEDULE_STATUSES: readonly ScheduleStatus[] = [
  'normal',
  'due_soon',
  'overdue',
];

/** Days of runway at which a date-based schedule is "due soon". */
export const DUE_SOON_DAYS = 30;

/**
 * Fraction of a distance interval that counts as "due soon".
 *
 * A fixed kilometre figure would be wrong on opposite ends of the fleet: 500 km
 * is generous on a car serviced every 20,000 km and meaningless on a truck
 * serviced every 500 km. A ratio scales with the interval.
 */
export const DUE_SOON_DISTANCE_RATIO = 0.05;

/** Floor for the distance "due soon" window, so short intervals still warn. */
export const DUE_SOON_DISTANCE_FLOOR = 500;

/** Days in a year, for the date arithmetic. Calendar-correct enough here. */
const DAYS_PER_YEAR = 365;

export type ScheduleTrigger = 'distance' | 'date' | 'hybrid' | 'none';

/**
 * Which triggers a schedule uses.
 *
 * `none` means both intervals are missing: the schedule can never come due, and
 * the repository rejects it so this cannot normally be stored.
 */
export function scheduleTrigger(schedule: {
  distanceInterval: number | null;
  timeIntervalDays: number | null;
}): ScheduleTrigger {
  const byDistance =
    schedule.distanceInterval != null && schedule.distanceInterval > 0;
  const byDate =
    schedule.timeIntervalDays != null && schedule.timeIntervalDays > 0;
  if (byDistance && byDate) return 'hybrid';
  if (byDistance) return 'distance';
  if (byDate) return 'date';
  return 'none';
}

/** ISO `YYYY-MM-DD` shifted by whole days, without touching the system clock. */
export function addDays(iso: string, days: number): string {
  const base = Date.parse(`${iso.slice(0, 10)}T00:00:00Z`);
  if (!Number.isFinite(base)) {
    return iso;
  }
  return new Date(base + days * 86_400_000).toISOString().slice(0, 10);
}

/** Whole days from `from` to `to`; negative when `to` is in the past. */
export function daysBetween(from: string, to: string): number | null {
  const a = Date.parse(`${from.slice(0, 10)}T00:00:00Z`);
  const b = Date.parse(`${to.slice(0, 10)}T00:00:00Z`);
  if (!Number.isFinite(a) || !Number.isFinite(b)) {
    return null;
  }
  return Math.round((b - a) / 86_400_000);
}

/**
 * The next due distance and date for a schedule, from its last service.
 *
 * Each half is computed ONLY when its trigger is configured, so a date-based
 * schedule has no phantom odometer target and vice versa. That is what makes
 * `hybrid` a true "whichever comes first" rather than a silent AND.
 *
 * `lastDistance` defaults to 0 when absent, so a schedule created for a vehicle
 * already at 150,000 km becomes due at 150,000 + interval rather than at
 * interval-from-zero.
 */
export function computeNextDue(
  schedule: {
    distanceInterval: number | null;
    timeIntervalDays: number | null;
    lastDistance: number | null;
    lastServiceDate: string | null;
  },
  fallbackOdometer: number,
  fallbackToday: string,
): { nextDueDistance: number | null; nextDueDate: string | null } {
  const byDistance =
    schedule.distanceInterval != null && schedule.distanceInterval > 0;
  const byDate =
    schedule.timeIntervalDays != null && schedule.timeIntervalDays > 0;

  const baseDistance = schedule.lastDistance ?? Math.max(0, fallbackOdometer);

  return {
    nextDueDistance: byDistance
      ? Math.round(baseDistance + (schedule.distanceInterval as number))
      : null,
    nextDueDate: byDate
      ? addDays(
          schedule.lastServiceDate ?? fallbackToday,
          schedule.timeIntervalDays as number,
        )
      : null,
  };
}

/**
 * The authoritative status.
 *
 * OVERDUE beats DUE_SOON: on a hybrid schedule both clocks can be past, and
 * "overdue" is the stronger statement. A schedule with no trigger at all is
 * NORMAL, never OVERDUE — an unconfigured schedule must not nag.
 */
export function effectiveScheduleStatus(
  schedule: {
    distanceInterval: number | null;
    timeIntervalDays: number | null;
    nextDueDistance: number | null;
    nextDueDate: string | null;
  },
  odometer: number,
  today: string,
): ScheduleStatus {
  if (scheduleTrigger(schedule) === 'none') {
    return 'normal';
  }

  const dueDistance =
    schedule.nextDueDistance != null &&
    schedule.distanceInterval != null &&
    schedule.distanceInterval > 0
      ? schedule.nextDueDistance - odometer
      : null;
  const dueDays =
    schedule.nextDueDate != null
      ? daysBetween(today, schedule.nextDueDate)
      : null;

  const overdueByDistance = dueDistance != null && dueDistance < 0;
  const overdueByDate = dueDays != null && dueDays < 0;
  if (overdueByDistance || overdueByDate) {
    return 'overdue';
  }

  const window = Math.max(
    DUE_SOON_DISTANCE_FLOOR,
    (schedule.distanceInterval ?? 0) * DUE_SOON_DISTANCE_RATIO,
  );
  const soonByDistance = dueDistance != null && dueDistance <= window;
  const soonByDate = dueDays != null && dueDays <= DUE_SOON_DAYS;
  if (soonByDistance || soonByDate) {
    return 'due_soon';
  }

  return 'normal';
}

/**
 * Days of runway left before the schedule comes due.
 *
 * The MINIMUM of the two clocks, which is precisely what "whichever comes
 * first" means for a hybrid schedule. Null when neither clock applies, or when
 * an already-past target has no meaningful runway.
 */
export function daysUntilDue(
  schedule: {
    distanceInterval: number | null;
    nextDueDistance: number | null;
    nextDueDate: string | null;
    lastDistance: number | null;
    lastServiceDate: string | null;
  },
  odometer: number,
  today: string,
): number | null {
  const candidates: number[] = [];

  if (
    schedule.nextDueDistance != null &&
    schedule.distanceInterval != null &&
    schedule.distanceInterval > 0
  ) {
    const km = schedule.nextDueDistance - odometer;
    if (km <= 0) {
      // Already past: due now, so zero runway rather than a negative number.
      candidates.push(0);
    } else {
      const perDayKm = estimateKmPerDay(
        {
          lastDistance:
            (schedule as { lastDistance?: number | null }).lastDistance ?? null,
          lastServiceDate:
            (schedule as { lastServiceDate?: string | null }).lastServiceDate ??
            null,
        },
        today,
      );
      if (perDayKm != null && perDayKm > 0) {
        candidates.push(Math.floor(km / perDayKm));
      }
    }
  }

  if (schedule.nextDueDate != null) {
    const days = daysBetween(today, schedule.nextDueDate);
    if (days != null) {
      candidates.push(Math.max(0, days));
    }
  }

  if (candidates.length === 0) {
    return null;
  }
  return Math.min(...candidates);
}

/**
 * Average daily distance, used to convert a distance target into days.
 *
 * Without a historical average there is no honest conversion, so the function
 * returns null and the date clock wins on its own. Guessing a fleet-wide
 * average here would produce confidently wrong "due in 12 days" figures.
 */
export function estimateKmPerDay(
  schedule: {
    lastDistance: number | null;
    lastServiceDate: string | null;
  },
  today: string,
): number | null {
  if (
    schedule.lastDistance == null ||
    !schedule.lastServiceDate ||
    schedule.lastDistance <= 0
  ) {
    return null;
  }
  const elapsed = daysBetween(schedule.lastServiceDate, today);
  if (elapsed == null || elapsed <= 0) {
    return null;
  }
  return schedule.lastDistance / elapsed;
}

/** Default interval for a named service, in km and days. */
export type ScheduleTemplate = {
  key: string;
  name: string;
  category: string;
  /** null disables the distance trigger. */
  distanceKm: number | null;
  /** null disables the date trigger. */
  days: number | null;
};

/**
 * The 13 service types, with the intervals a typical manufacturer quotes.
 *
 * `null` on an axis is meaningful, not a placeholder: cabin filters and air
 * filters are distance-based, brake fluid and coolant are calendar-based, and
 * oil is a hybrid. Copying one of these gives a schedule that already knows
 * which trigger it needs.
 */
export const SCHEDULE_TEMPLATES: readonly ScheduleTemplate[] = [
  {
    key: 'oil_change',
    name: 'Oil Change',
    category: 'Engine',
    distanceKm: 10000,
    days: 180,
  },
  {
    key: 'air_filter',
    name: 'Air Filter',
    category: 'Engine',
    distanceKm: 15000,
    days: null,
  },
  {
    key: 'fuel_filter',
    name: 'Fuel Filter',
    category: 'Engine',
    distanceKm: 20000,
    days: null,
  },
  {
    key: 'cabin_filter',
    name: 'Cabin Filter',
    category: 'Cabin',
    distanceKm: 15000,
    days: null,
  },
  {
    key: 'brake_pads',
    name: 'Brake Pads',
    category: 'Brakes',
    distanceKm: 30000,
    days: null,
  },
  {
    key: 'brake_fluid',
    name: 'Brake Fluid',
    category: 'Brakes',
    distanceKm: null,
    days: 730,
  },
  {
    key: 'coolant',
    name: 'Coolant',
    category: 'Cooling',
    distanceKm: null,
    days: 730,
  },
  {
    key: 'transmission_oil',
    name: 'Transmission Oil',
    category: 'Drivetrain',
    distanceKm: 60000,
    days: null,
  },
  {
    key: 'timing_belt',
    name: 'Timing Belt',
    category: 'Engine',
    distanceKm: 100000,
    days: null,
  },
  {
    key: 'spark_plugs',
    name: 'Spark Plugs',
    category: 'Engine',
    distanceKm: 50000,
    days: null,
  },
  {
    key: 'battery',
    name: 'Battery',
    category: 'Electrical',
    distanceKm: null,
    days: 1095,
  },
  {
    key: 'tire_rotation',
    name: 'Tire Rotation',
    category: 'Tires',
    distanceKm: 10000,
    days: 182,
  },
  {
    key: 'tire_replacement',
    name: 'Tire Replacement',
    category: 'Tires',
    distanceKm: 40000,
    days: null,
  },
  {
    key: 'custom',
    name: 'Custom',
    category: 'Other',
    distanceKm: null,
    days: null,
  },
];

export function scheduleTemplate(key: string): ScheduleTemplate | undefined {
  return SCHEDULE_TEMPLATES.find((template) => template.key === key);
}

/** Median-ish average interval across a set of schedules, for reporting. */
export function averageInterval(values: (number | null)[]): number | null {
  const usable = values.filter(
    (value): value is number =>
      value != null && Number.isFinite(value) && value > 0,
  );
  if (usable.length === 0) {
    return null;
  }
  const total = usable.reduce((sum, value) => sum + value, 0);
  return Math.round(total / usable.length);
}

/** Days for a year, exposed so callers can render a schedule in months. */
export const DAYS_PER_SCHEDULE_YEAR = DAYS_PER_YEAR;

/**
 * Attaches the derived status and runway to a stored schedule.
 *
 * `nextDue*` are recomputed from the schedule's own last-service anchor rather
 * than trusted from the row, so a schedule written before an odometer typo is
 * still judged on its inputs.
 */
export function evaluateSchedule(
  schedule: MaintenanceSchedule,
  odometer: number,
  today: string,
): EvaluatedSchedule {
  const { nextDueDistance, nextDueDate } = computeNextDue(
    schedule,
    odometer,
    today,
  );
  return {
    ...schedule,
    nextDueDistance,
    nextDueDate,
    effectiveStatus: effectiveScheduleStatus(
      {
        distanceInterval: schedule.distanceInterval,
        timeIntervalDays: schedule.timeIntervalDays,
        nextDueDistance,
        nextDueDate,
      },
      odometer,
      today,
    ),
    daysUntilDue: daysUntilDue(
      { ...schedule, nextDueDistance, nextDueDate },
      odometer,
      today,
    ),
  };
}

export type EvaluatedSchedule = MaintenanceSchedule & {
  effectiveStatus: ScheduleStatus;
  daysUntilDue: number | null;
};
