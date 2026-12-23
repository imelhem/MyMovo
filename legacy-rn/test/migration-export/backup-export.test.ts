/**
 * Flutter migration exporter (not a regression test).
 *
 * Writes `.mymovo` v1 backups produced by the REAL legacy code
 * (buildPayload + serializeBackup, @noble crypto) into the Flutter fixtures:
 *   test/fixtures/backup/v1_encrypted.mymovo
 *   test/fixtures/backup/v1_plain.mymovo
 *   test/fixtures/backup/v1_expected.json   password + expected row counts
 * The Flutter backup reader must decrypt them. Re-run only when the legacy
 * backup format changes:  npx jest test/migration-export
 */
import fs from 'node:fs';
import path from 'node:path';

import { buildPayload, serializeBackup } from '@/backup';
import { migratedDatabase, seedExpense, seedVehicle } from '../support/factory';

const OUT = path.resolve(__dirname, '../../../test/fixtures/backup');
// Non-ASCII on purpose: proves both sides UTF-8 encode the password.
const PASSWORD = 'Pässwörd-مرحبا-42';

it('exports v1 backup fixtures for the Flutter migration', async () => {
  fs.mkdirSync(OUT, { recursive: true });
  const db = await migratedDatabase();
  const vehicleId = await seedVehicle(db, {
    name: 'Hilux — فريق ١',
    make: 'Toyota',
    model: 'Hilux',
    odometer: 120500,
  });
  await seedExpense(db, { vehicleId, category: 'Tolls', amount: 12.5 });
  await db.runAsync(
    `INSERT INTO fuel_logs (vehicle_id, date, odometer, liters, cost, full_tank)
     VALUES (?, '2026-12-01', 120400, 64.2, 98.73, 1)`,
    vehicleId,
  );

  const payload = await buildPayload(db);
  const encrypted = serializeBackup(payload, { encrypt: true, password: PASSWORD });
  const plain = serializeBackup(payload, { encrypt: false });
  fs.writeFileSync(path.join(OUT, 'v1_encrypted.mymovo'), JSON.stringify(encrypted));
  fs.writeFileSync(path.join(OUT, 'v1_plain.mymovo'), JSON.stringify(plain));

  const counts: Record<string, number> = {};
  for (const [table, rows] of Object.entries(payload.tables)) {
    counts[table] = rows.length;
  }
  fs.writeFileSync(
    path.join(OUT, 'v1_expected.json'),
    JSON.stringify(
      { password: PASSWORD, vehicleName: 'Hilux — فريق ١', tableRowCounts: counts },
      null,
      2,
    ) + '\n',
  );
  expect(encrypted.encrypted).toBe(true);
});
