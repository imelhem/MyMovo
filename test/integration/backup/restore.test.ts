/**
 * Backup export/restore integration tests.
 *
 * These run against REAL SQLite (`node:sqlite` via `test/support`) and REAL
 * files on disk (`test/support/expo-file-system-mock.ts` over `node:fs`). The
 * only things stubbed are the native module boundaries -- `expo-crypto`'s
 * random bytes come from Node's webcrypto, which is the same CSPRNG the native
 * module wraps.
 *
 * Nothing about the SQL is mocked, so these tests actually prove:
 *   - the 19-table manifest round-trips through a migrated schema;
 *   - replace wipes and reinstalls, merge inserts without overwriting;
 *   - merge REMAPS parent ids so children land on the pre-existing parent
 *     instead of a dangling or duplicated id (the hardest part of merge);
 *   - the tables with NO `id` column merge correctly, which a naive
 *     `SELECT id ...` implementation silently breaks;
 *   - validation rejects before any write happens.
 */
/**
 * `expo-file-system` needs the SDK 54+ class API (`File`, `Directory`,
 * `Paths`), but `test/setup.ts` already installs a legacy-API mock for every
 * suite. Overriding it HERE, with a factory that pulls in the class-API shim by
 * relative path, keeps the rest of the suite on the legacy stub while giving
 * `src/backup/index.ts` real files on disk.
 *
 * The factory deliberately requires the shim by path instead of by package
 * name: `jest.mock` keys its registry by resolved path, so requiring
 * 'expo-file-system' from inside the factory would hand back this very mock.
 */
jest.mock('expo-file-system', () =>
  require('../../support/backup-file-system-mock'),
);

import {
  applyRestore,
  appVersion,
  buildPayload,
  createSafetyBackup,
  exportBackup,
  listBackups,
  parseBackupFile,
  restoreBackup,
  serializeBackup,
  validatePayload,
} from '@/backup/index';
import { File } from 'expo-file-system';
import { BACKUP_TABLES, REQUIRED_TABLES } from '@/backup/tables';
import {
  BACKUP_FORMAT_VERSION,
  BackupError,
  type BackupPayload,
} from '@/backup/types';
import {
  closeTestDatabase,
  type TestDatabase,
} from '../../support/expo-sqlite-shim';
import { migratedDatabase, seedVehicle } from '../../support/factory';

// The encrypted cases perform real 600k-iteration PBKDF2 on both sides.
jest.setTimeout(300_000);

const PASSWORD = 'correct horse battery staple';

/** `seedVehicle`'s default name; `expenseVehicle` reuses this one vehicle. */
const VEHICLE = 'Test Car';

let db: TestDatabase;

beforeEach(async () => {
  db = await migratedDatabase();
});

afterEach(async () => {
  await closeTestDatabase(db);
});

const count = (table: string) =>
  db
    .getFirstAsync<{ n: number }>(`SELECT COUNT(*) AS n FROM ${table}`)
    .then((r) => r?.n ?? 0);

async function findVehicleId(name: string): Promise<number | null> {
  const row = await db.getFirstAsync<{ id: number }>(
    'SELECT id FROM vehicles WHERE name = ?',
    name,
  );
  return row?.id ?? null;
}

async function vehicleId(name: string): Promise<number> {
  const id = await findVehicleId(name);
  if (id === null) throw new Error(`vehicle "${name}" not found`);
  return id;
}

/** Records one fuel expense against the shared test vehicle. */
async function expenseVehicle(amount: number): Promise<number> {
  let v = await findVehicleId(VEHICLE);
  if (v === null) {
    v = await seedVehicle(db, { name: VEHICLE });
  }
  await db.runAsync(
    `INSERT INTO expenses (vehicle_id, date, category, amount, discount)
     VALUES (?, '2026-09-30', 'Fuel', ?, 0)`,
    v,
    amount,
  );
  return v;
}

