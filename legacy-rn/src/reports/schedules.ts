/**
 * Maintenance Schedule report — what is due, and how often.
 *
 * This tab covers the OTHER half of maintenance, the one the Service tab cannot
 * see. The Service tab reads `maintenance_records`: money already spent on work
 * that has happened. A schedule in `maintenance_schedules` is the PLAN that
 * decides whether that work is ever going to happen again -- "oil every 10,000
 * km or 6 months" -- so this report answers "what is coming, and how often does
 * this fleet expect to be serviced", never "what did it cost" (that is already
 * on the Service tab, and counting it twice would double the user's impression
 * of their servicing).
 *
 * SCHEDULES ARE NOT DATE-FILTERED
 * -------------------------------
 * A fuel log, an expense and a service record are dated FACTS, so the period
 * selector is a real question about them. A schedule is a standing plan: it has
 * no date of its own, only a distance target and a calendar target measured from
 * its last service. Filtering them by the chosen range would let a user pick
 * "this month" and be told that nothing is overdue, which is the one thing this
 * tab exists to prevent. The loader therefore hands over every schedule in the
 * vehicle scope with its status already derived, and this module does not
 * re-apply `bounds` at all.
 *
 * STATUS IS RE-DERIVED, NEVER STORED
 * ----------------------------------
 * `evaluateSchedules()` already recomputes `effectiveStatus` from the current
 * odometer and date, so the `status` column in the row -- only ever a cache of
 * that computation -- is never read here. A schedule whose stored status says
 * NORMAL while it is three thousand kilometres past due is counted as overdue,
 * because the derived status is the authoritative one.
 *
 * COUNTING STATUSES, NOT DATING THEM
 * ----------------------------------
 * `upcomingServices` counts `due_soon` PLUS `overdue`, not just `due_soon`: the
 * pair of widgets is meant to be read together, and an overdue service is more
 * upcoming than a due-soon one, not less. It is also the actionable count -- the
 * number the user can do something about right now.
 *
 * THE AVERAGE INTERVAL IS PER UNIT, NOT A FLEET FIGURE
 * ----------------------------------------------------
 * `distanceInterval` is expressed in the owning vehicle's own unit, so a fleet
 * spanning kilometres and miles (or hour-meter equipment, whose "distance" is
 * engine hours) cannot have its intervals averaged into one number: 10,000 km
 * and 3,000 miles is not 6,500 of anything. A schedule carries no unit of its
 * own, so the group comes from the vehicle it belongs to: `unitGroups()` buckets
 * the scoped vehicles by measurement unit, and each group averages only the
 * intervals of schedules belonging to its own vehicles. That also means a
 * schedule whose vehicle is missing from the dataset has an unknown unit and is
 * left out of every group rather than guessed into one.
 *
 * ZERO OR NULL
 * ------------
 * The two counts are `0` for an empty schedule list, because "nothing is due"
 * is a real and useful answer to "what is due". The average interval is `null`
 * there, because the average of no intervals is unknown, not zero -- an em dash
 * says "no distance-based plans exist", which is a different statement from
 * "the average plan is 0 km".
 */
import { averageInterval } from '@/db/maintenanceScheduleEngine';

import { breakdown, unitGroups } from './series';
import type {
  ReportDataset,
  ReportResult,
  UnitBreakdown,
  Widget,
} from './types';

/** The row shape `ReportDataset` already carries, so no db import is needed. */
type ScheduleRow = ReportDataset['schedules'][number];

/** The statuses that mean work is waiting to be done. */
const ACTIONABLE_STATUSES: readonly ScheduleRow['effectiveStatus'][] = [
  'due_soon',
  'overdue',
];

function countByStatus(
  schedules: ScheduleRow[],
  status: ScheduleRow['effectiveStatus'],
): number {
  return schedules.filter((schedule) => schedule.effectiveStatus === status)
    .length;
}

/** Schedules in one unit group, matched by the vehicle that owns them. */
function schedulesInGroup(
  schedules: ScheduleRow[],
  vehicleIds: number[],
): ScheduleRow[] {
  const inGroup = new Set(vehicleIds);
  return schedules.filter((schedule) => inGroup.has(schedule.vehicleId));
}

/**
 * Average distance interval across one unit group.
 *
 * `averageInterval()` already drops null and non-positive intervals -- a
 * date-only schedule ("brake fluid every 2 years") has no distance interval and
 * must not be counted as a 0 -- and returns null when nothing survives, which is
 * what makes an empty group an honest em dash rather than a misleading 0.
 */
function groupAverageInterval(
  schedules: ScheduleRow[],
  vehicleIds: number[],
): number | null {
  return averageInterval(
    schedulesInGroup(schedules, vehicleIds).map(
      (schedule) => schedule.distanceInterval,
    ),
  );
}

// ------------------------------------------------------------------ report ----

export function buildScheduleReport(dataset: ReportDataset): ReportResult {
  const schedules = dataset.schedules;

  // Counted off the DERIVED status, so a stale cached value can never hide a
  // service that is already past due.
  const upcomingServices = schedules.filter((schedule) =>
    ACTIONABLE_STATUSES.includes(schedule.effectiveStatus),
  ).length;
  const overdueServices = countByStatus(schedules, 'overdue');

  // A distance, so the per-unit rule applies: the headline is null under an
  // All-vehicles scope spanning units, and the UI renders one row per group.
  const averageMaintenanceInterval: {
    value: number | null;
    byUnit?: UnitBreakdown[];
  } = breakdown(
    unitGroups(dataset),
    (_unit, vehicleIds) => groupAverageInterval(schedules, vehicleIds),
    { singleUnit: dataset.scope.kind === 'vehicle' },
  );

  const widgets: Widget[] = [
    { key: 'upcomingServices', kind: 'count', value: upcomingServices },
    { key: 'overdueServices', kind: 'count', value: overdueServices },
    {
      key: 'averageMaintenanceInterval',
      kind: 'distance',
      ...averageMaintenanceInterval,
    },
  ];

  // ---------------------------------------------------------------- charts ----

  // No charts. The spec asked for widgets only, and there is no honest chart to
  // draw from a list of plans: a schedule has no history (the Service tab owns
  // completed work) and no magnitude to plot. The Reports Center renders an empty
  // chart list without complaint, so returning one here rather than inventing a
  // bar chart of counts.
  return { widgets, charts: [] };
}
