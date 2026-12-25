// Port of legacy-rn/src/backup/tables.ts: every table that holds user
// data, in FOREIGN-KEY-SAFE ORDER (a table never comes before one it
// references). Column lists are pinned so a later ALTER TABLE cannot change
// a backup's shape. Soft references have no declared FOREIGN KEY: the app
// can leave them dangling, so validation only warns about them.
//
// Keep this list identical to legacy's while both apps ship: it IS the file
// format. test/data/backup/tables_test.dart checks it against the schema.

class TableRef {
  const TableRef(this.column, this.table, {this.soft = false});

  /// Column on this table.
  final String column;

  /// Table it points at.
  final String table;
  final bool soft;
}

class TableSpec {
  const TableSpec({
    required this.name,
    required this.columns,
    required this.hasId,
    required this.refs,
    required this.mergeKeys,
    this.optional = false,
  });

  final String name;

  /// Exported and imported by these names only.
  final List<String> columns;

  /// Has a single-column INTEGER `id` to remap on merge.
  final bool hasId;
  final List<TableRef> refs;

  /// Natural key merge uses to decide "this record already exists". Merge
  /// never overwrites: a duplicate is skipped.
  final List<String> mergeKeys;

  /// Added after formatVersion 1 first shipped: a file without it is
  /// accepted with a warning and imported as empty.
  final bool optional;
}

const backupTables = <TableSpec>[
  TableSpec(
    name: 'app_settings',
    columns: ['key', 'value', 'updated_at'],
    hasId: false,
    refs: [],
    mergeKeys: ['key'],
  ),
  TableSpec(
    name: 'data_lists',
    columns: ['id', 'category', 'name', 'created_at'],
    hasId: true,
    refs: [],
    mergeKeys: ['category', 'name'],
  ),
  TableSpec(
    name: 'users',
    columns: ['id', 'name', 'role', 'pin', 'is_active', 'created_at'],
    hasId: true,
    refs: [],
    mergeKeys: ['name', 'role'],
  ),
  TableSpec(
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
  ),
  TableSpec(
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
    refs: [TableRef('driver_id', 'drivers', soft: true)],
    mergeKeys: ['name', 'make', 'model', 'vin'],
  ),
  TableSpec(
    name: 'vehicle_drivers',
    columns: ['vehicle_id', 'driver_id'],
    hasId: false,
    refs: [
      TableRef('vehicle_id', 'vehicles'),
      TableRef('driver_id', 'drivers'),
    ],
    mergeKeys: ['vehicle_id', 'driver_id'],
  ),
  TableSpec(
    name: 'checklist_templates',
    columns: ['id', 'name', 'created_at'],
    hasId: true,
    refs: [],
    mergeKeys: ['name'],
  ),
  TableSpec(
    name: 'checklist_template_items',
    columns: ['id', 'template_id', 'label', 'position'],
    hasId: true,
    refs: [TableRef('template_id', 'checklist_templates')],
    mergeKeys: ['template_id', 'label', 'position'],
  ),
  TableSpec(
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
      TableRef('vehicle_id', 'vehicles'),
      TableRef('driver_id', 'drivers', soft: true),
    ],
    mergeKeys: ['vehicle_id', 'date', 'time', 'odometer'],
  ),
  TableSpec(
    name: 'fuel_logs',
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
    refs: [TableRef('vehicle_id', 'vehicles')],
    mergeKeys: ['vehicle_id', 'date', 'time', 'odometer', 'liters', 'cost'],
  ),
  TableSpec(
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
      TableRef('vehicle_id', 'vehicles'),
      TableRef('driver_id', 'drivers', soft: true),
      TableRef('origin_place_id', 'data_lists', soft: true),
      TableRef('dest_place_id', 'data_lists', soft: true),
    ],
    mergeKeys: ['vehicle_id', 'start_date', 'start_time', 'distance'],
  ),
  TableSpec(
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
      TableRef('vehicle_id', 'vehicles'),
      TableRef('driver_id', 'drivers', soft: true),
      TableRef('location_id', 'data_lists', soft: true),
    ],
    mergeKeys: ['vehicle_id', 'date', 'time', 'amount', 'category'],
  ),
  TableSpec(
    name: 'expense_items',
    columns: ['id', 'expense_id', 'category', 'amount'],
    hasId: true,
    refs: [TableRef('expense_id', 'expenses')],
    mergeKeys: ['expense_id', 'category'],
  ),
  TableSpec(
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
      TableRef('vehicle_id', 'vehicles'),
      TableRef('driver_id', 'drivers', soft: true),
      TableRef('location_id', 'data_lists', soft: true),
    ],
    mergeKeys: ['vehicle_id', 'date', 'time', 'title'],
  ),
  TableSpec(
    name: 'maintenance_items',
    columns: ['id', 'maintenance_id', 'service_type', 'amount'],
    hasId: true,
    refs: [TableRef('maintenance_id', 'maintenance_records')],
    mergeKeys: ['maintenance_id', 'service_type'],
  ),
  TableSpec(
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
    refs: [TableRef('vehicle_id', 'vehicles')],
    mergeKeys: ['vehicle_id', 'name'],
    optional: true,
  ),
  TableSpec(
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
    refs: [TableRef('vehicle_id', 'vehicles')],
    mergeKeys: ['vehicle_id', 'provider', 'policy_number', 'start_date'],
    optional: true,
  ),
  TableSpec(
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
      TableRef('vehicle_id', 'vehicles'),
      TableRef('route_id', 'routes', soft: true),
      TableRef('driver_id', 'drivers', soft: true),
    ],
    mergeKeys: ['vehicle_id', 'date', 'time', 'amount', 'source'],
  ),
  TableSpec(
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
    refs: [TableRef('vehicle_id', 'vehicles')],
    mergeKeys: ['vehicle_id', 'title', 'due_date'],
  ),
  TableSpec(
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
    refs: [
      TableRef('vehicle_id', 'vehicles'),
      TableRef('reminder_id', 'reminders', soft: true),
    ],
    mergeKeys: ['vehicle_id', 'kind'],
    optional: true,
  ),
  TableSpec(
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
      TableRef('vehicle_id', 'vehicles'),
      TableRef('template_id', 'checklist_templates', soft: true),
    ],
    mergeKeys: ['vehicle_id', 'date', 'time', 'template_id'],
  ),
  TableSpec(
    name: 'checklist_run_items',
    columns: ['id', 'run_id', 'label', 'checked', 'position'],
    hasId: true,
    refs: [TableRef('run_id', 'checklist_runs')],
    mergeKeys: ['run_id', 'label', 'position'],
  ),
];

/// Tables a payload MUST contain. `scan_jobs` holds no user data and is
/// never backed up; optional tables may be absent.
final requiredTables = [
  for (final t in backupTables)
    if (!t.optional) t.name,
];

final specByName = {for (final t in backupTables) t.name: t};
