import type { SQLiteDatabase } from 'expo-sqlite';

import { ensureDriversSeededFromLists } from '@/db/drivers';
import { ensureListSeeded } from '@/db/lists';
import { ensureDefaultOwner } from '@/db/users';

export const DATABASE_NAME = 'vehico.db';

const MIGRATIONS = `
  CREATE TABLE IF NOT EXISTS vehicles (
    id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    name TEXT,
    make TEXT NOT NULL,
    model TEXT NOT NULL,
    year INTEGER,
    license_plate TEXT,
    vehicle_type TEXT NOT NULL DEFAULT 'Car',
    fuel_type TEXT,
    photo_uri TEXT,
    vin TEXT,
    is_plugin INTEGER NOT NULL DEFAULT 0,
    has_adblue INTEGER NOT NULL DEFAULT 0,
    odometer INTEGER NOT NULL DEFAULT 0,
    odometer_unit TEXT NOT NULL DEFAULT 'km',
    driver_id INTEGER,
    is_active INTEGER NOT NULL DEFAULT 1,
    notes TEXT,
    created_at TEXT NOT NULL DEFAULT (datetime('now')),
    updated_at TEXT NOT NULL DEFAULT (datetime('now'))
  );

  CREATE TABLE IF NOT EXISTS fuel_logs (
    id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    vehicle_id INTEGER NOT NULL REFERENCES vehicles (id) ON DELETE CASCADE,
    date TEXT NOT NULL DEFAULT (date('now')),
    time TEXT,
    odometer INTEGER,
    fuel_type TEXT,
    liters REAL NOT NULL,
    cost REAL NOT NULL,
    price_per_liter REAL,
    full_tank INTEGER NOT NULL DEFAULT 0,
    station TEXT,
    notes TEXT,
    charging_kwh REAL,
    charging_speed_kw REAL,
    charging_duration_min INTEGER,
    charging_type TEXT,
    charging_station TEXT,
    charging_network TEXT,
    charging_cost_per_kwh REAL,
    charging_location TEXT,
    battery_capacity_kwh REAL,
    created_at TEXT NOT NULL DEFAULT (datetime('now'))
  );

  CREATE TABLE IF NOT EXISTS expenses (
    id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    vehicle_id INTEGER NOT NULL REFERENCES vehicles (id) ON DELETE CASCADE,
    date TEXT NOT NULL DEFAULT (date('now')),
    time TEXT,
    title TEXT,
    category TEXT NOT NULL,
    description TEXT,
    amount REAL NOT NULL,
    discount REAL NOT NULL DEFAULT 0,
    odometer INTEGER,
    location_id INTEGER,
    driver_id INTEGER,
    payment_method TEXT,
    notes TEXT,
    attachments TEXT,
    created_at TEXT NOT NULL DEFAULT (datetime('now'))
  );

  CREATE TABLE IF NOT EXISTS maintenance_records (
    id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    vehicle_id INTEGER NOT NULL REFERENCES vehicles (id) ON DELETE CASCADE,
    date TEXT NOT NULL DEFAULT (date('now')),
    time TEXT,
    title TEXT,
    type TEXT NOT NULL DEFAULT 'other',
    service_type TEXT,
    description TEXT,
    cost REAL NOT NULL DEFAULT 0,
    parts_cost REAL NOT NULL DEFAULT 0,
    labor_cost REAL NOT NULL DEFAULT 0,
    total_cost REAL NOT NULL DEFAULT 0,
    discount REAL NOT NULL DEFAULT 0,
    odometer INTEGER,
    location_id INTEGER,
    driver_id INTEGER,
    payment_method TEXT,
    notes TEXT,
    attachments TEXT,
    created_at TEXT NOT NULL DEFAULT (datetime('now'))
  );

  CREATE TABLE IF NOT EXISTS users (
    id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    name TEXT NOT NULL,
    role TEXT NOT NULL DEFAULT 'owner',
    pin TEXT,
    is_active INTEGER NOT NULL DEFAULT 1,
    created_at TEXT NOT NULL DEFAULT (datetime('now'))
  );

  CREATE TABLE IF NOT EXISTS drivers (
    id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    name TEXT NOT NULL,
    phone TEXT,
    email TEXT,
    license_number TEXT,
    license_class TEXT,
    license_expiry TEXT,
    notes TEXT,
    is_active INTEGER NOT NULL DEFAULT 1,
    created_at TEXT NOT NULL DEFAULT (datetime('now')),
    updated_at TEXT NOT NULL DEFAULT (datetime('now'))
  );

  -- A vehicle can be shared by several drivers (shifts, crews), so the
  -- many-to-many link lives in its own table. The vehicles.driver_id column
  -- is kept as the primary/first driver for older records and simple lists.
  CREATE TABLE IF NOT EXISTS vehicle_drivers (
    vehicle_id INTEGER NOT NULL REFERENCES vehicles (id) ON DELETE CASCADE,
    driver_id INTEGER NOT NULL REFERENCES drivers (id) ON DELETE CASCADE,
    PRIMARY KEY (vehicle_id, driver_id)
  );

  CREATE TABLE IF NOT EXISTS incomes (    id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    vehicle_id INTEGER NOT NULL REFERENCES vehicles (id) ON DELETE CASCADE,
    date TEXT NOT NULL DEFAULT (date('now')),
    time TEXT,
    source TEXT NOT NULL DEFAULT 'Other',
    description TEXT,
    amount REAL NOT NULL DEFAULT 0,
    route_id INTEGER,
    driver_id INTEGER,
    odometer INTEGER,
    payment_method TEXT,
    notes TEXT,
    created_at TEXT NOT NULL DEFAULT (datetime('now'))
  );

  CREATE TABLE IF NOT EXISTS reminders (
    id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    vehicle_id INTEGER NOT NULL REFERENCES vehicles (id) ON DELETE CASCADE,
    title TEXT NOT NULL,
    description TEXT,
    kind TEXT,
    category TEXT,
    due_date TEXT,
    due_odometer INTEGER,
    time TEXT,
    frequency_type TEXT,
    frequency_value INTEGER,
    period_unit TEXT,
    period_value REAL,
    repeat_count INTEGER,
    completed_count INTEGER NOT NULL DEFAULT 0,
    status TEXT NOT NULL DEFAULT 'pending',
    notified INTEGER NOT NULL DEFAULT 0,
    last_completed_at TEXT,
    created_at TEXT NOT NULL DEFAULT (datetime('now')),
    updated_at TEXT NOT NULL DEFAULT (datetime('now'))
  );

  CREATE TABLE IF NOT EXISTS scan_jobs (
    id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    vehicle_id INTEGER REFERENCES vehicles (id) ON DELETE SET NULL,
    job_type TEXT NOT NULL,
    status TEXT NOT NULL DEFAULT 'pending',
    payload TEXT,
    result TEXT,
    started_at TEXT,
    finished_at TEXT,
    created_at TEXT NOT NULL DEFAULT (datetime('now')),
    updated_at TEXT NOT NULL DEFAULT (datetime('now'))
  );

  CREATE TABLE IF NOT EXISTS app_settings (
    key TEXT PRIMARY KEY NOT NULL,
    value TEXT NOT NULL,
    updated_at TEXT NOT NULL DEFAULT (datetime('now'))
  );

  CREATE TABLE IF NOT EXISTS data_lists (
    id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    category TEXT NOT NULL,
    name TEXT NOT NULL,
    created_at TEXT NOT NULL DEFAULT (datetime('now')),
    UNIQUE (category, name)
  );

  CREATE TABLE IF NOT EXISTS expense_items (
    id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    expense_id INTEGER NOT NULL REFERENCES expenses (id) ON DELETE CASCADE,
    category TEXT NOT NULL,
    amount REAL NOT NULL DEFAULT 0,
    UNIQUE (expense_id, category)
  );

  CREATE TABLE IF NOT EXISTS readings (
    id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    vehicle_id INTEGER NOT NULL REFERENCES vehicles (id) ON DELETE CASCADE,
    date TEXT NOT NULL DEFAULT (date('now')),
    time TEXT,
    odometer INTEGER NOT NULL,
    driver_id INTEGER,
    notes TEXT,
    attachments TEXT,
    created_at TEXT NOT NULL DEFAULT (datetime('now'))
  );

  CREATE TABLE IF NOT EXISTS routes (
    id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    vehicle_id INTEGER NOT NULL REFERENCES vehicles (id) ON DELETE CASCADE,
    route_type TEXT NOT NULL DEFAULT 'trip',
    origin_place_id INTEGER,
    start_date TEXT,
    start_time TEXT,
    start_odometer REAL,
    dest_place_id INTEGER,
    end_date TEXT,
    end_time TEXT,
    end_odometer REAL,
    distance REAL NOT NULL DEFAULT 0,
    total REAL NOT NULL DEFAULT 0,
    cargo_type TEXT,
    contractor TEXT,
    unit TEXT,
    amount REAL NOT NULL DEFAULT 0,
    weight REAL,
    volume REAL,
    freight_value REAL NOT NULL DEFAULT 0,
    installments INTEGER,
    driver_id INTEGER,
    income REAL NOT NULL DEFAULT 0,
    driver_pay REAL NOT NULL DEFAULT 0,
    reason TEXT,
    notes TEXT,
    attachments TEXT,
    created_at TEXT NOT NULL DEFAULT (datetime('now'))
  );

CREATE TABLE IF NOT EXISTS maintenance_items (
    id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    maintenance_id INTEGER NOT NULL REFERENCES maintenance_records (id) ON DELETE CASCADE,
    service_type TEXT NOT NULL,
    amount REAL NOT NULL DEFAULT 0,
    UNIQUE (maintenance_id, service_type)
  );

  CREATE TABLE IF NOT EXISTS checklist_templates (
    id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    name TEXT NOT NULL,
    created_at TEXT NOT NULL DEFAULT (datetime('now'))
  );

  CREATE TABLE IF NOT EXISTS checklist_template_items (
    id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    template_id INTEGER NOT NULL REFERENCES checklist_templates (id) ON DELETE CASCADE,
    label TEXT NOT NULL,
    position INTEGER NOT NULL DEFAULT 0
  );

  CREATE TABLE IF NOT EXISTS checklist_runs (
    id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    vehicle_id INTEGER NOT NULL REFERENCES vehicles (id) ON DELETE CASCADE,
    template_id INTEGER REFERENCES checklist_templates (id) ON DELETE SET NULL,
    date TEXT NOT NULL DEFAULT (date('now')),
    time TEXT,
    notes TEXT,
    created_at TEXT NOT NULL DEFAULT (datetime('now'))
  );

  CREATE TABLE IF NOT EXISTS checklist_run_items (
    id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    run_id INTEGER NOT NULL REFERENCES checklist_runs (id) ON DELETE CASCADE,
    label TEXT NOT NULL,
    checked INTEGER NOT NULL DEFAULT 0,
    position INTEGER NOT NULL DEFAULT 0
  );

CREATE INDEX IF NOT EXISTS idx_fuel_logs_vehicle_id ON fuel_logs (vehicle_id);
CREATE INDEX IF NOT EXISTS idx_expenses_vehicle_id ON expenses (vehicle_id);
CREATE INDEX IF NOT EXISTS idx_maintenance_records_vehicle_id ON maintenance_records (vehicle_id);
CREATE INDEX IF NOT EXISTS idx_reminders_vehicle_id ON reminders (vehicle_id);
CREATE INDEX IF NOT EXISTS idx_scan_jobs_vehicle_id ON scan_jobs (vehicle_id);
CREATE INDEX IF NOT EXISTS idx_expense_items_expense_id ON expense_items (expense_id);
CREATE INDEX IF NOT EXISTS idx_maintenance_items_maintenance_id ON maintenance_items (maintenance_id);
CREATE INDEX IF NOT EXISTS idx_readings_vehicle_id ON readings (vehicle_id);
CREATE INDEX IF NOT EXISTS idx_incomes_vehicle_id ON incomes (vehicle_id);
CREATE INDEX IF NOT EXISTS idx_routes_vehicle_id ON routes (vehicle_id);
CREATE INDEX IF NOT EXISTS idx_checklist_runs_vehicle_id ON checklist_runs (vehicle_id);

  -- Insurance & policy tracking.
  -- A first-class vehicle entity, deliberately NOT an expense or reminder:
  -- it has its own lifecycle (renewal history), documents and reporting, and
  -- folding it into the expenses table would make every cost figure ambiguous.
  CREATE TABLE IF NOT EXISTS insurance_policies (
    id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    vehicle_id INTEGER NOT NULL REFERENCES vehicles (id) ON DELETE CASCADE,
    provider TEXT NOT NULL,
    policy_number TEXT,
    policy_type TEXT NOT NULL DEFAULT 'Comprehensive',
    premium REAL NOT NULL DEFAULT 0,
    currency TEXT,
    deductible REAL,
    coverage_amount REAL,
    start_date TEXT NOT NULL,
    end_date TEXT,
    -- 'active' | 'expired' | 'cancelled' | 'pending'
    status TEXT NOT NULL DEFAULT 'active',
    notes TEXT,
    attachments TEXT,
    created_at TEXT NOT NULL DEFAULT (datetime('now')),
    updated_at TEXT NOT NULL DEFAULT (datetime('now'))
  );

  CREATE INDEX IF NOT EXISTS idx_insurance_policies_vehicle_id
    ON insurance_policies (vehicle_id);
  CREATE INDEX IF NOT EXISTS idx_insurance_policies_end_date
    ON insurance_policies (end_date);

  -- Smart maintenance schedules: recurring service plans evaluated on
  -- odometer, date, or whichever comes first. Deliberately separate from
  -- reminders: a schedule is the recurring PLAN, a reminder is the generated
  -- due-soon instance the notification system already understands.
  CREATE TABLE IF NOT EXISTS reminder_templates (
    id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    name TEXT NOT NULL,
    kind TEXT NOT NULL DEFAULT 'maintenance',
    category TEXT,
    description TEXT,
    due_mode TEXT NOT NULL DEFAULT 'odometer',
    due_odometer INTEGER,
    time TEXT,
    frequency_type TEXT,
    frequency_value INTEGER,
    period_unit TEXT,
    period_value REAL,
    repeat_count INTEGER,
    is_default INTEGER NOT NULL DEFAULT 0,
    created_at TEXT NOT NULL DEFAULT (datetime('now')),
    updated_at TEXT NOT NULL DEFAULT (datetime('now'))
  );

  CREATE TABLE IF NOT EXISTS maintenance_schedules (
    id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    vehicle_id INTEGER NOT NULL REFERENCES vehicles (id) ON DELETE CASCADE,
    name TEXT NOT NULL,
    category TEXT NOT NULL DEFAULT 'Other',
    -- NULL on either interval disables that half of the trigger; both NULL
    -- would be a schedule that can never come due, so it is rejected in the
    -- repository rather than by the schema.
    distance_interval INTEGER,
    time_interval_days INTEGER,
    last_distance INTEGER,
    last_service_date TEXT,
    next_due_distance INTEGER,
    next_due_date TEXT,
    -- Last computed status. Reads always re-derive it, so a stale stored value
    -- can never misreport a service as NORMAL.
    status TEXT NOT NULL DEFAULT 'normal',
    notes TEXT,
    created_at TEXT NOT NULL DEFAULT (datetime('now')),
    updated_at TEXT NOT NULL DEFAULT (datetime('now'))
  );

  CREATE INDEX IF NOT EXISTS idx_maintenance_schedules_vehicle_id
    ON maintenance_schedules (vehicle_id);
  CREATE TABLE IF NOT EXISTS log_validation_acknowledgements (
    id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    vehicle_id INTEGER NOT NULL REFERENCES vehicles(id) ON DELETE CASCADE,
    kind TEXT NOT NULL,
    record_id INTEGER,
    draft_json TEXT NOT NULL,
    warnings_json TEXT NOT NULL,
    acknowledged_at TEXT NOT NULL DEFAULT (datetime('now'))
  );
  CREATE TABLE IF NOT EXISTS safety_check_plans (
    id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    vehicle_id INTEGER NOT NULL REFERENCES vehicles(id) ON DELETE CASCADE,
    kind TEXT NOT NULL,
    log_interval INTEGER NOT NULL,
    day_interval INTEGER NOT NULL,
    last_checked_at TEXT NOT NULL,
    log_cursor TEXT NOT NULL,
    reminder_id INTEGER REFERENCES reminders(id) ON DELETE SET NULL,
    enabled INTEGER NOT NULL DEFAULT 1,
    created_at TEXT NOT NULL DEFAULT (datetime('now')),
    updated_at TEXT NOT NULL DEFAULT (datetime('now')),
    UNIQUE(vehicle_id, kind)
  );
`;

