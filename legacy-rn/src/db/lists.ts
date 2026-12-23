import type { SQLiteDatabase } from 'expo-sqlite';

import {
  createDriver,
  deleteDriver,
  getDrivers,
  getDriverUsageCounts,
  updateDriver,
} from '@/db/drivers';
import { VEHICLE_FUEL_TYPES } from '@/db/vehicles';

export type ListCategory =
  | 'fuel_type'
  | 'gas_station'
  | 'charging_network'
  | 'service_type'
  | 'expense_category'
  | 'income_source'
  | 'payment_method'
  | 'place'
  | 'driver'
  | 'cargo_type'
  | 'unit'
  | 'reason';

export type ListItem = {
  id: number;
  category: ListCategory;
  name: string;
  createdAt: string;
};

export const LIST_CATEGORIES: { category: ListCategory; label: string }[] = [
  { category: 'fuel_type', label: 'Fuel types' },
  { category: 'gas_station', label: 'Gas stations' },
  { category: 'charging_network', label: 'Charging networks' },
  { category: 'service_type', label: 'Service types' },
  { category: 'expense_category', label: 'Expense categories' },
  { category: 'income_source', label: 'Income sources' },
  { category: 'payment_method', label: 'Payment methods' },
  { category: 'place', label: 'Places' },
  { category: 'driver', label: 'Drivers' },
  { category: 'cargo_type', label: 'Cargo types' },
  { category: 'unit', label: 'Units' },
  { category: 'reason', label: 'Reasons' },
];

const DEFAULT_LISTS: Record<ListCategory, string[]> = {
  fuel_type: [...VEHICLE_FUEL_TYPES, 'Hydrogen', 'CNG'],
  gas_station: [],
  charging_network: [
    'Tesla Supercharger',
    'Electrify America',
    'Ionity',
    'ChargePoint',
    'EVgo',
    'Wallbox',
    'Other',
  ],
  service_type: [
    'Oil Change',
    'Front brake',
    'Rear brake',
    'Brake pads',
    'Brake discs',
    'Engine oil',
    'Oil filter',
    'Air filter',
    'Cabin filter',
    'Fuel filter',
    'Spark plugs',
    'Tires',
    'Battery',
    'Timing belt',
    'Wiper blades',
    'Wheel alignment',
    'Clutch',
    'Transmission fluid',
    'Coolant',
    'Brakes fluid',
    'Wheel balance',
    'Tire rotation',
    'Drain oil',
    'Suspension',
    'Wheel bearings',
  ],
  expense_category: [
    'Car wash',
    'Cleaning',
    'Finance',
    'Fine',
    'Fuel',
    'Inspections',
    'Insurance',
    'Maintenance',
    'Other',
    'Parking',
    'Payment',
    'Registration',
    'Tax',
    'Tolls',
  ],
  income_source: [
    'Client payment',
    'Freight',
    'Rental',
    'Delivery',
    'Tour',
    'Gratuity',
    'Bonus',
    'Other',
  ],
  payment_method: [
    'Bank transfer',
    'Cash',
    'Credit card',
    'Debit card',
    'Fuel card',
    'Mobile payment',
  ],
  place: [
    'Home',
    'Work',
    'Gas station',
    'Service center',
    'Parking',
    'Toll plaza',
    'Car wash',
    'Dealership',
    'Insurance office',
    'Registration office',
  ],
  driver: [],
  cargo_type: [
    'General cargo',
    'Refrigerated',
    'Fragile',
    'Liquid',
    'Construction materials',
    'Furniture',
    'Documents',
    'Electronics',
    'Food',
    'Livestock',
  ],
  unit: [
    'Ton',
    'Kilogram',
    'Cubic meter',
    'Pallet',
    'Box',
    'Piece',
    'Liter',
    'Trip',
  ],
  reason: [
    'Client delivery',
    'Business trip',
    'Personal',
    'Airport pickup',
    'Cargo transport',
    'Maintenance visit',
    'Meeting',
    'Other',
  ],
};