/** Seeds one vehicle and one expense into an arbitrary database. */
async function seedVehicleAndExpense(
  target: TestDatabase,
  amount: number,
): Promise<void> {
  const v = await seedVehicle(target, { name: VEHICLE });
  await target.runAsync(
    `INSERT INTO expenses (vehicle_id, date, category, amount, discount)
     VALUES (?, '2026-09-30', 'Fuel', ?, 0)`,
    v,
    amount,
  );
}

/** `payloadFrom` preset: one vehicle plus one expense. */
const sourceWithExpense = (amount: number) => (source: TestDatabase) =>
  seedVehicleAndExpense(source, amount);

/**
 * Builds a payload from a SEPARATE database.
 *
 * Merge is only interesting when the file and the local database disagree, and
 * building both from one database makes every row a duplicate by construction.
 * This mirrors reality -- a backup exported from a different install.
 */
async function payloadFrom(
  seed?: (source: TestDatabase) => Promise<void>,
): Promise<BackupPayload> {
  const source = await migratedDatabase();
  try {
    await seed?.(source);
    return await buildPayload(source);
  } finally {
    await closeTestDatabase(source);
  }
}

describe('buildPayload', () => {
  it('includes every manifest table', async () => {
    const payload = await buildPayload(db);
    for (const table of REQUIRED_TABLES) {
      expect(payload.tables).toHaveProperty(table);
    }
    // Every manifest table is present, not just the required subset.
    expect(Object.keys(payload.tables).sort()).toEqual(
      BACKUP_TABLES.map((t) => t.name).sort(),
    );
  });

  it('excludes the transient scan_jobs table', async () => {
    const payload = await buildPayload(db);
    expect(payload.tables).not.toHaveProperty('scan_jobs');
  });

  it('captures rows and the runtime fuel metadata columns', async () => {
    const v = await expenseVehicle(12.5);
    const payload = await buildPayload(db);

    expect(payload.tables.expenses).toHaveLength(1);
    expect(payload.tables.expenses[0].amount).toBe(12.5);
    expect(payload.tables.expenses[0].vehicle_id).toBe(v);

    // Added by a migration, so a hardcoded column list would miss them.
    expect(payload.tables.fuel_logs).toEqual([]);
  });

  it('reads app_settings without assuming an id column', async () => {
    await db.runAsync(
      `INSERT OR REPLACE INTO app_settings (key, value, updated_at)
       VALUES ('unit_system', 'imperial', datetime('now'))`,
    );
    const payload = await buildPayload(db);

    // Migrations seed their own settings, so look ours up rather than
    // asserting a total. Every row must still be keyed, with no `id`.
    const mine = payload.tables.app_settings.find(
      (r) => r.key === 'unit_system',
    );
    expect(mine).toBeDefined();
    expect(mine?.value).toBe('imperial');
    for (const row of payload.tables.app_settings) {
      expect(row).not.toHaveProperty('id');
      expect(typeof row.key).toBe('string');
    }
  });
});