export async function initializeDatabase(db: SQLiteDatabase): Promise<void> {
  // These pragmas must run outside the transaction (foreign_keys is otherwise
  // ignored, and journal_mode cannot change inside a transaction).
  await db.execAsync('PRAGMA busy_timeout = 3000;');
  await db.execAsync('PRAGMA journal_mode = WAL;');
  await db.execAsync('PRAGMA foreign_keys = ON;');
  await db.withTransactionAsync(async () => {
    await migrateDatabase(db);
  });
}

async function migrateDatabase(db: SQLiteDatabase): Promise<void> {
  await db.execAsync(MIGRATIONS);
  for (const table of ['fuel_logs', 'incomes', 'reminders', 'checklist_runs']) {
    await migrateTableColumns(db, table, [
      {
        column: 'attachments',
        sql: `ALTER TABLE ${table} ADD COLUMN attachments TEXT`,
      },
    ]);
  }
  await migrateTableColumns(db, 'vehicles', [
    { column: 'name', sql: 'ALTER TABLE vehicles ADD COLUMN name TEXT' },
    {
      column: 'fuel_type',
      sql: 'ALTER TABLE vehicles ADD COLUMN fuel_type TEXT',
    },
    {
      column: 'photo_uri',
      sql: 'ALTER TABLE vehicles ADD COLUMN photo_uri TEXT',
    },
    {
      column: 'has_adblue',
      sql: 'ALTER TABLE vehicles ADD COLUMN has_adblue INTEGER NOT NULL DEFAULT 0',
    },
    {
      column: 'is_plugin',
      sql: 'ALTER TABLE vehicles ADD COLUMN is_plugin INTEGER NOT NULL DEFAULT 0',
    },
    {
      column: 'odometer_unit',
      sql: "ALTER TABLE vehicles ADD COLUMN odometer_unit TEXT NOT NULL DEFAULT 'km'",
    },
    {
      column: 'vehicle_type',
      sql: "ALTER TABLE vehicles ADD COLUMN vehicle_type TEXT NOT NULL DEFAULT 'Car'",
    },
    {
      column: 'driver_id',
      sql: 'ALTER TABLE vehicles ADD COLUMN driver_id INTEGER',
    },
    {
      column: 'is_active',
      sql: 'ALTER TABLE vehicles ADD COLUMN is_active INTEGER NOT NULL DEFAULT 1',
    },
  ]);
  await migrateTableColumns(db, 'fuel_logs', [
    {
      column: 'fuel_type',
      sql: 'ALTER TABLE fuel_logs ADD COLUMN fuel_type TEXT',
    },
    {
      column: 'time',
      sql: 'ALTER TABLE fuel_logs ADD COLUMN time TEXT',
    },
    {
      column: 'charging_kwh',
      sql: 'ALTER TABLE fuel_logs ADD COLUMN charging_kwh REAL',
    },
    {
      column: 'charging_speed_kw',
      sql: 'ALTER TABLE fuel_logs ADD COLUMN charging_speed_kw REAL',
    },
    {
      column: 'charging_duration_min',
      sql: 'ALTER TABLE fuel_logs ADD COLUMN charging_duration_min INTEGER',
    },
    {
      column: 'charging_type',
      sql: 'ALTER TABLE fuel_logs ADD COLUMN charging_type TEXT',
    },
    {
      column: 'charging_station',
      sql: 'ALTER TABLE fuel_logs ADD COLUMN charging_station TEXT',
    },
    {
      column: 'charging_network',
      sql: 'ALTER TABLE fuel_logs ADD COLUMN charging_network TEXT',
    },
    {
      column: 'charging_cost_per_kwh',
      sql: 'ALTER TABLE fuel_logs ADD COLUMN charging_cost_per_kwh REAL',
    },
    {
      column: 'charging_location',
      sql: 'ALTER TABLE fuel_logs ADD COLUMN charging_location TEXT',
    },
    {
      column: 'battery_capacity_kwh',
      sql: 'ALTER TABLE fuel_logs ADD COLUMN battery_capacity_kwh REAL',
    },
    // Repair metadata. Nullable with NO DEFAULT on purpose:
    // SQLite applies a constant DEFAULT to EXISTING rows during ADD COLUMN, so
    // `DEFAULT 1` would stamp every legacy (possibly corrupt) row as written by
    // the fixed conversion regime and the repair tool would skip them all.
    // NULL must keep meaning "written before this column existed".
    // `FILL_FACTORS` may only change together with a conversion_version bump.
    {
      column: 'fill_unit_at_write',
      sql: 'ALTER TABLE fuel_logs ADD COLUMN fill_unit_at_write TEXT',
    },
    {
      column: 'conversion_version',
      sql: 'ALTER TABLE fuel_logs ADD COLUMN conversion_version INTEGER',
    },
    // No backfill to created_at: a legacy row that WAS edited would then look
    // never-edited, and the repair would over-correct a compounded row.
    {
      column: 'updated_at',
      sql: 'ALTER TABLE fuel_logs ADD COLUMN updated_at TEXT',
    },
  ]);
  await migrateTableColumns(db, 'maintenance_records', [
    {
      column: 'service_type',
      sql: 'ALTER TABLE maintenance_records ADD COLUMN service_type TEXT',
    },
    {
      column: 'parts_cost',
      sql: 'ALTER TABLE maintenance_records ADD COLUMN parts_cost REAL NOT NULL DEFAULT 0',
    },
    {
      column: 'labor_cost',
      sql: 'ALTER TABLE maintenance_records ADD COLUMN labor_cost REAL NOT NULL DEFAULT 0',
    },
    {
      column: 'total_cost',
      sql: 'ALTER TABLE maintenance_records ADD COLUMN total_cost REAL NOT NULL DEFAULT 0',
    },
    {
      column: 'time',
      sql: 'ALTER TABLE maintenance_records ADD COLUMN time TEXT',
    },
    {
      column: 'title',
      sql: 'ALTER TABLE maintenance_records ADD COLUMN title TEXT',
    },
    {
      column: 'discount',
      sql: 'ALTER TABLE maintenance_records ADD COLUMN discount REAL NOT NULL DEFAULT 0',
    },
    {
      column: 'location_id',
      sql: 'ALTER TABLE maintenance_records ADD COLUMN location_id INTEGER',
    },
    {
      column: 'driver_id',
      sql: 'ALTER TABLE maintenance_records ADD COLUMN driver_id INTEGER',
    },
    {
      column: 'payment_method',
      sql: 'ALTER TABLE maintenance_records ADD COLUMN payment_method TEXT',
    },
    {
      column: 'attachments',
      sql: 'ALTER TABLE maintenance_records ADD COLUMN attachments TEXT',
    },
  ]);
  await migrateTableColumns(db, 'routes', [
    {
      column: 'income',
      sql: 'ALTER TABLE routes ADD COLUMN income REAL NOT NULL DEFAULT 0',
    },
    {
      column: 'driver_pay',
      sql: 'ALTER TABLE routes ADD COLUMN driver_pay REAL NOT NULL DEFAULT 0',
    },
  ]);
  await migrateTableColumns(db, 'reminders', [
    {
      column: 'notified',
      sql: 'ALTER TABLE reminders ADD COLUMN notified INTEGER NOT NULL DEFAULT 0',
    },
    {
      column: 'last_completed_at',
      sql: 'ALTER TABLE reminders ADD COLUMN last_completed_at TEXT',
    },
    {
      column: 'kind',
      sql: 'ALTER TABLE reminders ADD COLUMN kind TEXT',
    },
    {
      column: 'category',
      sql: 'ALTER TABLE reminders ADD COLUMN category TEXT',
    },
    {
      column: 'time',
      sql: 'ALTER TABLE reminders ADD COLUMN time TEXT',
    },
    {
      column: 'period_unit',
      sql: 'ALTER TABLE reminders ADD COLUMN period_unit TEXT',
    },
    {
      column: 'period_value',
      sql: 'ALTER TABLE reminders ADD COLUMN period_value REAL',
    },
    {
      column: 'repeat_count',
      sql: 'ALTER TABLE reminders ADD COLUMN repeat_count INTEGER',
    },
    {
      column: 'completed_count',
      sql: 'ALTER TABLE reminders ADD COLUMN completed_count INTEGER NOT NULL DEFAULT 0',
    },
  ]);
  await migrateTableColumns(db, 'expenses', [
    {
      column: 'payment_method',
      sql: 'ALTER TABLE expenses ADD COLUMN payment_method TEXT',
    },
    {
      column: 'title',
      sql: 'ALTER TABLE expenses ADD COLUMN title TEXT',
    },
    {
      column: 'time',
      sql: 'ALTER TABLE expenses ADD COLUMN time TEXT',
    },
    {
      column: 'discount',
      sql: 'ALTER TABLE expenses ADD COLUMN discount REAL NOT NULL DEFAULT 0',
    },
    {
      column: 'location_id',
      sql: 'ALTER TABLE expenses ADD COLUMN location_id INTEGER',
    },
    {
      column: 'driver_id',
      sql: 'ALTER TABLE expenses ADD COLUMN driver_id INTEGER',
    },
    {
      column: 'attachments',
      sql: 'ALTER TABLE expenses ADD COLUMN attachments TEXT',
    },
  ]);
  await db.execAsync(
    `CREATE TABLE IF NOT EXISTS expense_items (
      id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
      expense_id INTEGER NOT NULL REFERENCES expenses (id) ON DELETE CASCADE,
      category TEXT NOT NULL,
      amount REAL NOT NULL DEFAULT 0,
      UNIQUE (expense_id, category)
    )`,
  );
  await db.execAsync(
    'CREATE INDEX IF NOT EXISTS idx_expense_items_expense_id ON expense_items (expense_id)',
  );
  const itemColumns = await db.getAllAsync<{ name: string }>(
    'PRAGMA table_info(expense_items)',
  );
  if (!itemColumns.some((c) => c.name === 'amount')) {
    await db.execAsync(
      'ALTER TABLE expense_items ADD COLUMN amount REAL NOT NULL DEFAULT 0',
    );
  }
  await db.execAsync(
    `INSERT OR IGNORE INTO expense_items (expense_id, category)
     SELECT id, category FROM expenses
     WHERE category IS NOT NULL AND TRIM(category) != ''`,
  );
  // Backfill the single-category legacy case ONLY.
  //
  // This previously used `MIN(id)` + `amount = 0` to detect "not yet migrated",
  // but `amount = 0` is a perfectly valid split — a user who leaves the first
  // category's cost blank. On the next launch the lowest-id item was silently
  // overwritten with the entire expense total, so a 100 expense split
  // 0 + 100 became 100 + 100 and the breakdown no longer summed to the total.
  //
  // `HAVING COUNT(*) = 1` targets exactly the legacy case (one not-yet-
  // backfilled category) and can never touch a multi-item split.
  await db.execAsync(
    `UPDATE expense_items SET amount = (
       SELECT e.amount FROM expenses e WHERE e.id = expense_items.expense_id
     )
     WHERE (amount IS NULL OR amount = 0)
       AND expense_id IN (
         SELECT expense_id FROM expense_items
         GROUP BY expense_id HAVING COUNT(*) = 1
       )`,
  );
  await db.execAsync(
    `CREATE TABLE IF NOT EXISTS maintenance_items (
      id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
      maintenance_id INTEGER NOT NULL REFERENCES maintenance_records (id) ON DELETE CASCADE,
      service_type TEXT NOT NULL,
      amount REAL NOT NULL DEFAULT 0,
      UNIQUE (maintenance_id, service_type)
    )`,
  );
  await db.execAsync(
    'CREATE INDEX IF NOT EXISTS idx_maintenance_items_maintenance_id ON maintenance_items (maintenance_id)',
  );
  const maintItemColumns = await db.getAllAsync<{ name: string }>(
    'PRAGMA table_info(maintenance_items)',
  );
  if (!maintItemColumns.some((c) => c.name === 'amount')) {
    await db.execAsync(
      'ALTER TABLE maintenance_items ADD COLUMN amount REAL NOT NULL DEFAULT 0',
    );
  }
  await db.execAsync(
    `INSERT OR IGNORE INTO maintenance_items (maintenance_id, service_type)
     SELECT id, service_type FROM maintenance_records
     WHERE service_type IS NOT NULL AND TRIM(service_type) != ''`,
  );
  // Same `HAVING COUNT(*) = 1` restriction as expense_items — see the comment
  // above. A legitimate zero in a multi-service split must survive the boot.
  await db.execAsync(
    `UPDATE maintenance_items SET amount = (
       SELECT m.total_cost FROM maintenance_records m WHERE m.id = maintenance_items.maintenance_id
     )
     WHERE (amount IS NULL OR amount = 0)
       AND maintenance_id IN (
         SELECT maintenance_id FROM maintenance_items
         GROUP BY maintenance_id HAVING COUNT(*) = 1
       )`,
  );
  await db.execAsync(
    'CREATE INDEX IF NOT EXISTS idx_data_lists_category ON data_lists (category)',
  );
  await ensureListSeeded(db);
  await ensureDriversSeededFromLists(db);
  await ensureVehicleDriverLinks(db);
  await ensureDefaultOwner(db);
  await ensureChecklistsSeeded(db);
  await ensureReminderTemplatesSeeded(db);
}

