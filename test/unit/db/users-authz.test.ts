import {
  can,
  createUser,
  deleteUser,
  toUserRole,
  updateUser,
  USER_ROLES,
  type AppUser,
  type UserAction,
  type UserRole,
} from '@/db/users';
import { initializeDatabase } from '@/db/database';
import { openTestDatabase } from '../../support/sqlite-adapter';

/**
 * SUITE 3 — AUTHORIZATION
 *
 * Regression guard for the audited bug: `can()` returned `true` whenever
 * `role == null`, so every locked-but-unauthenticated state — and every
 * deactivated or deleted session, because `session.tsx` maps "disabled" onto
 * the same `null` — resolved to FULL OWNER rights.
 *
 * `can()` is a pure function, so most of this suite needs no database and no
 * rendering. That is the point: the bug lived in ~10 lines of pure logic that
 * nothing exercised.
 *
 * NOTE: static imports only. babel-jest compiles to CJS, so a dynamic
 * `await import()` inside a test throws "A dynamic import callback was invoked
 * without --experimental-vm-modules".
 */

/** Minimal schema for the CRUD assertions. */
const USERS_SCHEMA = `
  CREATE TABLE users (
    id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    name TEXT NOT NULL,
    role TEXT NOT NULL DEFAULT 'owner',
    pin TEXT,
    is_active INTEGER NOT NULL DEFAULT 1,
    created_at TEXT NOT NULL DEFAULT (datetime('now'))
  );
  CREATE TABLE vehicles (id INTEGER PRIMARY KEY, driver_id INTEGER);
`;

/**
 * SUITE 3 — AUTHORIZATION
 *
 * Regression guard for the audited bug: `can()` returned `true` whenever
 * `role == null`, so every locked-but-unauthenticated state — and every
 * deactivated or deleted session, because `session.tsx` maps "disabled" onto
 * the same `null` — resolved to FULL OWNER rights.
 *
 * `can()` is a pure function, so this suite needs no database and no
 * rendering. That is the point: the bug lived in ~10 lines of pure logic that
 * nothing exercised.
 */

const ALL_ACTIONS: UserAction[] = [
  'view',
  'create',
  'edit',
  'delete',
  'manageUsers',
  'manageSettings',
];

/** The 4x7 permission matrix, restated as an oracle so drift is visible. */
const EXPECTED: Record<UserRole, UserAction[]> = {
  owner: ['view', 'create', 'edit', 'delete', 'manageUsers', 'manageSettings'],
  manager: ['view', 'create', 'edit', 'delete'],
  driver: ['view', 'create', 'edit'],
  viewer: ['view'],
};

describe('can() — known roles match the documented matrix', () => {
  it.each(USER_ROLES)('%s', (role) => {
    for (const action of ALL_ACTIONS) {
      expect(can(role, action)).toBe(EXPECTED[role].includes(action));
    }
  });

  it('driver cannot delete or manage anything administrative', () => {
    expect(can('driver', 'delete')).toBe(false);
    expect(can('driver', 'manageUsers')).toBe(false);
    expect(can('driver', 'manageSettings')).toBe(false);
  });

  it('viewer is strictly read-only', () => {
    expect(ALL_ACTIONS.filter((a) => can('viewer', a))).toEqual(['view']);
  });
});

describe('can() — fails CLOSED', () => {
  it('denies every action for a null role', () => {
    for (const action of ALL_ACTIONS) {
      expect(can(null, action)).toBe(false);
    }
  });

  it('denies every action for an undefined role', () => {
    for (const action of ALL_ACTIONS) {
      expect(can(undefined as unknown as UserRole | null, action)).toBe(false);
    }
  });

  it('never throws on an unmapped role string (it is exported)', () => {
    expect(() => can('admin' as UserRole, 'view')).not.toThrow();
    expect(() => can('superuser' as UserRole, 'delete')).not.toThrow();
  });

  it('denies an unmapped role rather than throwing or allowing', () => {
    expect(can('admin' as UserRole, 'view')).toBe(false);
    expect(can('admin' as UserRole, 'manageUsers')).toBe(false);
  });
});