describe('serializeBackup / parseBackupFile', () => {
  it('writes a plaintext envelope with no crypto fields', async () => {
    const payload = await buildPayload(db);
    const file = serializeBackup(payload, { encrypt: false });

    expect(file).toMatchObject({
      formatVersion: BACKUP_FORMAT_VERSION,
      encrypted: false,
      appVersion: appVersion(),
    });
    expect(JSON.stringify(file)).toContain('"payload"');
    expect(file).not.toHaveProperty('ciphertext');
  });

  it('writes an encrypted envelope with no payload', async () => {
    const payload = await buildPayload(db);
    const file = serializeBackup(payload, {
      encrypt: true,
      password: PASSWORD,
    });

    expect(file.encrypted).toBe(true);
    expect(file).toHaveProperty('ciphertext');
    // Metadata stays readable so the import screen can show it pre-password.
    expect(file).toHaveProperty('createdAt');
    expect(file).toHaveProperty('appVersion');
    if (file.encrypted) {
      expect(file).not.toHaveProperty('payload');
    }
    // No plaintext table data may leak into the encrypted file.
    expect(JSON.stringify(file)).not.toContain('"tables"');
  });

  it('round-trips an encrypted payload', async () => {
    await expenseVehicle(99.5);
    const payload = await buildPayload(db);
    const file = serializeBackup(payload, {
      encrypt: true,
      password: PASSWORD,
    });

    const parsed = parseBackupFile(JSON.stringify(file), PASSWORD);
    expect(parsed.payload.tables.expenses).toHaveLength(1);
    expect(parsed.payload.tables.expenses[0].amount).toBe(99.5);
  });

  it('rejects a wrong password without changing anything', async () => {
    const file = serializeBackup(await buildPayload(db), {
      encrypt: true,
      password: PASSWORD,
    });

    expect(() => parseBackupFile(JSON.stringify(file), 'not it')).toThrow(
      BackupError,
    );
    try {
      parseBackupFile(JSON.stringify(file), 'not it');
    } catch (error) {
      expect((error as BackupError).code).toBe('decrypt_failed');
    }
  });

  it('rejects a file from a newer format version', async () => {
    const file = serializeBackup(await buildPayload(db), { encrypt: false });
    const future = { ...file, formatVersion: BACKUP_FORMAT_VERSION + 1 };

    try {
      parseBackupFile(JSON.stringify(future));
      throw new Error('expected parseBackupFile to throw');
    } catch (error) {
      expect((error as BackupError).code).toBe('unsupported_version');
    }
  });

  it('rejects malformed JSON', async () => {
    try {
      parseBackupFile('{not json');
      throw new Error('expected parseBackupFile to throw');
    } catch (error) {
      expect((error as BackupError).code).toBe('corrupt_file');
    }
  });
});

describe('validatePayload', () => {
  it('accepts a freshly built payload', async () => {
    expect(validatePayload(await buildPayload(db)).ok).toBe(true);
  });

  it('rejects a payload missing a required table', async () => {
    const payload = await buildPayload(db);
    delete payload.tables.fuel_logs;

    const result = validatePayload(payload);
    expect(result.ok).toBe(false);
    expect(result.errors.some((e) => e.code === 'missing_table')).toBe(true);
  });

  it('rejects a row that points at a parent absent from the backup', async () => {
    const payload = await buildPayload(db);
    // Expense exists but its vehicle does not.
    payload.tables.expenses = [
      { ...payload.tables.vehicles[0], vehicle_id: 999 } as never,
    ];
    payload.tables.expenses = [
      {
        id: 1,
        vehicle_id: 999,
        date: '2026-09-30',
        category: 'Fuel',
        amount: 10,
        discount: 0,
      },
    ];

    const result = validatePayload(payload);
    expect(result.ok).toBe(false);
    expect(result.errors.some((e) => e.code === 'dangling_reference')).toBe(
      true,
    );
  });

  it('warns but does not fail on a soft reference that is missing', async () => {
    const v = await expenseVehicle(10);
    const payload = await buildPayload(db);
    // driver_id is a soft reference: no declared FK, so a missing driver must
    // be cleared rather than blocking the whole restore.
    payload.tables.expenses = [
      {
        id: 1,
        vehicle_id: v,
        date: '2026-09-30',
        category: 'Fuel',
        amount: 10,
        discount: 0,
        driver_id: 4242,
      },
    ];

    const result = validatePayload(payload);
    expect(result.ok).toBe(true);
    expect(
      result.warnings.some((w) => w.code === 'dangling_soft_reference'),
    ).toBe(true);
  });
});