/**
 * Backfills `vehicle_drivers` from the single `vehicles.driver_id` column so
 * existing assignments keep working after the switch to many drivers per
 * vehicle. Runs on every boot; the INSERT OR IGNORE makes it idempotent.
 */
async function ensureVehicleDriverLinks(db: SQLiteDatabase): Promise<void> {
  await db.execAsync(
    `INSERT OR IGNORE INTO vehicle_drivers (vehicle_id, driver_id)
       SELECT id, driver_id FROM vehicles WHERE driver_id IS NOT NULL`,
  );
}

const DEFAULT_CHECKLISTS: { name: string; items: string[] }[] = [
  {
    name: 'Pre-trip inspection',
    items: [
      'Engine oil level',
      'Coolant level',
      'Brake fluid level',
      'Tire pressure and condition',
      'Lights and signals',
      'Wipers and washer fluid',
      'Fuel level',
      'Mirrors and windows',
    ],
  },
  {
    name: 'Fuel stop check',
    items: [
      'Record odometer reading',
      'Check tire pressure',
      'Clean windshield',
      'Check engine oil',
      'Top up washer fluid',
    ],
  },
  {
    name: 'Monthly maintenance check',
    items: [
      'Engine oil and filter',
      'Air filter',
      'Battery terminals',
      'Belts and hoses',
      'Brake pads',
      'Spare tire and tools',
    ],
  },
  {
    name: 'Long trip preparation',
    items: [
      'Full service check',
      'Spare tire and jack',
      'First aid kit',
      'Emergency triangle',
      'Documents and insurance',
      'Phone charger',
      'Water and snacks',
    ],
  },
];

