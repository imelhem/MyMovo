import type { SQLiteDatabase } from 'expo-sqlite';

import type { OdometerUnit } from '@/db/settings';
import { getActiveLocaleTag } from '@/i18n/formatting';

export type FleetRow = {
  vehicleId: number;
  name: string | null;
  make: string;
  model: string;
  vehicleType: string;
  odometer: number;
  odometerUnit: OdometerUnit;
  driverId: number | null;
  driverName: string | null;
  /** Every driver linked to the vehicle (a vehicle can be shared). */
  driverNames: string[];
  periodSpend: number;
  periodIncome: number;
  periodFuel: number;
  periodService: number;
  periodExpense: number;
  totalSpend: number;
  totalIncome: number;
  fuelCount: number;
  serviceCount: number;
  openReminders: number;
  lastServiceDate: string | null;
  incomePerUnit: number;
  costPerUnit: number;
};

export type FleetSummary = {
  rows: FleetRow[];
  totals: {
    vehicles: number;
    periodSpend: number;
    periodIncome: number;
    net: number;
    openReminders: number;
    totalSpend: number;
    totalIncome: number;
  };
  driverRollup: {
    driverId: number;
    name: string;
    vehicles: number;
    periodIncome: number;
    periodSpend: number;
  }[];
};

type RawRow = {
  vehicle_id: number;
  name: string | null;
  make: string;
  model: string;
  vehicle_type: string | null;
  odometer: number;
  odometer_unit: string | null;
  driver_id: number | null;
  driver_name: string | null;
  period_spend: number | null;
  period_income: number | null;
  period_fuel: number | null;
  period_service: number | null;
  period_expense: number | null;
  total_spend: number | null;
  total_income: number | null;
  fuel_count: number | null;
  service_count: number | null;
  open_reminders: number | null;
  last_service_date: string | null;
  first_odometer: number | null;
};

function toUnit(value: string | null): OdometerUnit {
  return value === 'mi' ? 'mi' : value === 'hours' ? 'hours' : 'km';
}

/**
 * One pass over the tables a fleet overview needs: spend/income per vehicle for
 * the period (`fromDate`, null = all time), record counts, open reminders and
 * the last service date.
 */
