import type { SQLiteDatabase } from 'expo-sqlite';

import { VEHICLE_FUEL_TYPES } from '@/db/vehicles';

export type ListCategory =
  | 'fuel_type'
  | 'gas_station'
  | 'service_type'
  | 'expense_category'
  | 'payment_method';

export type ListItem = {
  id: number;
  category: ListCategory;
  name: string;
  createdAt: string;
};

export const LIST_CATEGORIES: { category: ListCategory; label: string }[] = [
  { category: 'fuel_type', label: 'Fuel types' },
  { category: 'gas_station', label: 'Gas stations' },
  { category: 'service_type', label: 'Service types' },
  { category: 'expense_category', label: 'Expense categories' },
  { category: 'payment_method', label: 'Payment methods' },
];

const DEFAULT_LISTS: Record<ListCategory, string[]> = {
  fuel_type: [...VEHICLE_FUEL_TYPES, 'Hydrogen', 'CNG'],
  gas_station: [],
  service_type: [
    'Front brake',
    'Rear brake',
    'Brake pads',
    'Brake discs',
    'Engine oil',
    'Oil filter',
    'Air filter',
    'Cabin filter',
    'Spark plugs',
    'Tires',
    'Battery',
    'Timing belt',
    'Wiper blades',
    'Wheel alignment',
    'Clutch',
    'Transmission fluid',
    'Coolant',
    'Fuel filter',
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
  payment_method: [
    'Bank transfer',
    'Cash',
    'Credit card',
    'Debit card',
    'Fuel card',
    'Mobile payment',
  ],
};

function cleanName(name: string): string {
  return name.trim().replace(/\s+/g, ' ');
}

function distinctSourceNames(
  rows: { name: string | null }[],
): string[] {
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
): Promise<ListItem | null> {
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
  await db.runAsync(
    'UPDATE data_lists SET name = ? WHERE id = ?',
    clean,
    id,
  );
  return getListItemById(db, id);
}

export async function deleteListItem(
  db: SQLiteDatabase,
  id: number,
): Promise<void> {
  await db.runAsync('DELETE FROM data_lists WHERE id = ?', id);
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
  }
  return counts;
}

export async function ensureListSeeded(db: SQLiteDatabase): Promise<void> {
  const categories: ListCategory[] = [
    'fuel_type',
    'gas_station',
    'service_type',
    'expense_category',
    'payment_method',
  ];
  for (const category of categories) {
    const existing = await db.getFirstAsync<{ c: number }>(
      'SELECT COUNT(*) AS c FROM data_lists WHERE category = ?',
      category,
    );
    if ((existing?.c ?? 0) > 0) {
      continue;
    }

    const sourceRows = await getSourceNames(db, category);
    const seen = new Set<string>();
    for (const raw of [...DEFAULT_LISTS[category], ...sourceRows]) {
      const name = cleanName(raw);
      if (name === '' || seen.has(name.toLowerCase())) {
        continue;
      }
      seen.add(name.toLowerCase());
      await db.runAsync(
        'INSERT OR IGNORE INTO data_lists (category, name) VALUES (?, ?)',
        category,
        name,
      );
    }
  }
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
      return distinctSourceNames([
        ...logs,
        ...vehicles,
      ]);
    }
    case 'gas_station':
      return distinctSourceNames(
        await db.getAllAsync<{ name: string | null }>(
          'SELECT station AS name FROM fuel_logs WHERE station IS NOT NULL',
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
    case 'payment_method':
      return distinctSourceNames(
        await db.getAllAsync<{ name: string | null }>(
          'SELECT payment_method AS name FROM expenses WHERE payment_method IS NOT NULL',
        ),
      );
  }
}