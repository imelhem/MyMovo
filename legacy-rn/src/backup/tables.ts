import { IV_BYTES, SALT_BYTES } from './types';

/**
 * One entry per table that holds user data, in FOREIGN-KEY-SAFE ORDER:
 * a table never appears before something it references.
 *
 * Why this is a hand-maintained manifest rather than a loop over
 * `sqlite_master`: column lists are pinned explicitly so a future `ALTER TABLE
 * ADD COLUMN` cannot silently change a backup's shape, and the soft-reference
 * columns below have no declared FK, so nothing in the database can tell the
 * restore code they exist.
 */

export type TableRef = {
  /** Column on THIS table. */
  column: string;
  /** Table it points at. */
  table: string;
  /**
   * True when the schema declares no FOREIGN KEY for this column. The app
   * stores these as bare integers and can leave them dangling — `deleteDriver`
   * does not sweep `incomes.driver_id`, for example — so the validator reports
   * them as warnings, never as errors that block a restore.
   */
  soft?: boolean;
};

export type TableSpec = {
  name: string;
  /** Explicit column list. Exported and imported by these names only. */
  columns: string[];
  /** Whether the table has a single-column INTEGER `id` to remap on merge. */
  hasId: boolean;
  refs: TableRef[];
  /**
   * Natural key used by merge mode to decide "this record already exists".
   * Merge NEVER overwrites, so a duplicate is skipped rather than updated.
   */
  mergeKeys: string[];
  /**
   * Tables added AFTER the first release of formatVersion 1.
   *
   * A backup exported by the previous app version legitimately lacks them, so
   * requiring their presence would reject every file that version ever wrote.
   * Validation therefore reports a missing optional table as a WARNING (it is
   * imported as empty) while a missing required table still aborts the restore.
   * New exports always contain every manifest table regardless.
   */
  optional?: boolean;
};