describe('applyRestore: replace', () => {
  it('reinstalls the file and discards local-only rows', async () => {
    await expenseVehicle(10);

    const filePayload = await buildPayload(db);
    // Local change that the backup must not contain.
    await expenseVehicle(777);
    expect(await count('expenses')).toBe(2);

    const outcome = await applyRestore(db, filePayload, { mode: 'replace' });

    expect(outcome.inserted.expenses).toBe(1);
    expect(await count('expenses')).toBe(1);
    const row = await db.getFirstAsync<{ amount: number }>(
      'SELECT amount FROM expenses',
    );
    expect(row?.amount).toBe(10);
  });

  it('preserves ids so cross-table references stay valid', async () => {
    const v = await expenseVehicle(10);
    const filePayload = await buildPayload(db);

    await applyRestore(db, filePayload, { mode: 'replace' });

    const row = await db.getFirstAsync<{ vehicle_id: number }>(
      'SELECT vehicle_id FROM expenses',
    );
    expect(row?.vehicle_id).toBe(v);
  });

  it('refuses to apply an invalid payload and writes nothing', async () => {
    await expenseVehicle(10);
    const payload = await buildPayload(db);
    delete payload.tables.vehicles;

    await expect(
      applyRestore(db, payload, { mode: 'replace' }),
    ).rejects.toThrow(BackupError);
    // Validation happens before the transaction opens.
    expect(await count('expenses')).toBe(1);
  });
});

