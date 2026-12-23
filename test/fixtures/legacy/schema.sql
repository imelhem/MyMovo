CREATE TABLE app_settings (
    key TEXT PRIMARY KEY NOT NULL,
    value TEXT NOT NULL,
    updated_at TEXT NOT NULL DEFAULT (datetime('now'))
  );

CREATE TABLE checklist_run_items (
    id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    run_id INTEGER NOT NULL REFERENCES checklist_runs (id) ON DELETE CASCADE,
    label TEXT NOT NULL,
    checked INTEGER NOT NULL DEFAULT 0,
    position INTEGER NOT NULL DEFAULT 0
  );

CREATE TABLE checklist_runs (
    id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    vehicle_id INTEGER NOT NULL REFERENCES vehicles (id) ON DELETE CASCADE,
    template_id INTEGER REFERENCES checklist_templates (id) ON DELETE SET NULL,
    date TEXT NOT NULL DEFAULT (date('now')),
    time TEXT,
    notes TEXT,
    created_at TEXT NOT NULL DEFAULT (datetime('now'))
  , attachments TEXT);

CREATE TABLE checklist_template_items (
    id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    template_id INTEGER NOT NULL REFERENCES checklist_templates (id) ON DELETE CASCADE,
    label TEXT NOT NULL,
    position INTEGER NOT NULL DEFAULT 0
  );

CREATE TABLE checklist_templates (
    id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    name TEXT NOT NULL,
    created_at TEXT NOT NULL DEFAULT (datetime('now'))
  );

CREATE TABLE data_lists (
    id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    category TEXT NOT NULL,
    name TEXT NOT NULL,
    created_at TEXT NOT NULL DEFAULT (datetime('now')),
    UNIQUE (category, name)
  );

CREATE TABLE drivers (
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

CREATE TABLE expense_items (
    id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    expense_id INTEGER NOT NULL REFERENCES expenses (id) ON DELETE CASCADE,
    category TEXT NOT NULL,
    amount REAL NOT NULL DEFAULT 0,
    UNIQUE (expense_id, category)
  );

CREATE TABLE expenses (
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

CREATE TABLE fuel_logs (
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
  , attachments TEXT, fill_unit_at_write TEXT, conversion_version INTEGER, updated_at TEXT);

CREATE TABLE incomes (    id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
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
  , attachments TEXT);

CREATE TABLE insurance_policies (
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

CREATE TABLE log_validation_acknowledgements (
    id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    vehicle_id INTEGER NOT NULL REFERENCES vehicles(id) ON DELETE CASCADE,
    kind TEXT NOT NULL,
    record_id INTEGER,
    draft_json TEXT NOT NULL,
    warnings_json TEXT NOT NULL,
    acknowledged_at TEXT NOT NULL DEFAULT (datetime('now'))
  );

CREATE TABLE maintenance_items (
    id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    maintenance_id INTEGER NOT NULL REFERENCES maintenance_records (id) ON DELETE CASCADE,
    service_type TEXT NOT NULL,
    amount REAL NOT NULL DEFAULT 0,
    UNIQUE (maintenance_id, service_type)
  );

CREATE TABLE maintenance_records (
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

CREATE TABLE maintenance_schedules (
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

CREATE TABLE readings (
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

CREATE TABLE reminder_templates (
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

CREATE TABLE reminders (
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
  , attachments TEXT);

CREATE TABLE routes (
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

CREATE TABLE safety_check_plans (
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

CREATE TABLE scan_jobs (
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

CREATE TABLE users (
    id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    name TEXT NOT NULL,
    role TEXT NOT NULL DEFAULT 'owner',
    pin TEXT,
    is_active INTEGER NOT NULL DEFAULT 1,
    created_at TEXT NOT NULL DEFAULT (datetime('now'))
  );

CREATE TABLE vehicle_drivers (
    vehicle_id INTEGER NOT NULL REFERENCES vehicles (id) ON DELETE CASCADE,
    driver_id INTEGER NOT NULL REFERENCES drivers (id) ON DELETE CASCADE,
    PRIMARY KEY (vehicle_id, driver_id)
  );

CREATE TABLE vehicles (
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

CREATE INDEX idx_checklist_runs_vehicle_id ON checklist_runs (vehicle_id);

CREATE INDEX idx_data_lists_category ON data_lists (category);

CREATE INDEX idx_expense_items_expense_id ON expense_items (expense_id);

CREATE INDEX idx_expenses_vehicle_id ON expenses (vehicle_id);

CREATE INDEX idx_fuel_logs_vehicle_id ON fuel_logs (vehicle_id);

CREATE INDEX idx_incomes_vehicle_id ON incomes (vehicle_id);

CREATE INDEX idx_insurance_policies_end_date
    ON insurance_policies (end_date);

CREATE INDEX idx_insurance_policies_vehicle_id
    ON insurance_policies (vehicle_id);

CREATE INDEX idx_maintenance_items_maintenance_id ON maintenance_items (maintenance_id);

CREATE INDEX idx_maintenance_records_vehicle_id ON maintenance_records (vehicle_id);

CREATE INDEX idx_maintenance_schedules_vehicle_id
    ON maintenance_schedules (vehicle_id);

CREATE INDEX idx_readings_vehicle_id ON readings (vehicle_id);

CREATE INDEX idx_reminders_vehicle_id ON reminders (vehicle_id);

CREATE INDEX idx_routes_vehicle_id ON routes (vehicle_id);

CREATE INDEX idx_scan_jobs_vehicle_id ON scan_jobs (vehicle_id);
