/**
 * Flutter migration exporter (not a regression test).
 *
 * Runs the REAL legacy `initializeDatabase` on a fresh file-backed SQLite DB
 * and writes, into the Flutter project's fixtures:
 *   - test/fixtures/legacy/schema.sql   final DDL as SQLite stores it
 *   - test/fixtures/legacy/seed.json    rows the legacy boot seeds
 *   - test/fixtures/legacy/fresh_install.db  the DB file itself
 *
 * The Flutter app's drift schema and its legacy-bootstrap migration are
 * checked against these files. Re-run only when the legacy schema changes:
 *   npx jest test/migration-export
 */
import fs from 'node:fs';
import path from 'node:path';

import { initializeDatabase } from '@/db/database';
import { openTestDatabase } from '../support/sqlite-adapter';

const OUT = path.resolve(__dirname, '../../../test/fixtures/legacy');

it('exports the legacy schema for the Flutter migration', async () => {
  fs.mkdirSync(OUT, { recursive: true });
  const dbFile = path.join(OUT, 'fresh_install.db');
  for (const f of [dbFile, `${dbFile}-wal`, `${dbFile}-shm`]) {
    fs.rmSync(f, { force: true });
  }
  const db = openTestDatabase(dbFile);
  await initializeDatabase(db);

  const objects = db.__raw
    .prepare(
      `SELECT type, name, sql FROM sqlite_master
       WHERE sql IS NOT NULL AND name NOT LIKE 'sqlite_%'
       ORDER BY CASE type WHEN 'table' THEN 0 WHEN 'index' THEN 1 ELSE 2 END, name`,
    )
    .all() as { type: string; name: string; sql: string }[];
  fs.writeFileSync(
    path.join(OUT, 'schema.sql'),
    objects.map((o) => `${o.sql};`).join('\n\n') + '\n',
  );

  const seed: Record<string, unknown[]> = {};
  for (const o of objects.filter((x) => x.type === 'table')) {
    const rows = db.__raw.prepare(`SELECT * FROM "${o.name}"`).all();
    if (rows.length) seed[o.name] = rows;
  }
  fs.writeFileSync(
    path.join(OUT, 'seed.json'),
    JSON.stringify(seed, null, 2) + '\n',
  );
  db.__raw.exec('PRAGMA wal_checkpoint(TRUNCATE); PRAGMA journal_mode = DELETE;');
  db.__raw.close();

  expect(objects.filter((o) => o.type === 'table').length).toBeGreaterThan(20);
});