function cleanName(name: string): string {
  return name.trim().replace(/\s+/g, ' ');
}

function distinctSourceNames(rows: { name: string | null }[]): string[] {
  const seen = new Set<string>();
  const out: string[] = [];
  for (const row of rows) {
    const name = cleanName(row.name ?? '');
    if (name === '') {
      continue;
    }
    const key = name.toLowerCase();
    if (!seen.has(key)) {
      seen.add(key);
      out.push(name);
    }
  }
  return out;
}

export async function getListItems(
  db: SQLiteDatabase,
  category: ListCategory,
): Promise<ListItem[]> {
  if (category === 'driver') {
    return getDrivers(db).then((drivers) =>
      drivers.map((driver) => ({
        id: driver.id,
        category: 'driver' as const,
        name: driver.name,
        createdAt: driver.createdAt,
      })),
    );
  }
  const rows = await db.getAllAsync<{
    id: number;
    category: string;
    name: string;
    created_at: string;
  }>(
    'SELECT * FROM data_lists WHERE category = ? ORDER BY name COLLATE NOCASE ASC',
    category,
  );
  return rows.map((row) => ({
    id: row.id,
    category: row.category as ListCategory,
    name: row.name,
    createdAt: row.created_at,
  }));
}

export async function addListItem(
  db: SQLiteDatabase,
  category: ListCategory,
  name: string,
): Promise<ListItem | null> {
  if (category === 'fuel_type') throw new Error('Fuel types are predefined');
  if (category === 'driver') {
    const created = await createDriver(db, { name });
    return created
      ? {
          id: created.id,
          category: 'driver',
          name: created.name,
          createdAt: created.createdAt,
        }
      : null;
  }
  const clean = cleanName(name);
  if (clean === '') {
    return null;
  }
  const result = await db.runAsync(
    `INSERT OR IGNORE INTO data_lists (category, name)
     VALUES (?, ?)`,
    category,
    clean,
  );
  if (result.changes === 0) {
    const existing = await db.getFirstAsync<{ id: number }>(
      'SELECT id FROM data_lists WHERE category = ? AND name = ?',
      category,
      clean,
    );
    if (!existing) {
      return null;
    }
    return getListItemById(db, existing.id);
  }
  return getListItemById(db, result.lastInsertRowId);
}

export async function renameListItem(
  db: SQLiteDatabase,
  id: number,
  name: string,
  category?: ListCategory,
): Promise<ListItem | null> {
  if (
    category !== 'driver' &&
    (category === 'fuel_type' ||
      (await getListItemById(db, id))?.category === 'fuel_type')
  )
    throw new Error('Fuel types are predefined');
  if (
    category === 'driver' ||
    (category == null && (await isDriverRow(db, id)))
  ) {
    const updated = await updateDriver(db, id, { name });
    return updated
      ? {
          id: updated.id,
          category: 'driver',
          name: updated.name,
          createdAt: updated.createdAt,
        }
      : null;
  }
  const clean = cleanName(name);
  if (clean === '') {
    return null;
  }
  const current = await getListItemById(db, id);
  if (!current) {
    return null;
  }
  const conflict = await db.getFirstAsync<{ id: number }>(
    'SELECT id FROM data_lists WHERE category = ? AND name = ? AND id != ?',
    current.category,
    clean,
    id,
  );
  if (conflict) {
    return current;
  }
  await db.runAsync('UPDATE data_lists SET name = ? WHERE id = ?', clean, id);
  return getListItemById(db, id);
}

export async function deleteListItem(
  db: SQLiteDatabase,
  id: number,
  category?: ListCategory,
): Promise<void> {
  if (
    category !== 'driver' &&
    (category === 'fuel_type' ||
      (await getListItemById(db, id))?.category === 'fuel_type')
  )
    throw new Error('Fuel types are predefined');
  if (
    category === 'driver' ||
    (category == null && (await isDriverRow(db, id)))
  ) {
    await deleteDriver(db, id);
    return;
  }
  await db.runAsync('DELETE FROM data_lists WHERE id = ?', id);
}

