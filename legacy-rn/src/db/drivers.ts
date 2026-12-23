import type { SQLiteDatabase } from 'expo-sqlite';

export type Driver = {
  id: number;
  name: string;
  phone: string | null;
  email: string | null;
  licenseNumber: string | null;
  licenseClass: string | null;
  licenseExpiry: string | null;
  notes: string | null;
  isActive: boolean;
  createdAt: string;
};

export type DriverInput = {
  name: string;
  phone?: string | null;
  email?: string | null;
  licenseNumber?: string | null;
  licenseClass?: string | null;
  licenseExpiry?: string | null;
  notes?: string | null;
  isActive?: boolean | null;
};

type DriverRow = {
  id: number;
  name: string;
  phone: string | null;
  email: string | null;
  license_number: string | null;
  license_class: string | null;
  license_expiry: string | null;
  notes: string | null;
  is_active: number;
  created_at: string;
};

function mapDriver(row: DriverRow): Driver {
  return {
    id: row.id,
    name: row.name,
    phone: row.phone,
    email: row.email,
    licenseNumber: row.license_number,
    licenseClass: row.license_class,
    licenseExpiry: row.license_expiry,
    notes: row.notes,
    isActive: row.is_active === 1,
    createdAt: row.created_at,
  };
}

function clean(value: string | null | undefined): string | null {
  const trimmed = value?.trim() ?? '';
  return trimmed === '' ? null : trimmed;
}

export async function getDrivers(db: SQLiteDatabase): Promise<Driver[]> {
  const rows = await db.getAllAsync<DriverRow>(
    'SELECT * FROM drivers ORDER BY name COLLATE NOCASE ASC',
  );
  return rows.map(mapDriver);
}

export async function getDriverById(
  db: SQLiteDatabase,
  id: number,
): Promise<Driver | null> {
  const row = await db.getFirstAsync<DriverRow>(
    'SELECT * FROM drivers WHERE id = ?',
    id,
  );
  return row ? mapDriver(row) : null;
}