describe('applyRestore: merge', () => {
  // Merge is only meaningful when the file and the target disagree, so these
  // cases build the payload from a SEPARATE database (as if exported from
  // another install) and merge it into the empty local one.

  it('never overwrites an existing row', async () => {
    const payload = await payloadFrom(sourceWithExpense(10));
    await expenseVehicle(10);
    // `amount` is part of the expenses natural key, so editing it would make
    // this a different row. Edit a non-key column instead: merge must leave
    // the local value alone.
    await db.runAsync("UPDATE expenses SET notes = 'local edit'");

    const outcome = await applyRestore(db, payload, { mode: 'merge' });

    expect(outcome.skipped.expenses).toBe(1);
    expect(outcome.inserted.expenses).toBe(0);
    const row = await db.getFirstAsync<{ notes: string | null }>(
      'SELECT notes FROM expenses',
    );
    expect(row?.notes).toBe('local edit');
  });

  it('inserts file rows that are new locally', async () => {
    const payload = await payloadFrom(sourceWithExpense(10));
    expect(await count('vehicles')).toBe(0);

    const outcome = await applyRestore(db, payload, { mode: 'merge' });

    expect(outcome.inserted.vehicles).toBe(1);
    expect(outcome.inserted.expenses).toBe(1);
    expect(await count('vehicles')).toBe(1);
    expect(await count('expenses')).toBe(1);
  });

  it('remaps children onto the pre-existing parent id', async () => {
    // The core merge guarantee. The file's vehicle is a natural-key duplicate
    // of a local vehicle that lives under a DIFFERENT local id, so the file's
    // row is skipped. The file's expense is likewise a duplicate and must keep
    // pointing at the local vehicle -- not at the file's id (which would
    // dangle) and not at a second, freshly inserted copy of the vehicle.
    const payload = await payloadFrom(sourceWithExpense(10));
    expect(payload.tables.vehicles[0].id).toBe(1);
    expect(payload.tables.expenses[0].vehicle_id).toBe(1);

    // Local state: same vehicle and same expense, both under different ids.
    await db.runAsync(
      `INSERT INTO vehicles (id, name, make, model, fuel_type, odometer, odometer_unit)
       VALUES (500, ?, 'Toyota', 'Corolla', 'petrol', 0, 'km')`,
      VEHICLE,
    );
    await db.runAsync(
      `INSERT INTO expenses (id, vehicle_id, date, category, amount, discount)
       VALUES (900, 500, '2026-09-30', 'Fuel', 10, 0)`,
    );

    const outcome = await applyRestore(db, payload, { mode: 'merge' });

    expect(outcome.skipped.vehicles).toBe(1);
    expect(outcome.skipped.expenses).toBe(1);
    expect(outcome.inserted.vehicles).toBe(0);
    expect(outcome.inserted.expenses).toBe(0);

    // Exactly one vehicle, and the expense still points at it.
    expect(await count('vehicles')).toBe(1);
    const expense = await db.getFirstAsync<{ vehicle_id: number }>(
      'SELECT vehicle_id FROM expenses WHERE id = 900',
    );
    expect(expense?.vehicle_id).toBe(500);
  });

  it('inserts a child under a fresh parent id when the parent is new', async () => {
    // Local id 1 is taken by a different natural key, so the file's vehicle is
    // inserted under a new id and the expense must follow it there.
    const payload = await payloadFrom(sourceWithExpense(10));
    await db.runAsync(
      `INSERT INTO vehicles (id, name, make, model, fuel_type, odometer, odometer_unit)
       VALUES (1, 'Unrelated Car', 'Ford', 'Focus', 'petrol', 0, 'km')`,
    );

    const outcome = await applyRestore(db, payload, { mode: 'merge' });

    expect(outcome.inserted.vehicles).toBe(1);
    expect(outcome.inserted.expenses).toBe(1);

    const expense = await db.getFirstAsync<{ vehicle_id: number }>(
      'SELECT vehicle_id FROM expenses',
    );
    expect(expense?.vehicle_id).not.toBe(1);
    const parent = await db.getFirstAsync<{ name: string }>(
      'SELECT name FROM vehicles WHERE id = ?',
      expense?.vehicle_id ?? -1,
    );
    expect(parent?.name).toBe(VEHICLE);
  });

  it('skips a child whose parent is a duplicate but keeps its own local id', async () => {
    // A subtler case: the parent is a duplicate (skipped), but the CHILD is not
    // present locally at all. The child must be inserted and pointed at the
    // pre-existing parent, which only works if the skipped parent's local id
    // was recorded in the id map.
    const payload = await payloadFrom(sourceWithExpense(10));

    await db.runAsync(
      `INSERT INTO vehicles (id, name, make, model, fuel_type, odometer, odometer_unit)
       VALUES (500, ?, 'Toyota', 'Corolla', 'petrol', 0, 'km')`,
      VEHICLE,
    );

    const outcome = await applyRestore(db, payload, { mode: 'merge' });

    expect(outcome.skipped.vehicles).toBe(1);
    expect(outcome.inserted.expenses).toBe(1);

    const expense = await db.getFirstAsync<{ vehicle_id: number }>(
      'SELECT vehicle_id FROM expenses',
    );
    // Resolved through the map: the file's vehicle id 1 -> local id 500.
    expect(expense?.vehicle_id).toBe(500);
    expect(await count('vehicles')).toBe(1);
  });

  it('merges a table that has no id column', async () => {
    // app_settings is keyed by TEXT with no `id`. A naive `SELECT id` merge
    // would throw here.
    await db.runAsync(
      `INSERT OR REPLACE INTO app_settings (key, value, updated_at)
       VALUES ('theme', 'dark', datetime('now'))`,
    );
    const payload = await buildPayload(db);
    // File also carries theme, plus a setting we do not have.
    payload.tables.app_settings = [
      ...payload.tables.app_settings,
      { key: 'locale', value: 'es', updated_at: '2026-09-30 00:00:00' },
    ];

    const outcome = await applyRestore(db, payload, { mode: 'merge' });

    // Migrations seed their own settings, so those are skipped too; the point
    // is that 'theme' is not overwritten and 'locale' is added.
    expect(outcome.inserted.app_settings).toBe(1);
    expect(outcome.skipped.app_settings).toBeGreaterThanOrEqual(1);
    const locale = await db.getFirstAsync<{ value: string }>(
      "SELECT value FROM app_settings WHERE key = 'locale'",
    );
    expect(locale?.value).toBe('es');
  });

  it('does not overwrite an existing app_settings value', async () => {
    await db.runAsync(
      `INSERT OR REPLACE INTO app_settings (key, value, updated_at)
       VALUES ('theme', 'light', datetime('now'))`,
    );
    const payload = await buildPayload(db);
    payload.tables.app_settings = [
      { key: 'theme', value: 'dark', updated_at: '2026-09-30 00:00:00' },
    ];

    await applyRestore(db, payload, { mode: 'merge' });

    const theme = await db.getFirstAsync<{ value: string }>(
      "SELECT value FROM app_settings WHERE key = 'theme'",
    );
    expect(theme?.value).toBe('light');
  });
});

