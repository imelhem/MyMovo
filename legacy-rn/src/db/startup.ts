import type { SQLiteDatabase } from 'expo-sqlite';

import { initializeDatabase } from '@/db/database';

/** SQLiteProvider does not close the connection when onInit rejects. */
export async function initializeDatabaseForStartup(
  db: SQLiteDatabase,
): Promise<void> {
  try {
    try {
      await initializeDatabase(db);
    } catch (error) {
      const message = error instanceof Error ? error.message : String(error);
      if (
        !/SQLITE_BUSY|SQLITE_LOCKED|database (?:is )?(?:locked|busy)/i.test(
          message,
        )
      ) {
        throw error;
      }
      // The transaction has rolled back. Retry temporary contention once;
      // permanent schema or storage failures must still reach the error UI.
      await initializeDatabase(db);
    }
  } catch (error) {
    await db.closeAsync().catch(() => {});
    throw error;
  }
}
