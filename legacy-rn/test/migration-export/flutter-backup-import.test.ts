/**
 * Flutter migration check (not a regression test).
 *
 * Restores the `.mymovo` files the FLUTTER app wrote
 * (test/data/backup/flutter_files_test.dart in the repo root) with the REAL
 * legacy code, so a legacy hotfix build can still restore a backup made by
 * the Flutter app. Re-run after the Flutter fixtures change:
 *   npx jest test/migration-export/flutter-backup-import
 */
import fs from 'node:fs';
import path from 'node:path';

import { applyRestore, parseBackupFile, validatePayload } from '@/backup';
import { closeTestDatabase } from '../support/expo-sqlite-shim';
import { migratedDatabase } from '../support/factory';

jest.setTimeout(300_000);

const DIR = path.resolve(__dirname, '../../../test/fixtures/backup');
const expected = JSON.parse(
  fs.readFileSync(path.join(DIR, 'flutter_v1_expected.json'), 'utf8'),
) as {
  password: string;
  vehicleName: string;
  tableRowCounts: Record<string, number>;
};

it.each([
  ['flutter_v1_plain.mymovo', undefined],
  ['flutter_v1_encrypted.mymovo', expected.password],
])('legacy restores %s written by Flutter', async (name, password) => {
  const raw = fs.readFileSync(path.join(DIR, name), 'utf8');
  const { payload } = parseBackupFile(raw, password);
  expect(validatePayload(payload).ok).toBe(true);

  const db = await migratedDatabase();
  try {
    await applyRestore(db, payload, { mode: 'replace' });
    for (const [table, n] of Object.entries(expected.tableRowCounts)) {
      const row = await db.getFirstAsync<{ n: number }>(
        `SELECT COUNT(*) AS n FROM ${table}`,
      );
      expect([table, row?.n]).toEqual([table, n]);
    }
    const vehicle = await db.getFirstAsync<{ name: string }>(
      'SELECT name FROM vehicles',
    );
    expect(vehicle?.name).toBe(expected.vehicleName);
    const fuel = await db.getFirstAsync<{ liters: number; cost: number }>(
      'SELECT liters, cost FROM fuel_logs',
    );
    expect(fuel).toEqual({ liters: 64, cost: 98.73 });
  } finally {
    await closeTestDatabase(db);
  }
});