export const BACKUP_TABLES: TableSpec[] = [
  {
    name: 'app_settings',
    columns: ['key', 'value', 'updated_at'],
    hasId: false,
    refs: [],
    mergeKeys: ['key'],
  },
  {
    name: 'data_lists',
    columns: ['id', 'category', 'name', 'created_at'],
    hasId: true,
    refs: [],
    // Backs the UNIQUE(category, name) constraint.
    mergeKeys: ['category', 'name'],
  },
  {
    name: 'users',
    columns: ['id', 'name', 'role', 'pin', 'is_active', 'created_at'],
    hasId: true,
    refs: [],
    mergeKeys: ['name', 'role'],
  },
  {
    name: 'drivers',
    columns: [
      'id',
      'name',
      'phone',
      'email',
      'license_number',
      'license_class',
      'license_expiry',
      'notes',
      'is_active',
      'created_at',
      'updated_at',
    ],
    hasId: true,
    refs: [],
    mergeKeys: ['name', 'phone'],
  },
  {
    name: 'vehicles',
    columns: [
      'id',
      'name',
      'make',
      'model',
      'year',
      'license_plate',
      'vehicle_type',
      'fuel_type',
      'photo_uri',
      'vin',
      'is_plugin',
      'has_adblue',
      'odometer',
      'odometer_unit',
      'driver_id',
      'notes',
      'created_at',
      'updated_at',
    ],
    hasId: true,
    // `driver_id` has no declared FK; the real relationship is vehicle_drivers.
    refs: [{ column: 'driver_id', table: 'drivers', soft: true }],
    mergeKeys: ['name', 'make', 'model', 'vin'],
  },
  {
    // Composite PRIMARY KEY (vehicle_id, driver_id) and no `id` column, so it is
    // both inserted and deduplicated purely on its natural key.
    name: 'vehicle_drivers',
    columns: ['vehicle_id', 'driver_id'],
    hasId: false,
    refs: [
      { column: 'vehicle_id', table: 'vehicles' },
      { column: 'driver_id', table: 'drivers' },
    ],
    mergeKeys: ['vehicle_id', 'driver_id'],
  },
  {
    name: 'checklist_templates',
    columns: ['id', 'name', 'created_at'],
    hasId: true,
    refs: [],
    mergeKeys: ['name'],
  },
  {
    name: 'checklist_template_items',
    columns: ['id', 'template_id', 'label', 'position'],
    hasId: true,
    refs: [{ column: 'template_id', table: 'checklist_templates' }],
    mergeKeys: ['template_id', 'label', 'position'],
  },
  {
    name: 'readings',
    columns: [
      'id',
      'vehicle_id',
      'date',
      'time',
      'odometer',
      'driver_id',
      'notes',
      'attachments',
      'created_at',
    ],
    hasId: true,
    refs: [
      { column: 'vehicle_id', table: 'vehicles' },
      { column: 'driver_id', table: 'drivers', soft: true },
    ],
    mergeKeys: ['vehicle_id', 'date', 'time', 'odometer'],
  },
  {
    name: 'fuel_logs',
    // Includes the three Fuel Release N repair columns. They are optional on
    // import: a v1 file written before that release simply omits them.
    columns: [
      'attachments',
      'id',
      'vehicle_id',
      'date',
      'time',
      'odometer',
      'fuel_type',
      'liters',
      'cost',
      'price_per_liter',
      'full_tank',
      'station',
      'notes',
      'charging_kwh',
      'charging_speed_kw',
      'charging_duration_min',
      'charging_type',
      'charging_station',
      'charging_network',
      'charging_cost_per_kwh',
      'charging_location',
      'battery_capacity_kwh',
      'created_at',
      'fill_unit_at_write',
      'conversion_version',
      'updated_at',
    ],
    hasId: true,
    refs: [{ column: 'vehicle_id', table: 'vehicles' }],
    mergeKeys: ['vehicle_id', 'date', 'time', 'odometer', 'liters', 'cost'],
  },
  {
    // Before incomes: incomes.route_id references routes.
    name: 'routes',
    columns: [
      'id',
      'vehicle_id',
      'route_type',
      'origin_place_id',
      'start_date',
      'start_time',
      'start_odometer',
      'dest_place_id',
      'end_date',
      'end_time',
      'end_odometer',
      'distance',
      'total',
      'cargo_type',
      'contractor',
      'unit',
      'amount',
      'weight',
      'volume',
      'freight_value',
      'installments',
      'driver_id',
      'income',
      'driver_pay',
      'reason',
      'notes',
      'attachments',
      'created_at',
    ],
    hasId: true,
    refs: [
      { column: 'vehicle_id', table: 'vehicles' },
      { column: 'driver_id', table: 'drivers', soft: true },
      { column: 'origin_place_id', table: 'data_lists', soft: true },
      { column: 'dest_place_id', table: 'data_lists', soft: true },
    ],
    mergeKeys: ['vehicle_id', 'start_date', 'start_time', 'distance'],
  },
  {
    name: 'expenses',
    columns: [
      'id',
      'vehicle_id',
      'date',
      'time',
      'title',
      'category',
      'description',
      'amount',
      'discount',
      'odometer',
      'location_id',
      'driver_id',
      'payment_method',
      'notes',
      'attachments',
      'created_at',
    ],
    hasId: true,
    refs: [
      { column: 'vehicle_id', table: 'vehicles' },
      { column: 'driver_id', table: 'drivers', soft: true },
      { column: 'location_id', table: 'data_lists', soft: true },
    ],
    mergeKeys: ['vehicle_id', 'date', 'time', 'amount', 'category'],
  },
  {
    // Child of expenses. Without it a restored expense loses its category
    // split and SUM(items) == amount + discount no longer holds.
    name: 'expense_items',
    columns: ['id', 'expense_id', 'category', 'amount'],
    hasId: true,
    refs: [{ column: 'expense_id', table: 'expenses' }],
    mergeKeys: ['expense_id', 'category'],
  },
  {
    name: 'maintenance_records',
    columns: [
      'id',
      'vehicle_id',
      'date',
      'time',
      'title',
      'type',
      'service_type',
      'description',
      'cost',
      'parts_cost',
      'labor_cost',
      'total_cost',
      'discount',
      'odometer',
      'location_id',
      'driver_id',
      'payment_method',
      'notes',
      'attachments',
      'created_at',
    ],
    hasId: true,
    refs: [
      { column: 'vehicle_id', table: 'vehicles' },
      { column: 'driver_id', table: 'drivers', soft: true },
      { column: 'location_id', table: 'data_lists', soft: true },
    ],
    mergeKeys: ['vehicle_id', 'date', 'time', 'title'],
  },
  {
    name: 'maintenance_items',
    columns: ['id', 'maintenance_id', 'service_type', 'amount'],
    hasId: true,
    refs: [{ column: 'maintenance_id', table: 'maintenance_records' }],
    mergeKeys: ['maintenance_id', 'service_type'],
  },
  {
    // Added with the Smart Maintenance Schedules module. Optional: a backup
    // from the release before that module simply has no schedule rows.
    // FK-safe placement is satisfied by appearing after `vehicles`.
    name: 'maintenance_schedules',
    columns: [
      'id',
      'vehicle_id',
      'name',
      'category',
      'distance_interval',
      'time_interval_days',
      'last_distance',
      'last_service_date',
      'next_due_distance',
      'next_due_date',
      'status',
      'notes',
      'created_at',
      'updated_at',
    ],
    hasId: true,
    refs: [{ column: 'vehicle_id', table: 'vehicles' }],
    mergeKeys: ['vehicle_id', 'name'],
    optional: true,
  },
  {
    // Added with the Insurance module, same backward-compat rule as above.
    name: 'insurance_policies',
    columns: [
      'id',
      'vehicle_id',
      'provider',
      'policy_number',
      'policy_type',
      'premium',
      'currency',
      'deductible',
      'coverage_amount',
      'start_date',
      'end_date',
      'status',
      'notes',
      'attachments',
      'created_at',
      'updated_at',
    ],
    hasId: true,
    refs: [{ column: 'vehicle_id', table: 'vehicles' }],
    mergeKeys: ['vehicle_id', 'provider', 'policy_number', 'start_date'],
    optional: true,
  },
  {
    name: 'incomes',
    columns: [
      'attachments',
      'id',
      'vehicle_id',
      'date',
      'time',
      'source',
      'description',
      'amount',
      'route_id',
      'driver_id',
      'odometer',
      'payment_method',
      'notes',
      'created_at',
    ],
    hasId: true,
    refs: [
      { column: 'vehicle_id', table: 'vehicles' },
      { column: 'route_id', table: 'routes', soft: true },
      { column: 'driver_id', table: 'drivers', soft: true },
    ],
    mergeKeys: ['vehicle_id', 'date', 'time', 'amount', 'source'],
  },
  {
    name: 'reminders',
    columns: [
      'attachments',
      'id',
      'vehicle_id',
      'title',
      'description',
      'kind',
      'category',
      'due_date',
      'due_odometer',
      'time',
      'frequency_type',
      'frequency_value',
      'period_unit',
      'period_value',
      'repeat_count',
      'completed_count',
      'status',
      'notified',
      'last_completed_at',
      'created_at',
      'updated_at',
    ],
    hasId: true,
    refs: [{ column: 'vehicle_id', table: 'vehicles' }],
    mergeKeys: ['vehicle_id', 'title', 'due_date'],
  },
  {
    name: 'safety_check_plans',
    columns: [
      'id',
      'vehicle_id',
      'kind',
      'log_interval',
      'day_interval',
      'last_checked_at',
      'log_cursor',
      'reminder_id',
      'enabled',
      'created_at',
      'updated_at',
    ],
    hasId: true,
    optional: true,
    refs: [
      { column: 'vehicle_id', table: 'vehicles' },
      { column: 'reminder_id', table: 'reminders', soft: true },
    ],
    mergeKeys: ['vehicle_id', 'kind'],
  },
  {
    name: 'checklist_runs',
    columns: [
      'attachments',
      'id',
      'vehicle_id',
      'template_id',
      'date',
      'time',
      'notes',
      'created_at',
    ],
    hasId: true,
    refs: [
      { column: 'vehicle_id', table: 'vehicles' },
      // ON DELETE SET NULL upstream; a run may legitimately outlive its template.
      { column: 'template_id', table: 'checklist_templates', soft: true },
    ],
    mergeKeys: ['vehicle_id', 'date', 'time', 'template_id'],
  },
  {
    name: 'checklist_run_items',
    columns: ['id', 'run_id', 'label', 'checked', 'position'],
    hasId: true,
    refs: [{ column: 'run_id', table: 'checklist_runs' }],
    mergeKeys: ['run_id', 'label', 'position'],
  },
];

/**
 * Tables a payload MUST contain. `scan_jobs` is intentionally excluded: it holds
 * no user data (the table has had zero readers since it was introduced) and its
 * `vehicle_id` is ON DELETE SET NULL, so restoring it would resurrect stale job
 * rows pointing at vehicles that may not exist.
 *
 * Optional tables (see `TableSpec.optional`) are deliberately NOT in this set:
 * they are validated and imported when present, and treated as empty when a
 * backup predates them.
 */
export const REQUIRED_TABLES = BACKUP_TABLES.filter((t) => !t.optional).map(
  (t) => t.name,
);

export const SPEC_BY_NAME: Record<string, TableSpec> = Object.fromEntries(
  BACKUP_TABLES.map((t) => [t.name, t]),
);

/** Every table referenced by a soft ref must exist even though no FK demands it. */
export const REFERENCED_TABLES: string[] = Array.from(
  new Set(BACKUP_TABLES.flatMap((t) => t.refs.map((r) => r.table))),
);

export const SALT_LENGTH = SALT_BYTES;
export const IV_LENGTH = IV_BYTES;