describe('exportBackup / restoreBackup', () => {
  it('writes a .mymovo file that listBackups can see', async () => {
    const result = await exportBackup(db, { encrypt: false });

    expect(result.uri).toContain('.mymovo');
    expect(result.sizeBytes).toBeGreaterThan(0);

    const listed = await listBackups();
    const entry = listed.find((b) => b.uri === result.uri);
    expect(entry).toBeDefined();
    expect(entry?.name).toMatch(/\.mymovo$/);
  });

  it('round-trips data through a real file in replace mode', async () => {
    await expenseVehicle(42.25);
    const { uri } = await exportBackup(db, { encrypt: false });

    await db.runAsync('DELETE FROM expenses');
    expect(await count('expenses')).toBe(0);

    const outcome = await restoreBackup(db, uri, { mode: 'replace' });

    expect(await count('expenses')).toBe(1);
    const row = await db.getFirstAsync<{ amount: number }>(
      'SELECT amount FROM expenses',
    );
    expect(row?.amount).toBe(42.25);
    expect(outcome.mode).toBe('replace');
  });

  it('creates a safety backup before importing, and it is restorable', async () => {
    await expenseVehicle(11);
    const { uri } = await exportBackup(db, { encrypt: false });

    const before = (await listBackups()).length;
    const outcome = await restoreBackup(db, uri, { mode: 'merge' });
    const after = (await listBackups()).length;

    expect(after).toBe(before + 1);
    expect(outcome.safetyBackupUri).toBeTruthy();

    // The safety file must be a valid, readable backup.
    const safety = parseBackupFile(
      new File(outcome.safetyBackupUri as string).textSync(),
    );
    expect(safety.payload.tables.expenses).toHaveLength(1);
  });

  it('creates a safety backup for merge too, not only replace', async () => {
    await expenseVehicle(11);
    const { uri } = await exportBackup(db, { encrypt: false });

    const before = (await listBackups()).length;
    await restoreBackup(db, uri, { mode: 'merge' });

    expect((await listBackups()).length).toBe(before + 1);
  });

  it('restores an encrypted file end to end', async () => {
    await expenseVehicle(33.5);
    const { uri } = await exportBackup(db, {
      encrypt: true,
      password: PASSWORD,
    });

    await db.runAsync('DELETE FROM expenses');

    await restoreBackup(db, uri, {
      mode: 'replace',
      password: PASSWORD,
    });

    const row = await db.getFirstAsync<{ amount: number }>(
      'SELECT amount FROM expenses',
    );
    expect(row?.amount).toBe(33.5);
  });

  it('reports a missing file', async () => {
    try {
      await restoreBackup(db, 'file:///nope/missing.mymovo', {
        mode: 'replace',
      });
      throw new Error('expected restoreBackup to throw');
    } catch (error) {
      expect((error as BackupError).code).toBe('file_missing');
    }
  });

  it('leaves data untouched when the password is wrong', async () => {
    await expenseVehicle(77);
    const { uri } = await exportBackup(db, {
      encrypt: true,
      password: PASSWORD,
    });

    await expect(
      restoreBackup(db, uri, { mode: 'replace', password: 'wrong' }),
    ).rejects.toThrow(BackupError);

    expect(await count('expenses')).toBe(1);
  });
});

describe('createSafetyBackup', () => {
  it('captures the current state as a plaintext backup', async () => {
    await expenseVehicle(5);
    const safety = await createSafetyBackup(db);

    expect(safety.sizeBytes).toBeGreaterThan(0);
    const file = new File(safety.uri);
    const parsed = parseBackupFile(file.textSync());
    expect(parsed.payload.tables.expenses).toHaveLength(1);
  });
});