/**
 * Renames/deletes can arrive without a category, so an id counts as a driver
 * only when it has no matching `data_lists` row — driver ids and list ids are
 * independent sequences and can collide.
 */
async function isDriverRow(db: SQLiteDatabase, id: number): Promise<boolean> {
  const driver = await db.getFirstAsync<{ id: number }>(
    'SELECT id FROM drivers WHERE id = ?',
    id,
  );
  if (driver == null) {
    return false;
  }
  const listRow = await db.getFirstAsync<{ id: number }>(
    'SELECT id FROM data_lists WHERE id = ?',
    id,
  );
  return listRow == null;
}

async function getListItemById(
  db: SQLiteDatabase,
  id: number,
): Promise<ListItem | null> {
  const row = await db.getFirstAsync<{
    id: number;
    category: string;
    name: string;
    created_at: string;
  }>('SELECT * FROM data_lists WHERE id = ?', id);
  if (!row) {
    return null;
  }
  return {
    id: row.id,
    category: row.category as ListCategory,
    name: row.name,
    createdAt: row.created_at,
  };
}

export async function getUsageCounts(
  db: SQLiteDatabase,
  category: ListCategory,
): Promise<Record<string, number>> {
  const counts: Record<string, number> = {};
  switch (category) {
    case 'fuel_type': {
      const rows = await db.getAllAsync<{ fuel_type: string | null }>(
        'SELECT fuel_type FROM fuel_logs WHERE fuel_type IS NOT NULL',
      );
      for (const row of rows) {
        const name = cleanName(row.fuel_type ?? '');
        if (name !== '') {
          counts[name] = (counts[name] ?? 0) + 1;
        }
      }
      const vehicleRows = await db.getAllAsync<{ fuel_type: string | null }>(
        'SELECT fuel_type FROM vehicles WHERE fuel_type IS NOT NULL',
      );
      for (const row of vehicleRows) {
        const name = cleanName(row.fuel_type ?? '');
        if (name !== '') {
          counts[name] = (counts[name] ?? 0) + 1;
        }
      }
      break;
    }
    case 'gas_station': {
      const rows = await db.getAllAsync<{ station: string | null }>(
        'SELECT station FROM fuel_logs WHERE station IS NOT NULL',
      );
      for (const row of rows) {
        const name = cleanName(row.station ?? '');
        if (name !== '') {
          counts[name] = (counts[name] ?? 0) + 1;
        }
      }
      break;
    }
    case 'charging_network': {
      const rows = await db.getAllAsync<{
        charging_network: string | null;
        c: number;
      }>(
        `SELECT charging_network, COUNT(*) AS c FROM fuel_logs
         WHERE charging_network IS NOT NULL GROUP BY charging_network`,
      );
      for (const row of rows) {
        const name = cleanName(row.charging_network ?? '');
        if (name !== '') {
          counts[name] = row.c;
        }
      }
      break;
    }
    case 'service_type': {
      const rows = await db.getAllAsync<{ service_type: string | null }>(
        'SELECT service_type FROM maintenance_records WHERE service_type IS NOT NULL',
      );
      for (const row of rows) {
        const name = cleanName(row.service_type ?? '');
        if (name !== '') {
          counts[name] = (counts[name] ?? 0) + 1;
        }
      }
      break;
    }
    case 'expense_category': {
      const rows = await db.getAllAsync<{ category: string | null; c: number }>(
        `SELECT category, COUNT(DISTINCT expense_id) AS c FROM (
           SELECT id AS expense_id, category FROM expenses WHERE category IS NOT NULL
           UNION
           SELECT expense_id, category FROM expense_items
         )
         GROUP BY category`,
      );
      for (const row of rows) {
        const name = cleanName(row.category ?? '');
        if (name !== '') {
          counts[name] = row.c;
        }
      }
      break;
    }
    case 'income_source': {
      const sourceRows = await db.getAllAsync<{
        source: string | null;
        c: number;
      }>(
        'SELECT source, COUNT(*) AS c FROM incomes WHERE source IS NOT NULL GROUP BY source',
      );
      for (const row of sourceRows) {
        const name = cleanName(row.source ?? '');
        if (name !== '') {
          counts[name] = row.c;
        }
      }
      break;
    }
    case 'payment_method': {
      const rows = await db.getAllAsync<{ payment_method: string | null }>(
        'SELECT payment_method FROM expenses WHERE payment_method IS NOT NULL',
      );
      for (const row of rows) {
        const name = cleanName(row.payment_method ?? '');
        if (name !== '') {
          counts[name] = (counts[name] ?? 0) + 1;
        }
      }
      break;
    }
    case 'place': {
      const rows = await db.getAllAsync<{
        location_id: number | null;
        c: number;
      }>(
        `SELECT location_id, COUNT(*) AS c FROM expenses WHERE location_id IS NOT NULL
         GROUP BY location_id`,
      );
      for (const row of rows) {
        if (row.location_id != null) {
          const place = await db.getFirstAsync<{ name: string }>(
            'SELECT name FROM data_lists WHERE id = ?',
            row.location_id,
          );
          if (place?.name) {
            counts[place.name] = row.c;
          }
        }
      }
      const maintRows = await db.getAllAsync<{
        location_id: number | null;
        c: number;
      }>(
        `SELECT location_id, COUNT(*) AS c FROM maintenance_records WHERE location_id IS NOT NULL
         GROUP BY location_id`,
      );
      for (const row of maintRows) {
        if (row.location_id != null) {
          const place = await db.getFirstAsync<{ name: string }>(
            'SELECT name FROM data_lists WHERE id = ?',
            row.location_id,
          );
          if (place?.name) {
            counts[place.name] = (counts[place.name] ?? 0) + row.c;
          }
        }
      }
      break;
    }
    case 'driver': {
      const byId = await getDriverUsageCounts(db);
      const drivers = await getDrivers(db);
      for (const driver of drivers) {
        const count = byId[driver.id] ?? 0;
        if (count > 0) {
          counts[driver.name] = count;
        }
      }
      break;
    }
    case 'cargo_type': {
      const rows = await db.getAllAsync<{
        cargo_type: string | null;
        c: number;
      }>(
        `SELECT cargo_type, COUNT(*) AS c FROM routes WHERE cargo_type IS NOT NULL
         GROUP BY cargo_type`,
      );
      for (const row of rows) {
        const name = cleanName(row.cargo_type ?? '');
        if (name !== '') {
          counts[name] = row.c;
        }
      }
      break;
    }
    case 'unit': {
      const rows = await db.getAllAsync<{ unit: string | null; c: number }>(
        `SELECT unit, COUNT(*) AS c FROM routes WHERE unit IS NOT NULL
         GROUP BY unit`,
      );
      for (const row of rows) {
        const name = cleanName(row.unit ?? '');
        if (name !== '') {
          counts[name] = row.c;
        }
      }
      break;
    }
    case 'reason': {
      const rows = await db.getAllAsync<{ reason: string | null; c: number }>(
        `SELECT reason, COUNT(*) AS c FROM routes WHERE reason IS NOT NULL
         GROUP BY reason`,
      );
      for (const row of rows) {
        const name = cleanName(row.reason ?? '');
        if (name !== '') {
          counts[name] = row.c;
        }
      }
      break;
    }
  }
  return counts;
}

