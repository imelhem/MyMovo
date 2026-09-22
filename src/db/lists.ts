import type { SQLiteDatabase } from 'expo-sqlite';

import { VEHICLE_FUEL_TYPES } from '@/db/vehicles';

export type ListCategory =
  | 'fuel_type'
  | 'gas_station'
  | 'service_type'
  | 'expense_category'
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
  { category: 'service_type', label: 'Service types' },
  { category: 'expense_category', label: 'Expense categories' },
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
  driver: [
    'Self',
    'Family member',
    'Employee',
    'Friend',
    'Driver',
  ],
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
    case 'place': {
      const rows = await db.getAllAsync<{ location_id: number | null; c: number }>(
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
      const maintRows = await db.getAllAsync<{ location_id: number | null; c: number }>(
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
      const rows = await db.getAllAsync<{ driver_id: number | null; c: number }>(
        `SELECT driver_id, COUNT(*) AS c FROM expenses WHERE driver_id IS NOT NULL
         GROUP BY driver_id`,
      );
      for (const row of rows) {
        if (row.driver_id != null) {
          const driver = await db.getFirstAsync<{ name: string }>(
            'SELECT name FROM data_lists WHERE id = ?',
            row.driver_id,
          );
          if (driver?.name) {
            counts[driver.name] = row.c;
          }
        }
      }
      const maintRows = await db.getAllAsync<{ driver_id: number | null; c: number }>(
        `SELECT driver_id, COUNT(*) AS c FROM maintenance_records WHERE driver_id IS NOT NULL
         GROUP BY driver_id`,
      );
      for (const row of maintRows) {
        if (row.driver_id != null) {
          const driver = await db.getFirstAsync<{ name: string }>(
            'SELECT name FROM data_lists WHERE id = ?',
            row.driver_id,
          );
          if (driver?.name) {
            counts[driver.name] = (counts[driver.name] ?? 0) + row.c;
          }
        }
      }
      break;
    }
    case 'cargo_type': {
      const rows = await db.getAllAsync<{ cargo_type: string | null; c: number }>(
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

export async function ensureListSeeded(db: SQLiteDatabase): Promise<void> {
  const categories: ListCategory[] = [
    'fuel_type',
    'gas_station',
    'service_type',
    'expense_category',
    'payment_method',
    'place',
    'driver',
    'cargo_type',
    'unit',
    'reason',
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