/**
 * Seed the default checklists exactly once per install.
 *
 * Gated on a version key rather than `COUNT(*) > 0`: the count check meant a
 * user who deliberately deleted every template got the four defaults silently
 * restored on the next launch, overriding their intent. Same pattern as
 * `ensureListSeeded` / `data_lists_seed_version`.
 */
const CHECKLIST_SEED_KEY = 'checklists_seed_version';
const CHECKLIST_SEED_VERSION = '1';

const REMINDER_TEMPLATE_SEED_KEY = 'reminder_templates_seed_version';
const REMINDER_TEMPLATE_SEED_VERSION = '1';

const DEFAULT_REMINDER_TEMPLATES: {
  name: string;
  kind: 'maintenance' | 'expense';
  category?: string;
  description?: string;
  due_mode: 'odometer' | 'date';
  due_odometer?: number;
  time?: string;
  frequency_type: 'days' | 'km' | 'hours' | null;
  frequency_value?: number;
  period_unit?: 'day' | 'week' | 'month';
  period_value?: number;
  repeat_count?: number;
}[] = [
  {
    name: 'Tire pressure check',
    kind: 'maintenance',
    category: 'Tires',
    description: 'Check and adjust tire pressure for all tires',
    due_mode: 'odometer',
    due_odometer: 5000,
    frequency_type: 'km',
    frequency_value: 5000,
    repeat_count: 0,
  },
  {
    name: 'Brake inspection',
    kind: 'maintenance',
    category: 'Brakes',
    description: 'Inspect brake pads, rotors, and fluid level',
    due_mode: 'odometer',
    due_odometer: 10000,
    frequency_type: 'km',
    frequency_value: 10000,
    repeat_count: 0,
  },
  {
    name: 'Oil change',
    kind: 'maintenance',
    category: 'Engine',
    description: 'Change engine oil and oil filter',
    due_mode: 'odometer',
    due_odometer: 10000,
    frequency_type: 'km',
    frequency_value: 10000,
    repeat_count: 0,
  },
  {
    name: 'Windshield washer fluid',
    kind: 'maintenance',
    category: 'Fluids',
    description: 'Check and refill windshield washer fluid',
    due_mode: 'odometer',
    due_odometer: 1000,
    frequency_type: 'km',
    frequency_value: 1000,
    repeat_count: 0,
  },
  {
    name: 'Coolant check',
    kind: 'maintenance',
    category: 'Fluids',
    description: 'Check coolant level and condition',
    due_mode: 'odometer',
    due_odometer: 10000,
    frequency_type: 'km',
    frequency_value: 10000,
    repeat_count: 0,
  },
  {
    name: 'Air filter',
    kind: 'maintenance',
    category: 'Engine',
    description: 'Replace engine air filter',
    due_mode: 'odometer',
    due_odometer: 20000,
    frequency_type: 'km',
    frequency_value: 20000,
    repeat_count: 0,
  },
];

