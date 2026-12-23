import type { SQLiteDatabase } from 'expo-sqlite';

export type UserRole = 'owner' | 'manager' | 'driver' | 'viewer';

export type UserAction =
  'view' | 'create' | 'edit' | 'delete' | 'manageUsers' | 'manageSettings';

export type AppUser = {
  id: number;
  name: string;
  /**
   * null means the stored role was unrecognised. Callers MUST NOT substitute a
   * privileged default — an unknown role has no privileges.
   */
  role: UserRole | null;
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

/**
 * Fails CLOSED.
 *
 * An absent or unrecognised role grants NOTHING. This previously returned
 * `true` for `role == null`, which meant every locked-but-unauthenticated state
 * — and every deactivated or deleted session, since the session provider maps
 * "disabled" onto the same null — resolved to full owner rights.
 */
export function can(
  role: UserRole | null | undefined,
  action: UserAction,
): boolean {
  if (role == null) {
    return false;
  }
  // `?.` / `??` so a raw unmapped string (this function is exported) denies
  // instead of throwing on `PERMISSIONS[role].includes`.
  return PERMISSIONS[role]?.includes(action) ?? false;
}

export const USER_ROLES: UserRole[] = ['owner', 'manager', 'driver', 'viewer'];

/**
 * Unknown role values resolve to `null` (no privileges), never to `owner`.
 * Previously anything that was not manager/driver/viewer — including 'admin',
 * '', 'OWNER', '0', null and undefined — silently became the most privileged
 * role, because 'owner' was the fallthrough branch.
 */
export function toUserRole(value: string | null | undefined): UserRole | null {
  return value === 'owner' ||
    value === 'manager' ||
    value === 'driver' ||
    value === 'viewer'
    ? value
    : null;
}

/** Least-privilege role used when an incoming value cannot be parsed. */
const SAFE_ROLE: UserRole = 'viewer';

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
  const row = await db.getFirstAsync<UserRow>(
    'SELECT * FROM users WHERE id = ?',
    id,
  );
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
    // Normalise on write: an unrecognised role must never reach the column, so
    // mapUser can never see it and toUserRole can never fall through to owner.
    toUserRole(input.role) ?? SAFE_ROLE,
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
  const nextRole = toUserRole(input.role) ?? SAFE_ROLE;
  // Last-owner protection. deleteUser already refuses to remove the final owner,
  // but updateUser had no equivalent guard, so demoting the only owner left the
  // install with no owner at all: ensureDefaultOwner only seeds when the table is
  // completely empty, so it could never self-heal.
  if (nextRole !== 'owner' && current.role === 'owner') {
    const remainingOwners = await db.getFirstAsync<{ c: number }>(
      "SELECT COUNT(*) AS c FROM users WHERE role = 'owner' AND id != ?",
      id,
    );
    if ((remainingOwners?.c ?? 0) === 0) {
      return current;
    }
  }
  await db.runAsync(
    `UPDATE users SET name = ?, role = ?, pin = ?, is_active = ? WHERE id = ?`,
    input.name.trim() === '' ? current.name : input.name.trim(),
    nextRole,
    input.pin !== undefined ? input.pin?.trim() || null : current.pin,
    input.isActive === false ? 0 : 1,
    id,
  );
  return getUserById(db, id);
}

export async function deleteUser(
  db: SQLiteDatabase,
  id: number,
): Promise<void> {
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