export async function createDriver(
  db: SQLiteDatabase,
  input: DriverInput,
): Promise<Driver | null> {
  const name = clean(input.name);
  if (name == null) {
    return null;
  }
  const existing = await db.getFirstAsync<{ id: number }>(
    'SELECT id FROM drivers WHERE name = ? COLLATE NOCASE',
    name,
  );
  if (existing) {
    return getDriverById(db, existing.id);
  }
  const result = await db.runAsync(
    `INSERT INTO drivers
       (name, phone, email, license_number, license_class, license_expiry, notes, is_active)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
    name,
    clean(input.phone),
    clean(input.email),
    clean(input.licenseNumber),
    clean(input.licenseClass),
    clean(input.licenseExpiry),
    clean(input.notes),
    input.isActive === false ? 0 : 1,
  );
  return getDriverById(db, result.lastInsertRowId);
}

export async function updateDriver(
  db: SQLiteDatabase,
  id: number,
  input: DriverInput,
): Promise<Driver | null> {
  const current = await getDriverById(db, id);
  if (!current) {
    return null;
  }
  const name = clean(input.name) ?? current.name;
  await db.runAsync(
    `UPDATE drivers
     SET name = ?, phone = ?, email = ?, license_number = ?, license_class = ?,
         license_expiry = ?, notes = ?, is_active = ?, updated_at = datetime('now')
     WHERE id = ?`,
    name,
    clean(input.phone),
    clean(input.email),
    clean(input.licenseNumber),
    clean(input.licenseClass),
    clean(input.licenseExpiry),
    clean(input.notes),
    input.isActive === false ? 0 : 1,
    id,
  );
  return getDriverById(db, id);
}

/** How many records reference a driver, per table. */
export async function getDriverUsage(
  db: SQLiteDatabase,
  id: number,
): Promise<{
  routes: number;
  expenses: number;
  services: number;
  readings: number;
  incomes: number;
  vehicles: number;
}> {
  const [routes, expenses, services, readings, incomes, vehicles] =
    await Promise.all([
      db.getFirstAsync<{ c: number }>(
        'SELECT COUNT(*) AS c FROM routes WHERE driver_id = ?',
        id,
      ),
      db.getFirstAsync<{ c: number }>(
        'SELECT COUNT(*) AS c FROM expenses WHERE driver_id = ?',
        id,
      ),
      db.getFirstAsync<{ c: number }>(
        'SELECT COUNT(*) AS c FROM maintenance_records WHERE driver_id = ?',
        id,
      ),
      db.getFirstAsync<{ c: number }>(
        'SELECT COUNT(*) AS c FROM readings WHERE driver_id = ?',
        id,
      ),
      db.getFirstAsync<{ c: number }>(
        'SELECT COUNT(*) AS c FROM incomes WHERE driver_id = ?',
        id,
      ),
      db.getFirstAsync<{ c: number }>(
        'SELECT COUNT(*) AS c FROM vehicle_drivers WHERE driver_id = ?',
        id,
      ),
    ]);
  return {
    routes: routes?.c ?? 0,
    expenses: expenses?.c ?? 0,
    services: services?.c ?? 0,
    readings: readings?.c ?? 0,
    incomes: incomes?.c ?? 0,
    vehicles: vehicles?.c ?? 0,
  };
}

export async function getDriverUsageCounts(
  db: SQLiteDatabase,
): Promise<Record<number, number>> {
  const rows = await db.getAllAsync<{ driver_id: number | null; c: number }>(
    `SELECT driver_id, COUNT(*) AS c FROM (
       SELECT driver_id FROM routes WHERE driver_id IS NOT NULL
       UNION ALL
       SELECT driver_id FROM expenses WHERE driver_id IS NOT NULL
       UNION ALL
       SELECT driver_id FROM maintenance_records WHERE driver_id IS NOT NULL
       UNION ALL
       SELECT driver_id FROM incomes WHERE driver_id IS NOT NULL
       UNION ALL
       SELECT driver_id FROM readings WHERE driver_id IS NOT NULL
       UNION ALL
       SELECT driver_id FROM vehicle_drivers
      ) GROUP BY driver_id`,
  );
  const counts: Record<number, number> = {};
  for (const row of rows) {
    if (row.driver_id != null) {
      counts[row.driver_id] = row.c;
    }
  }
  return counts;
}

/** Deleting a driver detaches it from every record instead of losing data. */
export async function deleteDriver(
  db: SQLiteDatabase,
  id: number,
): Promise<void> {
  await db.withTransactionAsync(async () => {
    const driver = await getDriverById(db, id);
    if (!driver) return;
    // Keep the historical driver name in each log while removing its live link.
    for (const table of [
      'routes',
      'expenses',
      'maintenance_records',
      'readings',
      'incomes',
    ]) {
      await db.runAsync(
        `UPDATE ${table} SET notes = CASE WHEN notes IS NULL OR TRIM(notes) = ''
          THEN ? ELSE notes || char(10) || ? END, driver_id = NULL WHERE driver_id = ?`,
        `Driver: ${driver.name}`,
        `Driver: ${driver.name}`,
        id,
      );
    }
    await db.runAsync(
      'UPDATE vehicles SET driver_id = NULL WHERE driver_id = ?',
      id,
    );
    await db.runAsync('DELETE FROM vehicle_drivers WHERE driver_id = ?', id);
    await db.runAsync('DELETE FROM drivers WHERE id = ?', id);
  });
}

/**
 * Moves driver names that were created as plain `data_lists` entries into the
 * real drivers table, so existing assignments keep resolving after the switch.
 * The old row ids are preserved so every `driver_id` already stored on routes,
 * expenses, services, readings and vehicles still points at the same person.
 */
export async function ensureDriversSeededFromLists(
  db: SQLiteDatabase,
): Promise<void> {
  const legacy = await db.getAllAsync<{ id: number; name: string }>(
    "SELECT id, name FROM data_lists WHERE category = 'driver' ORDER BY id ASC",
  );
  for (const row of legacy) {
    const name = row.name.trim();
    if (name === '') {
      continue;
    }
    const existing = await db.getFirstAsync<{ id: number }>(
      'SELECT id FROM drivers WHERE name = ? COLLATE NOCASE',
      name,
    );
    if (existing) {
      continue;
    }
    const taken = await db.getFirstAsync<{ id: number }>(
      'SELECT id FROM drivers WHERE id = ?',
      row.id,
    );
    if (taken) {
      await db.runAsync('INSERT INTO drivers (name) VALUES (?)', name);
      continue;
    }
    await db.runAsync(
      'INSERT INTO drivers (id, name) VALUES (?, ?)',
      row.id,
      name,
    );
  }
  await db.runAsync("DELETE FROM data_lists WHERE category = 'driver'");
}

/**
 * Days before expiry at which a license starts counting as a reminder
 * (two months), as opposed to the badge shown on the drivers list.
 */
export const LICENSE_REMINDER_DAYS = 60;

export function licenseStatus(
  expiry: string | null,
  today: string,
  soonWithinDays = 30,
): 'none' | 'expired' | 'soon' | 'valid' {
  if (expiry == null || expiry.trim() === '') {
    return 'none';
  }
  if (expiry < today) {
    return 'expired';
  }
  const due = new Date(`${expiry}T00:00:00`);
  const limit = new Date(`${today}T00:00:00`);
  limit.setDate(limit.getDate() + soonWithinDays);
  return due <= limit ? 'soon' : 'valid';
}

export type LicenseReminder = {
  driver: Driver;
  status: 'expired' | 'soon';
  /** Negative once the expiry date has passed. */
  daysLeft: number;
};

/**
 * Driver licenses that are expired or fall due within `withinDays`,
 * soonest first. Derived from the drivers table so editing a license
 * expiry immediately updates the reminder — no duplicated reminder rows.
 */
export function licenseReminders(
  drivers: Driver[],
  today: string,
  withinDays = LICENSE_REMINDER_DAYS,
): LicenseReminder[] {
  const todayMs = new Date(`${today}T00:00:00`).getTime();
  return drivers
    .flatMap((driver) => {
      const expiry = driver.licenseExpiry?.trim();
      if (expiry == null || expiry === '') {
        return [];
      }
      const status = licenseStatus(expiry, today, withinDays);
      if (status !== 'expired' && status !== 'soon') {
        return [];
      }
      return [
        {
          driver,
          status,
          daysLeft: Math.round(
            (new Date(`${expiry}T00:00:00`).getTime() - todayMs) /
              (24 * 60 * 60 * 1000),
          ),
        },
      ];
    })
    .sort((a, b) => a.daysLeft - b.daysLeft);
}
