/**
 * Reports Center — shared contract.
 *
 * DESIGN RULE
 * -----------
 * Every report is a PURE function `(dataset) => ReportResult`. No React, no
 * database, no formatting, no i18n lookup. That is a deliberate break from the
 * existing `reports.tsx`, which computes ~900 lines of analytics inline in the
 * component: correct but untestable, and one bug away from a blank screen.
 *
 * A report returns plain data. The screen renders it. So:
 *   - widget maths and chart series are unit-testable with literal fixtures;
 *   - adding the 7th tab cannot destabilise the other 6;
 *   - "no data" is an explicit `null`, never a zero the UI has to guess about.
 *
 * UNITS ARE NEVER MIXED
 * ---------------------
 * Under an All-vehicles scope, money sums freely, but distance and any
 * per-distance rate must not add kilometres to miles, and hour-meter equipment
 * (tractors, generators) is not a distance at all. So per-distance widgets
 * carry a `byUnit` breakdown and the UI renders one figure per unit group
 * rather than a single misleading total.
 */
import type { Driver } from '@/db/drivers';
import type { Expense } from '@/db/expenses';
import type { FuelLog } from '@/db/fuelLogs';
import type { Income } from '@/db/incomes';
import type { MaintenanceRecord } from '@/db/maintenance';
import type { EvaluatedSchedule } from '@/db/maintenanceSchedules';
import type { Reading } from '@/db/readings';
import type { Route } from '@/db/routes';

/** A vehicle's measurement system. Deliberately closed: see the note above. */
export type OdometerUnit = 'km' | 'mi' | 'hours';

export const ODOMETER_UNITS: readonly OdometerUnit[] = ['km', 'mi', 'hours'];

export type ReportVehicle = {
  id: number;
  /** Nullable in the schema; reports fall back to a translated placeholder. */
  name: string | null;
  odometerUnit: OdometerUnit;
};

/** Which vehicles a report covers. */
export type VehicleScope = { kind: 'all' } | { kind: 'vehicle'; id: number };

export type DateBounds = { from: string; to: string };

/**
 * Everything a report needs, already scoped to the chosen vehicle(s) and
 * already filtered to the chosen dates.
 *
 * `bounds` is null for an open-ended "all time" selection, so a report can
 * bucket by month across the full history rather than inventing a start date.
 */
export type ReportDataset = {
  bounds: DateBounds | null;
  scope: VehicleScope;
  /** All vehicles, not just the scoped ones, so unit lookup always works. */
  vehicles: ReportVehicle[];
  fuelLogs: FuelLog[];
  expenses: Expense[];
  services: MaintenanceRecord[];
  incomes: Income[];
  routes: Route[];
  readings: Reading[];
  /**
   * Drivers, for name resolution only. The legacy Fleet Analytics screen labelled
   * its per-driver report with the driver's name, and an id-only chart is not
   * readable, so the Income tab needs the table to keep that quality.
   */
  drivers: Driver[];
  /**
   * Recurring maintenance PLANS with their derived status, already scoped to the
   * chosen vehicle(s).
   *
   * Deliberately NOT date-filtered: a schedule is a standing plan ("oil every
   * 10,000 km"), not a dated transaction, so the chosen period must not be able
   * to make a service that is overdue today look as though it does not exist.
   */
  schedules: EvaluatedSchedule[];
};

/**
 * How the UI should format and colour a number. Keeping presentation hints in
 * the data (rather than a `formatMoney` call inside the report) is what lets
 * the report modules stay pure and lets one tile component serve every tab.
 */
export type MetricKind =
  | 'money'
  | 'count'
  | 'distance'
  | 'efficiency'
  | 'electricConsumption'
  | 'pricePerVolume'
  | 'pricePerDistance'
  | 'days'
  | 'volume';

export type UnitBreakdown = {
  unit: OdometerUnit | 'volume';
  /** null when the group has no usable data. */
  value: number | null;
  /** How many vehicles contributed; 1 under a single-vehicle scope. */
  vehicleCount: number;
};

export type Widget = {
  /** Stable id, also used as the i18n key suffix. */
  key: string;
  kind: MetricKind;
  /** Primary figure, or null for "no data". */
  value: number | null;
  /**
   * Present for per-distance widgets under an All-vehicles scope, so km, mi
   * and hours are reported side by side instead of summed.
   */
  byUnit?: UnitBreakdown[];
  /** Optional supporting figure rendered under the value. */
  secondaryKey?: string;
  secondaryValue?: number | null;
};

export type BarPoint = {
  /** Axis label, already localised by the report's caller-supplied formatter. */
  label: string;
  value: number;
};

export type LinePoint = { x: number; y: number };

export type ChartSeries = {
  /** i18n key for the legend entry. */
  nameKey: string;
  points: BarPoint[];
};

/**
 * A chart is data plus enough metadata to render it. `kind` maps 1:1 to the
 * existing chart components (BarChart / LineChart / DonutChart), so no new
 * chart library is introduced in Phase 1.
 */
export type ChartSpec =
  | {
      key: string;
      kind: 'bar';
      /** Optional second series, rendered as an adjacent bar (Income vs Expense). */
      series: ChartSeries[];
    }
  | {
      key: string;
      kind: 'line';
      points: LinePoint[];
      /** i18n key for the y-axis unit suffix, e.g. `reports.units.perKm`. */
      unitKey?: string;
    }
  | {
      key: string;
      kind: 'donut';
      slices: { label: string; value: number }[];
    };

export type ReportResult = {
  widgets: Widget[];
  charts: ChartSpec[];
};

/** The 8 Reports Center tabs, in order. */
export const REPORT_TABS = [
  'general',
  'refueling',
  'expense',
  'income',
  'service',
  'route',
  'reading',
  'maintenance',
] as const;

export type ReportTab = (typeof REPORT_TABS)[number];

export const REPORT_TAB_LABEL_KEYS: Record<ReportTab, string> = {
  general: 'reports.tabs.general',
  refueling: 'reports.tabs.refueling',
  expense: 'reports.tabs.expense',
  income: 'reports.tabs.income',
  service: 'reports.tabs.service',
  route: 'reports.tabs.route',
  reading: 'reports.tabs.reading',
  maintenance: 'reports.tabs.maintenance',
};