/**
 * Bump when `DEFAULT_LISTS` gains new standard entries. Seeding is additive
 * and runs once per version, so items a user deleted stay deleted until the
 * next bump, and existing installs still receive the new standards.
 */
const LIST_SEED_VERSION = '2';

export async function ensureListSeeded(db: SQLiteDatabase): Promise<void> {
  const applied = await db.getFirstAsync<{ value: string }>(
    'SELECT value FROM app_settings WHERE key = ?',
    'data_lists_seed_version',
  );
  if (applied?.value === LIST_SEED_VERSION) {
    return;
  }
  const categories: ListCategory[] = [
    'fuel_type',
    'gas_station',
    'charging_network',
    'service_type',
    'expense_category',
    'income_source',
    'payment_method',
    'place',
    'driver',
    'cargo_type',
    'unit',
    'reason',
  ];
  for (const category of categories) {
    const existingRows = await db.getAllAsync<{ name: string }>(
      'SELECT name FROM data_lists WHERE category = ?',
      category,
    );
    const existing = new Set(
      existingRows.map((row) => cleanName(row.name).toLowerCase()),
    );
    const sourceRows = await getSourceNames(db, category);
    const seen = new Set<string>();
    for (const raw of [...DEFAULT_LISTS[category], ...sourceRows]) {
      const name = cleanName(raw);
      const key = name.toLowerCase();
      if (name === '' || seen.has(key) || existing.has(key)) {
        continue;
      }
      seen.add(key);
      await db.runAsync(
        'INSERT OR IGNORE INTO data_lists (category, name) VALUES (?, ?)',
        category,
        name,
      );
    }
  }
  await db.runAsync(
    `INSERT OR REPLACE INTO app_settings (key, value, updated_at)
     VALUES ('data_lists_seed_version', ?, datetime('now'))`,
    LIST_SEED_VERSION,
  );
}

