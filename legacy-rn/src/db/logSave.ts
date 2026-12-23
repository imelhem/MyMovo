import type { SQLiteDatabase } from 'expo-sqlite';
import { withLogTransaction } from './logTransaction';

/** Recheck current session permissions after waiting for another save. */
export function saveAuthorizedLog<T>(
  db: SQLiteDatabase,
  authorize: () => boolean,
  work: (tx: SQLiteDatabase) => Promise<T>,
): Promise<T> {
  if (!authorize()) return Promise.reject(new Error('Log permission denied'));
  return withLogTransaction(db, async (tx) => {
    if (!authorize()) throw new Error('Log permission denied');
    const result = await work(tx);
    if (!authorize()) throw new Error('Log permission denied');
    return result;
  });
}
