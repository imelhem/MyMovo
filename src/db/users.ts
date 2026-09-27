import type { SQLiteDatabase } from 'expo-sqlite';

export type UserRole = 'owner' | 'manager' | 'driver' | 'viewer';

export type UserAction =
  | 'view'
  | 'create'
  | 'edit'
  | 'delete'
  | 'manageUsers'
  | 'manageSettings';

export type AppUser = {
  id: number;
  name: string;
  role: UserRole;
  pin: string | null;
  isActive: boolean;
  createdAt: string;
};

export type UserInput = {
  name: string;
  role: UserRole;
  pin?: string | null;
  isActive?: boolean | null;
};

type UserRow = {
  id: number;
  name: string;
  role: string | null;
  pin: string | null;
  is_active: number;
  created_at: string;
};

/**
 * Local role model. Owner can do everything; manager runs day-to-day operations
 * without touching users/settings; driver records work; viewer is read-only.
 */
const PERMISSIONS: Record<UserRole, UserAction[]> = {
  owner: ['view', 'create', 'edit', 'delete', 'manageUsers', 'manageSettings'],
  manager: ['view', 'create', 'edit', 'delete'],
  driver: ['view', 'create', 'edit'],
  viewer: ['view'],
};

export function can(role: UserRole | null, action: UserAction): boolean {
  if (role == null) {
    return true;
  }
  return PERMISSIONS[role].includes(action);
}

export const USER_ROLES: UserRole[] = ['owner', 'manager', 'driver', 'viewer'];

export function toUserRole(value: string | null | undefined): UserRole {
  return value === 'manager' || value === 'driver' || value === 'viewer'
    ? value
    : 'owner';
}

function mapUser(row: UserRow): AppUser {
  return {
    id: row.id,
    name: row.name,
    role: toUserRole(row.role),
    pin: row.pin,
    isActive: row.is_active === 1,
    createdAt: row.created_at,
  };
}

export async function getUsers(db: SQLiteDatabase): Promise<AppUser[]> {
  const rows = await db.getAllAsync<UserRow>(
    'SELECT * FROM users ORDER BY id ASC',
  );
  return rows.map(mapUser);
}

export async function getUserById(
  db: SQLiteDatabase,
  id: number,
): Promise<AppUser | null> {
  const row = await db.getFirstAsync<UserRow>('SELECT * FROM users WHERE id = ?', id);
  return row ? mapUser(row) : null;
}

export async function createUser(
  db: SQLiteDatabase,
  input: UserInput,
): Promise<AppUser | null> {
  const name = input.name.trim();
  if (name === '') {
    return null;
  }
  const result = await db.runAsync(
    'INSERT INTO users (name, role, pin, is_active) VALUES (?, ?, ?, ?)',
    name,
    input.role,
    input.pin?.trim() || null,
    input.isActive === false ? 0 : 1,
  );
  return getUserById(db, result.lastInsertRowId);
}

export async function updateUser(
  db: SQLiteDatabase,
  id: number,
  input: UserInput,
): Promise<AppUser | null> {
  const current = await getUserById(db, id);
  if (!current) {
    return null;
  }
  await db.runAsync(
    `UPDATE users SET name = ?, role = ?, pin = ?, is_active = ? WHERE id = ?`,
    input.name.trim() === '' ? current.name : input.name.trim(),
    input.role,
    input.pin !== undefined ? input.pin?.trim() || null : current.pin,
    input.isActive === false ? 0 : 1,
    id,
  );
  return getUserById(db, id);
}

export async function deleteUser(db: SQLiteDatabase, id: number): Promise<void> {
  const remainingOwners = await db.getFirstAsync<{ c: number }>(
    "SELECT COUNT(*) AS c FROM users WHERE role = 'owner' AND id != ?",
    id,
  );
  if ((remainingOwners?.c ?? 0) === 0) {
    const target = await getUserById(db, id);
    if (target?.role === 'owner') {
      return;
    }
  }
  await db.runAsync(
    'UPDATE vehicles SET driver_id = NULL WHERE driver_id = ?',
    id,
  );
  await db.runAsync('DELETE FROM users WHERE id = ?', id);
}

export async function ensureDefaultOwner(db: SQLiteDatabase): Promise<void> {
  const existing = await db.getFirstAsync<{ c: number }>(
    'SELECT COUNT(*) AS c FROM users',
  );
  if ((existing?.c ?? 0) > 0) {
    return;
  }
  await db.runAsync(
    "INSERT INTO users (name, role, pin, is_active) VALUES ('Owner', 'owner', NULL, 1)",
  );
}