async function getSourceNames(
  db: SQLiteDatabase,
  category: ListCategory,
): Promise<string[]> {
  switch (category) {
    case 'fuel_type': {
      const [logs, vehicles] = await Promise.all([
        db.getAllAsync<{ name: string | null }>(
          'SELECT fuel_type AS name FROM fuel_logs WHERE fuel_type IS NOT NULL',
        ),
        db.getAllAsync<{ name: string | null }>(
          'SELECT fuel_type AS name FROM vehicles WHERE fuel_type IS NOT NULL',
        ),
      ]);
      return distinctSourceNames([...logs, ...vehicles]);
    }
    case 'gas_station':
      return distinctSourceNames(
        await db.getAllAsync<{ name: string | null }>(
          'SELECT station AS name FROM fuel_logs WHERE station IS NOT NULL',
        ),
      );
    case 'charging_network':
      return distinctSourceNames(
        await db.getAllAsync<{ name: string | null }>(
          'SELECT charging_network AS name FROM fuel_logs WHERE charging_network IS NOT NULL',
        ),
      );
    case 'service_type':
      return distinctSourceNames(
        await db.getAllAsync<{ name: string | null }>(
          'SELECT service_type AS name FROM maintenance_records WHERE service_type IS NOT NULL',
        ),
      );
    case 'expense_category':
      return distinctSourceNames(
        await db.getAllAsync<{ name: string | null }>(
          'SELECT category AS name FROM expenses WHERE category IS NOT NULL',
        ),
      );
    case 'income_source':
      return distinctSourceNames(
        await db.getAllAsync<{ name: string | null }>(
          'SELECT source AS name FROM incomes WHERE source IS NOT NULL',
        ),
      );
    case 'payment_method':
      return distinctSourceNames(
        await db.getAllAsync<{ name: string | null }>(
          'SELECT payment_method AS name FROM expenses WHERE payment_method IS NOT NULL',
        ),
      );
    case 'place':
      return distinctSourceNames(
        await db.getAllAsync<{ name: string | null }>(
          `SELECT dl.name FROM data_lists dl
           JOIN expenses e ON e.location_id = dl.id
           WHERE dl.category = 'place'
           UNION
           SELECT dl.name FROM data_lists dl
           JOIN maintenance_records m ON m.location_id = dl.id
           WHERE dl.category = 'place'`,
        ),
      );
    case 'driver':
      return distinctSourceNames(
        await db.getAllAsync<{ name: string | null }>(
          `SELECT dl.name FROM data_lists dl
           JOIN expenses e ON e.driver_id = dl.id
           WHERE dl.category = 'driver'
           UNION
           SELECT dl.name FROM data_lists dl
           JOIN maintenance_records m ON m.driver_id = dl.id
           WHERE dl.category = 'driver'`,
        ),
      );
    default:
      return [];
  }
}