export async function getFleetSummary(
  db: SQLiteDatabase,
  fromDate: string | null,
): Promise<FleetSummary> {
  const rows = await db.getAllAsync<RawRow>(
    `SELECT
       v.id AS vehicle_id,
       v.name,
       v.make,
       v.model,
       v.vehicle_type,
       v.odometer,
       v.odometer_unit,
       v.driver_id,
       d.name AS driver_name,
       COALESCE((
         SELECT SUM(cost) FROM fuel_logs f
         WHERE f.vehicle_id = v.id AND (? IS NULL OR f.date >= ?)
       ), 0) + COALESCE((
         SELECT SUM(amount) FROM expenses e
         WHERE e.vehicle_id = v.id AND (? IS NULL OR e.date >= ?)
       ), 0) + COALESCE((
         SELECT SUM(total_cost) FROM maintenance_records m
         WHERE m.vehicle_id = v.id AND (? IS NULL OR m.date >= ?)
       ), 0) AS period_spend,
       COALESCE((
         SELECT SUM(amount) FROM incomes i
         WHERE i.vehicle_id = v.id AND (? IS NULL OR i.date >= ?)
       ), 0) AS period_income,
       COALESCE((
         SELECT SUM(cost) FROM fuel_logs f
         WHERE f.vehicle_id = v.id AND (? IS NULL OR f.date >= ?)
       ), 0) AS period_fuel,
       COALESCE((
         SELECT SUM(total_cost) FROM maintenance_records m
         WHERE m.vehicle_id = v.id AND (? IS NULL OR m.date >= ?)
       ), 0) AS period_service,
       COALESCE((
         SELECT SUM(amount) FROM expenses e
         WHERE e.vehicle_id = v.id AND (? IS NULL OR e.date >= ?)
       ), 0) AS period_expense,
       COALESCE((
         SELECT SUM(cost) FROM fuel_logs f WHERE f.vehicle_id = v.id
       ), 0) + COALESCE((
         SELECT SUM(amount) FROM expenses e WHERE e.vehicle_id = v.id
       ), 0) + COALESCE((
         SELECT SUM(total_cost) FROM maintenance_records m WHERE m.vehicle_id = v.id
       ), 0) AS total_spend,
       COALESCE((
         SELECT SUM(amount) FROM incomes i WHERE i.vehicle_id = v.id
       ), 0) AS total_income,
       (SELECT COUNT(*) FROM fuel_logs f WHERE f.vehicle_id = v.id) AS fuel_count,
       (SELECT COUNT(*) FROM maintenance_records m WHERE m.vehicle_id = v.id) AS service_count,
       (SELECT COUNT(*) FROM reminders r
         WHERE r.vehicle_id = v.id AND r.status = 'pending'
           AND r.id NOT IN (SELECT reminder_id FROM safety_check_plans WHERE reminder_id IS NOT NULL)) AS open_reminders,
       (SELECT MAX(m.date) FROM maintenance_records m WHERE m.vehicle_id = v.id) AS last_service_date,
       (SELECT MIN(f.odometer) FROM fuel_logs f
         WHERE f.vehicle_id = v.id AND f.odometer IS NOT NULL
       ) AS first_odometer
     FROM vehicles v
     LEFT JOIN drivers d ON d.id = v.driver_id
     ORDER BY v.name COLLATE NOCASE ASC, v.make COLLATE NOCASE ASC`,
    fromDate,
    fromDate,
    fromDate,
    fromDate,
    fromDate,
    fromDate,
    fromDate,
    fromDate,
    fromDate,
    fromDate,
    fromDate,
    fromDate,
    fromDate,
    fromDate,
  );

  // A vehicle can have several drivers, so the rollup and the row labels use
  // every linked driver, not just the legacy primary one.
  const driverLinks = await db.getAllAsync<{
    vehicle_id: number;
    name: string;
  }>(
    `SELECT vd.vehicle_id AS vehicle_id, d.name AS name
     FROM vehicle_drivers vd
     JOIN drivers d ON d.id = vd.driver_id
     ORDER BY d.name COLLATE NOCASE ASC`,
  );
  const driversByVehicle = new Map<number, string[]>();
  for (const link of driverLinks) {
    const list = driversByVehicle.get(link.vehicle_id) ?? [];
    list.push(link.name);
    driversByVehicle.set(link.vehicle_id, list);
  }

  const mapped: FleetRow[] = rows.map((row) => {
    const odometer = row.odometer ?? 0;
    const first = row.first_odometer ?? odometer;
    const usedUnits = Math.max(0, odometer - first);
    const totalSpend = row.total_spend ?? 0;
    return {
      vehicleId: row.vehicle_id,
      name: row.name,
      make: row.make,
      model: row.model,
      vehicleType: row.vehicle_type ?? 'Car',
      odometer,
      odometerUnit: toUnit(row.odometer_unit),
      driverId: row.driver_id,
      driverName: row.driver_name,
      driverNames: driversByVehicle.get(row.vehicle_id) ?? [],
      periodSpend: row.period_spend ?? 0,
      periodIncome: row.period_income ?? 0,
      periodFuel: row.period_fuel ?? 0,
      periodService: row.period_service ?? 0,
      periodExpense: row.period_expense ?? 0,
      totalSpend,
      totalIncome: row.total_income ?? 0,
      fuelCount: row.fuel_count ?? 0,
      serviceCount: row.service_count ?? 0,
      openReminders: row.open_reminders ?? 0,
      lastServiceDate: row.last_service_date,
      incomePerUnit: usedUnits > 0 ? (row.total_income ?? 0) / usedUnits : 0,
      costPerUnit: usedUnits > 0 ? totalSpend / usedUnits : 0,
    };
  });

  const totals = mapped.reduce(
    (acc, row) => ({
      vehicles: acc.vehicles + 1,
      periodSpend: acc.periodSpend + row.periodSpend,
      periodIncome: acc.periodIncome + row.periodIncome,
      net: acc.net + row.periodIncome - row.periodSpend,
      openReminders: acc.openReminders + row.openReminders,
      totalSpend: acc.totalSpend + row.totalSpend,
      totalIncome: acc.totalIncome + row.totalIncome,
    }),
    {
      vehicles: 0,
      periodSpend: 0,
      periodIncome: 0,
      net: 0,
      openReminders: 0,
      totalSpend: 0,
      totalIncome: 0,
    },
  );

  // A vehicle can have several drivers, so the rollup below counts every
  // linked driver, not just the legacy primary one.
  const driverMap = new Map<
    string,
    {
      driverId: number;
      name: string;
      vehicles: number;
      periodIncome: number;
      periodSpend: number;
    }
  >();
  for (const row of mapped) {
    const names =
      driversByVehicle.get(row.vehicleId) ??
      (row.driverName != null ? [row.driverName] : []);
    for (const name of names) {
      const entry = driverMap.get(name) ?? {
        driverId: row.driverId ?? 0,
        name,
        vehicles: 0,
        periodIncome: 0,
        periodSpend: 0,
      };
      entry.vehicles += 1;
      entry.periodIncome += row.periodIncome;
      entry.periodSpend += row.periodSpend;
      driverMap.set(name, entry);
    }
  }

  return {
    rows: mapped,
    totals,
    driverRollup: [...driverMap.values()].sort(
      (a, b) => b.periodIncome - a.periodIncome,
    ),
  };
}

export type FleetMonthPoint = { label: string; spend: number; income: number };

/** Fleet-wide spend and income per month for the trend chart. */
export async function getFleetMonthlyTotals(
  db: SQLiteDatabase,
  months: number,
): Promise<FleetMonthPoint[]> {
  const now = new Date();
  const out: FleetMonthPoint[] = [];
  for (let i = months - 1; i >= 0; i--) {
    const d = new Date(now.getFullYear(), now.getMonth() - i, 1);
    const prefix = `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}`;
    const [spend, income] = await Promise.all([
      db.getFirstAsync<{ total: number | null }>(
        `SELECT
           COALESCE((SELECT SUM(cost) FROM fuel_logs WHERE date LIKE ?), 0)
           + COALESCE((SELECT SUM(amount) FROM expenses WHERE date LIKE ?), 0)
           + COALESCE((SELECT SUM(total_cost) FROM maintenance_records WHERE date LIKE ?), 0)
           AS total`,
        `${prefix}%`,
        `${prefix}%`,
        `${prefix}%`,
      ),
      db.getFirstAsync<{ total: number | null }>(
        'SELECT COALESCE(SUM(amount), 0) AS total FROM incomes WHERE date LIKE ?',
        `${prefix}%`,
      ),
    ]);
    out.push({
      label: d.toLocaleString(getActiveLocaleTag(), { month: 'short' }),
      spend: spend?.total ?? 0,
      income: income?.total ?? 0,
    });
  }
  return out;
}