describe('toUserRole() — never promotes an unknown value to owner', () => {
  it.each(['owner', 'manager', 'driver', 'viewer'] as const)(
    'passes through %s',
    (v) => {
      expect(toUserRole(v)).toBe(v);
    },
  );

  it.each(['admin', 'superuser', '', 'OWNER', ' owner', '0', null, undefined])(
    'maps %j to null',
    (value) => {
      expect(toUserRole(value)).toBeNull();
    },
  );

  it('an unknown role yields no privileges at all', () => {
    const role = toUserRole('admin');
    for (const action of ALL_ACTIONS) {
      expect(can(role, action)).toBe(false);
    }
  });
});

describe('escalation inversion — deactivating or deleting must revoke, not promote', () => {
  // The audited sub-path the previous audit missed: `session.tsx:52` maps a
  // disabled account onto the same `null` that `can()` reads as maximum
  // privilege, so the penalty for deactivation was ESCALATION.
  it('a deactivated role resolves to no privileges', () => {
    const stored = 'driver';
    const isActive = false;
    const effectiveRole = isActive ? toUserRole(stored) : null;
    expect(can(effectiveRole, 'delete')).toBe(false);
    expect(can(effectiveRole, 'manageUsers')).toBe(false);
  });

  it('a missing user resolves to no privileges', () => {
    // Expressed as a PARAMETER on purpose: a `const found: AppUser | null = null`
    // is narrowed by control-flow analysis to literal `null`, so `found?.role`
    // becomes `never` and the assertion would pass vacuously.
    const grantedFor = (found: AppUser | null) =>
      ALL_ACTIONS.filter((a) => can(found?.role ?? null, a));

    expect(grantedFor(null)).toEqual([]);
  });

  it('a present user is granted exactly their role', () => {
    const grantedFor = (found: AppUser | null) =>
      ALL_ACTIONS.filter((a) => can(found?.role ?? null, a));

    const viewer = {
      id: 2,
      name: 'V',
      role: 'viewer' as const,
      pin: null,
      isActive: true,
      createdAt: '',
    };
    expect(grantedFor(viewer)).toEqual(['view']);
  });
});

describe('user CRUD — no authorization below the UI layer', () => {
  // These guard the *interface* the fix must adopt: db-layer functions should
  // refuse to act without an authorised actor. Currently they have no actor
  // parameter at all, which is why the UI check is the only control.
  it('createUser does not persist an unvalidated role as owner', async () => {
    const db = openTestDatabase();
    await db.execAsync(USERS_SCHEMA);
    await createUser(db, {
      name: 'Mallory',
      role: 'admin' as UserRole, // must not survive as owner
      pin: null,
    });
    const stored = await db.getFirstAsync<{ role: string }>(
      "SELECT role FROM users WHERE name = 'Mallory'",
    );
    // After the fix this must never be 'owner' and never grant privileges.
    expect(stored?.role).not.toBe('owner');
  });
});

describe('lockout safety', () => {
  // A fix that simply flips `can(null)` to false would lock out every existing
  // single-user install. The session integration test guards the behaviour;
  // these assert the underlying data survives.
  it('the default owner row exists and is active', async () => {
    const db = openTestDatabase();
    await initializeDatabase(db);
    const owner = await db.getFirstAsync<{
      id: number;
      role: string;
      is_active: number;
    }>("SELECT id, role, is_active FROM users WHERE role = 'owner'");
    expect(owner).not.toBeNull();
    expect(owner?.is_active).toBe(1);
  });

  it('deleteUser refuses to remove the last owner', async () => {
    const db = openTestDatabase();
    await db.execAsync(USERS_SCHEMA);
    await db.runAsync(
      "INSERT INTO users (name, role, pin, is_active) VALUES ('Owner','owner',NULL,1)",
    );
    await deleteUser(db, 1);
    const left = await db.getFirstAsync<{ c: number }>(
      'SELECT COUNT(*) AS c FROM users',
    );
    expect(left?.c).toBe(1);
  });

  it('updateUser refuses to demote the last owner', async () => {
    const db = openTestDatabase();
    await db.execAsync(USERS_SCHEMA);
    await db.runAsync(
      "INSERT INTO users (name, role, pin, is_active) VALUES ('Owner','owner',NULL,1)",
    );
    await updateUser(db, 1, { name: 'Owner', role: 'viewer' });
    const after = await db.getFirstAsync<{ role: string }>(
      'SELECT role FROM users WHERE id = 1',
    );
    expect(after?.role).toBe('owner');
  });
});
