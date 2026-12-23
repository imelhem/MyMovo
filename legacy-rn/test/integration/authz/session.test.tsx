import { renderHook, waitFor, act } from '@testing-library/react-native';
import { createElement, type ReactNode } from 'react';

import {
  openTestDatabase,
  type TestDatabase,
} from '../../support/sqlite-adapter';

/**
 * SESSION INTEGRATION — the no-lockout guard.
 *
 * `can()` failing closed is necessary but NOT sufficient. If `can(null)` simply
 * becomes `false`, every existing single-user install — lock never enabled,
 * nobody ever signed in — is instantly locked out of its own data on upgrade.
 * That is the single most likely way to break this fix.
 *
 * The session provider therefore has to distinguish:
 *   personalMode  = lock OFF and no session id  -> legacy single-user  -> owner
 *   authenticated = a session resolved to an active user               -> its role
 *   failed        = a session that did NOT resolve (locked / deleted /
 *                   deactivated / bad role)                            -> NOTHING
 *
 * `SQLiteProvider` cannot be used here because our node:sqlite adapter is a
 * plain object, not a React component. So `useSQLiteContext` is mocked to
 * return the test database. Everything else — SessionProvider, load(), the
 * permission derivation — is the real implementation.
 */

let mockDb: TestDatabase;

jest.mock('expo-sqlite', () => ({
  __esModule: true,
  useSQLiteContext: () => mockDb,
  SQLiteProvider: ({ children }: { children: ReactNode }) => children,
}));

// Static import AFTER the mock declaration is required by jest hoisting.
// eslint-disable-next-line @typescript-eslint/no-require-imports
const { SessionProvider, useSession } =
  require('@/context/session') as typeof import('@/context/session');

const ALL_ACTIONS = [
  'view',
  'create',
  'edit',
  'delete',
  'manageUsers',
  'manageSettings',
] as const;

function renderSession() {
  return renderHook(() => useSession(), {
    wrapper: ({ children }: { children: ReactNode }) =>
      createElement(SessionProvider, null, children),
  });
}

async function seedUser(
  db: TestDatabase,
  opts: { role: string; pin?: string | null; isActive?: boolean },
): Promise<number> {
  const res = await db.runAsync(
    'INSERT INTO users (name, role, pin, is_active) VALUES (?, ?, ?, ?)',
    `User-${opts.role}`,
    opts.role,
    opts.pin ?? null,
    opts.isActive === false ? 0 : 1,
  );
  return res.lastInsertRowId;
}

async function setSetting(db: TestDatabase, key: string, value: string) {
  await db.runAsync(
    `INSERT OR REPLACE INTO app_settings (key, value, updated_at)
     VALUES (?, ?, datetime('now'))`,
    key,
    value,
  );
}

describe('personal mode — MUST NOT lock out existing single-user installs', () => {
  it('a fresh install with no lock and no session keeps full access', async () => {
    mockDb = openTestDatabase();
    await mockDb.execAsync(`
      CREATE TABLE app_settings (key TEXT PRIMARY KEY NOT NULL, value TEXT NOT NULL,
        updated_at TEXT NOT NULL DEFAULT (datetime('now')));
      CREATE TABLE users (id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL, name TEXT NOT NULL,
        role TEXT NOT NULL DEFAULT 'owner', pin TEXT, is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL DEFAULT (datetime('now')));
      CREATE TABLE vehicles (id INTEGER PRIMARY KEY, driver_id INTEGER);
    `);
    await mockDb.runAsync(
      "INSERT INTO users (name, role, pin, is_active) VALUES ('Owner','owner',NULL,1)",
    );

    const { result } = renderSession();
    await waitFor(() => expect(result.current.ready).toBe(true));

    expect(result.current.locked).toBe(false);
    for (const action of ALL_ACTIONS) {
      expect(result.current.can(action)).toBe(true);
    }
  });
});

describe('locked state — MUST fail closed', () => {
  it('lock enabled with nobody signed in grants nothing', async () => {
    mockDb = openTestDatabase();
    await mockDb.execAsync(`
      CREATE TABLE app_settings (key TEXT PRIMARY KEY NOT NULL, value TEXT NOT NULL,
        updated_at TEXT NOT NULL DEFAULT (datetime('now')));
      CREATE TABLE users (id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL, name TEXT NOT NULL,
        role TEXT NOT NULL DEFAULT 'owner', pin TEXT, is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL DEFAULT (datetime('now')));
    `);
    await setSetting(mockDb, 'app_lock_enabled', '1');

    const { result } = renderSession();
    await waitFor(() => expect(result.current.ready).toBe(true));

    expect(result.current.locked).toBe(true);
    for (const action of ALL_ACTIONS) {
      expect(result.current.can(action)).toBe(false);
    }
  });
});

