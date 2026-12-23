/**
 * Reports Center — dataset loader.
 *
 * One read pass per domain, already scoped by vehicle and filtered by date.
 * Each tab then derives its widgets from this one immutable snapshot, so
 * switching tabs never re-queries and every tab is guaranteed to describe the
 * exact same slice of data.
 *
 * Date filtering happens HERE rather than in each report, for the same reason:
 * seven copies of "is this record in range?" is seven chances to disagree about
 * a route with a missing `endDate`.
 */
import type { SQLiteDatabase } from 'expo-sqlite';

import { getDrivers } from '@/db/drivers';
import { getExpenses } from '@/db/expenses';
import { getFuelLogs } from '@/db/fuelLogs';
import { getIncomes } from '@/db/incomes';
import { getMaintenanceRecords } from '@/db/maintenance';
import { evaluateSchedules } from '@/db/maintenanceSchedules';
import { getReadings } from '@/db/readings';
import { getRoutes } from '@/db/routes';
import { getVehicles, type Vehicle } from '@/db/vehicles';
import {
  rangeBounds,
  toISODateLocal,
  type RangeKey,
} from '@/utils/record-filter';

import { inRange, inRangeCoalesce } from './series';
import type {
  DateBounds,
  OdometerUnit,
  ReportDataset,
  ReportVehicle,
  VehicleScope,
} from './types';

export type ReportFilter = {
  range: RangeKey;
  customStart: string;
  customEnd: string;
  scope: VehicleScope;
};

function isOdometerUnit(value: string): value is OdometerUnit {
  return value === 'km' || value === 'mi' || value === 'hours';
}

/**
 * Loads the whole snapshot for one filter selection.
 *
 * `null` from `rangeBounds` means "all time" and is preserved as a null
 * `bounds`, which the reports treat as unbounded rather than defaulting to
 * some invented window.
 */
export async function loadReportDataset(
  db: SQLiteDatabase,
  filter: ReportFilter,
  cachedVehicles?: Vehicle[],
): Promise<ReportDataset> {
  const bounds = rangeBounds(
    filter.range,
    filter.customStart.trim(),
    filter.customEnd.trim(),
  ) as DateBounds | null;

  // The vehicle list is always the whole fleet: a report needs the unit of
  // every vehicle it might reference, even when the scope is a single car.
  const fleet = cachedVehicles ?? (await getVehicles(db));
  const vehicles: ReportVehicle[] = fleet.map((vehicle) => ({
    id: vehicle.id,
    name: vehicle.name,
    odometerUnit: isOdometerUnit(vehicle.odometerUnit)
      ? vehicle.odometerUnit
      : 'km',
  }));

  const vehicleId = filter.scope.kind === 'vehicle' ? filter.scope.id : null;

  const [
    fuelLogs,
    expenses,
    services,
    incomes,
    routes,
    readings,
    drivers,
    schedules,
  ] = await Promise.all([
    getFuelLogs(db, vehicleId, bounds),
    getExpenses(db, vehicleId, bounds),
    getMaintenanceRecords(db, vehicleId, bounds),
    getIncomes(db, vehicleId, bounds),
    getRoutes(db, vehicleId, bounds),
    getReadings(db, vehicleId, bounds),
    getDrivers(db),
    // `today` is passed explicitly so the loader -- the one impure layer --
    // owns the clock, and every report below stays pure.
    evaluateSchedules(db, vehicleId, toISODateLocal(new Date()), fleet),
  ]);

  return {
    bounds,
    scope: filter.scope,
    vehicles,
    // Fuel, expense and service costs are stored in separate tables, so the
    // date filter is applied per table here and the reports can sum across them
    // without double counting.
    fuelLogs: fuelLogs.filter((log) => inRange(log.date, bounds)),
    expenses: expenses.filter((row) => inRange(row.date, bounds)),
    services: services.filter((row) => inRange(row.date, bounds)),
    incomes: incomes.filter((row) => inRange(row.date, bounds)),
    // A route's span is the reliable field: `startDate` may be null on a
    // route that only records an end date, and vice versa.
    routes: routes.filter((route) =>
      inRangeCoalesce(
        [route.startDate, route.endDate, route.createdAt],
        bounds,
      ),
    ),
    readings: readings.filter((row) => inRange(row.date, bounds)),
    // Not date-filtered: the drivers table holds no dated facts. It is here
    // only so a report can resolve a driverId to a name.
    drivers,
    // Also NOT date-filtered, for a different and stronger reason: a schedule is
    // a standing PLAN with no date of its own, so the chosen period must not be
    // able to make an overdue service disappear. `evaluateSchedules` applies the
    // vehicle scope and re-derives each status from the current odometer and
    // date, which is the authoritative answer -- the stored `status` column is
    // only ever a cache of it.
    schedules,
  };
}