async function ensureChecklistsSeeded(db: SQLiteDatabase): Promise<void> {
  const applied = await db.getFirstAsync<{ value: string }>(
    'SELECT value FROM app_settings WHERE key = ?',
    CHECKLIST_SEED_KEY,
  );
  if (applied?.value === CHECKLIST_SEED_VERSION) {
    return;
  }
  for (const template of DEFAULT_CHECKLISTS) {
    const result = await db.runAsync(
      'INSERT INTO checklist_templates (name) VALUES (?)',
      template.name,
    );
    const templateId = result.lastInsertRowId;
    let position = 0;
    for (const label of template.items) {
      position += 1;
      await db.runAsync(
        'INSERT INTO checklist_template_items (template_id, label, position) VALUES (?, ?, ?)',
        templateId,
        label,
        position,
      );
    }
  }
  await db.runAsync(
    `INSERT OR REPLACE INTO app_settings (key, value, updated_at)
     VALUES (?, ?, datetime('now'))`,
    CHECKLIST_SEED_KEY,
    CHECKLIST_SEED_VERSION,
  );
}

async function ensureReminderTemplatesSeeded(
  db: SQLiteDatabase,
): Promise<void> {
  const applied = await db.getFirstAsync<{ value: string }>(
    'SELECT value FROM app_settings WHERE key = ?',
    REMINDER_TEMPLATE_SEED_KEY,
  );
  if (applied?.value === REMINDER_TEMPLATE_SEED_VERSION) {
    return;
  }
  for (const template of DEFAULT_REMINDER_TEMPLATES) {
    await db.runAsync(
      `INSERT INTO reminder_templates
         (name, kind, category, description, due_mode, due_odometer, time, frequency_type, frequency_value, period_unit, period_value, repeat_count, is_default)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 1)`,
      template.name,
      template.kind,
      template.category ?? null,
      template.description ?? null,
      template.due_mode,
      template.due_odometer ?? null,
      template.time ?? null,
      template.frequency_type,
      template.frequency_value ?? null,
      template.period_unit ?? null,
      template.period_value ?? null,
      template.repeat_count ?? null,
    );
  }
  await db.runAsync(
    `INSERT OR REPLACE INTO app_settings (key, value, updated_at)
     VALUES (?, ?, datetime('now'))`,
    REMINDER_TEMPLATE_SEED_KEY,
    REMINDER_TEMPLATE_SEED_VERSION,
  );
}

async function migrateTableColumns(
  db: SQLiteDatabase,
  table: string,
  additions: { column: string; sql: string }[],
): Promise<void> {
  const rows = await db.getAllAsync<{ name: string }>(
    `PRAGMA table_info(${table})`,
  );
  const columns = new Set(rows.map((r) => r.name));
  for (const { column, sql } of additions) {
    if (!columns.has(column)) {
      await db.execAsync(sql);
    }
  }
}
