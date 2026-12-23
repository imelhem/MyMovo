import { Platform } from 'react-native';
import { openDatabaseAsync, type SQLiteDatabase } from 'expo-sqlite';

const scopes = new WeakSet<SQLiteDatabase>();
const queues = new WeakMap<SQLiteDatabase, Promise<void>>();
let sequence = 0;
export class LogNotFoundError extends Error {
  constructor() {
    super('Log no longer exists');
  }
}

/** Pass the supplied handle to every nested writer; never start a nested BEGIN. */
export async function withLogTransaction<T>(
  db: SQLiteDatabase,
  work: (tx: SQLiteDatabase) => Promise<T>,
): Promise<T> {
  if (scopes.has(db)) return work(db);
  const previous = queues.get(db) ?? Promise.resolve();
  let release!: () => void;
  const turn = new Promise<void>((resolve) => {
    release = resolve;
  });
  queues.set(db, turn);
  await previous;
  try {
    let result!: T;
    if (
      Platform?.OS !== 'web' &&
      typeof db.withExclusiveTransactionAsync === 'function'
    ) {
      // Use a dedicated native connection. Unlike the convenience exclusive
      // API, this lets us enable connection-local foreign keys BEFORE BEGIN.
      const split = db.databasePath.lastIndexOf('/');
      const tx = await openDatabaseAsync(
        db.databasePath.slice(split + 1),
        { ...db.options, useNewConnection: true },
        db.databasePath.slice(0, split),
      );
      let began = false;
      try {
        await tx.execAsync(
          'PRAGMA foreign_keys = ON; PRAGMA busy_timeout = 3000;',
        );
        await tx.execAsync('BEGIN IMMEDIATE');
        began = true;
        scopes.add(tx);
        result = await work(tx);
        await tx.execAsync('COMMIT');
        began = false;
      } catch (error) {
        if (began) await tx.execAsync('ROLLBACK');
        throw error;
      } finally {
        scopes.delete(tx);
        // Cleanup failure must not turn an already committed save into a
        // reported failure that invites a duplicate retry.
        try {
          await tx.closeAsync();
        } catch (error) {
          console.error('Log connection cleanup failed:', error);
        }
      }
    } else {
      // Web has no exclusive API. Serialize log writes and use a savepoint,
      // which also composes safely with an existing caller transaction.
      const name = `log_save_${++sequence}`;
      const tx = new Proxy(db, {
        get(target, key) {
          const value = Reflect.get(target, key, target);
          return typeof value === 'function' ? value.bind(target) : value;
        },
      });
      scopes.add(tx);
      await db.execAsync(`SAVEPOINT ${name}`);
      try {
        result = await work(tx);
        await db.execAsync(`RELEASE SAVEPOINT ${name}`);
      } catch (error) {
        await db.execAsync(`ROLLBACK TO SAVEPOINT ${name}`);
        await db.execAsync(`RELEASE SAVEPOINT ${name}`);
        throw error;
      } finally {
        scopes.delete(tx);
      }
    }
    return result;
  } finally {
    release();
    if (queues.get(db) === turn) queues.delete(db);
  }
}