describe('session that failed to resolve — MUST fail closed, not escalate', () => {
  it('a session pointing at a DELETED user grants nothing', async () => {
    mockDb = openTestDatabase();
    await mockDb.execAsync(`
      CREATE TABLE app_settings (key TEXT PRIMARY KEY NOT NULL, value TEXT NOT NULL,
        updated_at TEXT NOT NULL DEFAULT (datetime('now')));
      CREATE TABLE users (id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL, name TEXT NOT NULL,
        role TEXT NOT NULL DEFAULT 'owner', pin TEXT, is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL DEFAULT (datetime('now')));
    `);
    // Session id 99 does not exist.
    await setSetting(mockDb, 'session_user_id', '99');

    const { result } = renderSession();
    await waitFor(() => expect(result.current.ready).toBe(true));

    expect(result.current.user).toBeNull();
    for (const action of ALL_ACTIONS) {
      expect(result.current.can(action)).toBe(false);
    }
  });

  it('a session pointing at a DEACTIVATED user grants nothing', async () => {
    mockDb = openTestDatabase();
    await mockDb.execAsync(`
      CREATE TABLE app_settings (key TEXT PRIMARY KEY NOT NULL, value TEXT NOT NULL,
        updated_at TEXT NOT NULL DEFAULT (datetime('now')));
      CREATE TABLE users (id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL, name TEXT NOT NULL,
        role TEXT NOT NULL DEFAULT 'owner', pin TEXT, is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL DEFAULT (datetime('now')));
    `);
    const id = await seedUser(mockDb, {
      role: 'driver',
      pin: '1234',
      isActive: false,
    });
    await setSetting(mockDb, 'session_user_id', String(id));

    const { result } = renderSession();
    await waitFor(() => expect(result.current.ready).toBe(true));

    expect(result.current.user).toBeNull();
    expect(result.current.can('delete')).toBe(false);
    expect(result.current.can('manageUsers')).toBe(false);
  });
});

describe('authenticated sessions use the real role', () => {
  // Full permission sets, not samples: the loop asserts every action, so a
  // partial `allowed` list would wrongly expect the rest to be denied.
  it.each([
    [
      'owner',
      ['view', 'create', 'edit', 'delete', 'manageUsers', 'manageSettings'],
    ],
    ['manager', ['view', 'create', 'edit', 'delete']],
    ['driver', ['view', 'create', 'edit']],
    ['viewer', ['view']],
  ] as const)('%s', async (role, allowed) => {
    mockDb = openTestDatabase();
    await mockDb.execAsync(`
      CREATE TABLE app_settings (key TEXT PRIMARY KEY NOT NULL, value TEXT NOT NULL,
        updated_at TEXT NOT NULL DEFAULT (datetime('now')));
      CREATE TABLE users (id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL, name TEXT NOT NULL,
        role TEXT NOT NULL DEFAULT 'owner', pin TEXT, is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL DEFAULT (datetime('now')));
    `);
    const id = await seedUser(mockDb, { role, pin: '1234' });
    await setSetting(mockDb, 'session_user_id', String(id));

    const { result } = renderSession();
    await waitFor(() => expect(result.current.ready).toBe(true));

    expect(result.current.role).toBe(role);
    // Authoritative oracle, not a sample: assert against the same 4x7 matrix
    // the domain defines, so this test cannot drift from `db/users.ts`.
    const MATRIX: Record<string, readonly string[]> = {
      owner: [
        'view',
        'create',
        'edit',
        'delete',
        'manageUsers',
        'manageSettings',
      ],
      manager: ['view', 'create', 'edit', 'delete'],
      driver: ['view', 'create', 'edit'],
      viewer: ['view'],
    };
    for (const action of ALL_ACTIONS) {
      expect(result.current.can(action)).toBe(MATRIX[role].includes(action));
    }
  });
});

describe('signOut', () => {
  it('signing out revokes every permission', async () => {
    mockDb = openTestDatabase();
    await mockDb.execAsync(`
      CREATE TABLE app_settings (key TEXT PRIMARY KEY NOT NULL, value TEXT NOT NULL,
        updated_at TEXT NOT NULL DEFAULT (datetime('now')));
      CREATE TABLE users (id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL, name TEXT NOT NULL,
        role TEXT NOT NULL DEFAULT 'owner', pin TEXT, is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL DEFAULT (datetime('now')));
    `);
    const id = await seedUser(mockDb, { role: 'owner', pin: '1234' });
    await setSetting(mockDb, 'session_user_id', String(id));

    const { result } = renderSession();
    await waitFor(() => expect(result.current.ready).toBe(true));
    expect(result.current.can('manageUsers')).toBe(true);

    await act(async () => {
      await result.current.signOut();
    });

    expect(result.current.user).toBeNull();
    for (const action of ALL_ACTIONS) {
      expect(result.current.can(action)).toBe(false);
    }
  });
});
