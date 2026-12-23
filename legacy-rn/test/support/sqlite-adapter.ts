import { DatabaseSync } from 'node:sqlite';
import type { SQLiteDatabase, SQLiteVariadicBindParams } from 'expo-sqlite';

/**
 * Real-SQLite adapter aliased over `expo-sqlite` for tests.
 *
 * WHY THIS AND NOT A MOCK
 * ----------------------
 * The three audited bugs are all *data integrity* bugs that live in SQLite
 * semantics: CASCADE / PRAGMA behaviour, `PRAGMA table_info` introspection,
 * and a self-referencing `UPDATE` with a `MIN(id)` subquery. Mocking
 * `expo-sqlite` would let every one of those tests pass while the production
 * behaviour is broken. `node:sqlite` gives a real engine with real PRAGMA and
 * real foreign keys, for zero dependencies.
 *
 * This adapter implements EXACTLY the five methods used anywhere in `src/db`
 * (verified by grep): execAsync, getAllAsync, getFirstAsync, runAsync,
 * withTransactionAsync.
 *
 * Verified on Node 24.18.0 / SQLite 3.53.1.
 */

/** Bind values accepted by `node:sqlite`. `boolean` is NOT accepted. */
type Bindable = null | number | bigint | string | Uint8Array;

export type TestDatabase = SQLiteDatabase & {
  /** Escape hatch for assertions that need raw access (e.g. PRAGMA reads). */
  __raw: DatabaseSync;
};

const toBindable = (params: unknown[]): Bindable[] =>
  params.map((p) => {
    if (p === undefined || p === null) return null;
    if (typeof p === 'boolean') return p ? 1 : 0;
    if (
      typeof p === 'number' ||
      typeof p === 'bigint' ||
      typeof p === 'string'
    ) {
      return p;
    }
    if (p instanceof Uint8Array) return p;
    throw new TypeError(
      `Unsupported bind value of type "${typeof p}". ` +
        `Booleans must be converted to 0/1 by the caller.`,
    );
  });

/**
 * Open an isolated in-memory database. Every call returns a fresh, fully
 * independent schema — no cross-test leakage, and no filesystem I/O.
 *
 * NOTE: `StatementSync` has no explicit `close()` in Node 24; statements are
 * released with their wrapper by GC. Calling one is a TypeError, not a no-op.
 */
export function openTestDatabase(name = ':memory:'): TestDatabase {
  const raw = new DatabaseSync(name);

  const api = {
    __raw: raw,

    async execAsync(sql: string): Promise<void> {
      raw.exec(sql);
    },

    async getAllAsync<T = unknown>(
      sql: string,
      ...params: SQLiteVariadicBindParams
    ): Promise<T[]> {
      return raw.prepare(sql).all(...toBindable(params as unknown[])) as T[];
    },

    async getFirstAsync<T = unknown>(
      sql: string,
      ...params: SQLiteVariadicBindParams
    ): Promise<T | null> {
      const row = raw.prepare(sql).get(...toBindable(params as unknown[]));
      return (row as T | undefined) ?? null;
    },

    async runAsync(
      sql: string,
      ...params: SQLiteVariadicBindParams
    ): Promise<{ lastInsertRowId: number; changes: number }> {
      const res = raw.prepare(sql).run(...toBindable(params as unknown[]));
      return {
        // NOTE: node:sqlite spells this `lastInsertRowid` (lowercase "i"),
        // unlike expo-sqlite's `lastInsertRowId`. Getting this wrong yields
        // NaN silently — which is exactly what happened on first run.
        lastInsertRowId: Number(res.lastInsertRowid),
        changes: Number(res.changes),
      };
    },

    async withTransactionAsync<T>(fn: () => Promise<T> | T): Promise<T> {
      // NOTE: deliberately NOT wrapping PRAGMA statements. SQLite ignores
      // `PRAGMA foreign_keys` inside a transaction; the app sets it in
      // initializeDatabase, and tests must observe real behaviour.
      raw.exec('BEGIN');
      try {
        const result: T = await fn();
        raw.exec('COMMIT');
        return result;
      } catch (error) {
        raw.exec('ROLLBACK');
        throw error;
      }
    },
  };

  return api as unknown as TestDatabase;
}

/** Close a test database. Safe to call twice. */
export function closeTestDatabase(db: TestDatabase): void {
  try {
    db.__raw.close();
  } catch {
    /* already closed */
  }
}

/** Read a PRAGMA value as a plain object, e.g. `pragma(db, 'foreign_keys')`. */
export async function pragma<T = Record<string, unknown>>(
  db: TestDatabase,
  name: string,
): Promise<T> {
  // PRAGMA always returns a row, so the null case is unreachable in practice.
  return (await db.getFirstAsync<T>(`PRAGMA ${name}`)) as T;
}

/** Bind helper matching the app's own `input.isActive ? 1 : 0` convention. */
export const bit = (value: boolean | null | undefined): number =>
  value ? 1 : 0;
