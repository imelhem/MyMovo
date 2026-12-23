/* global jest, beforeEach, afterEach, describe, it, expect */
import { mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { initializeDatabase } from '@/db/database';
import { initializeDatabaseForStartup } from '@/db/startup';
import {
  openTestDatabase,
  closeTestDatabase,
  type TestDatabase,
} from '../../support/sqlite-adapter';

// Characterization tests: expected failures document current behavior, not fixes.
// File-backed cases use real SQLite files; only delays/faults are injected.
let directory: string;
let databases: TestDatabase[];
function open(name = ':memory:') {
  const db = openTestDatabase(name);
  databases.push(db);
  db.closeAsync = jest.fn(async () => closeTestDatabase(db));
  return db;
}
async function vehicle(db: TestDatabase, driverId: number | null = null) {
  await db.runAsync(
    "INSERT INTO vehicles (make, model, driver_id) VALUES ('Toyota', 'Corolla', ?)",
    driverId,
  );
}
beforeEach(() => {
  directory = mkdtempSync(join(tmpdir(), 'vehico-startup-'));
  databases = [];
});
afterEach(() => {
  for (const db of databases) closeTestDatabase(db);
  rmSync(directory, { recursive: true, force: true });
});

describe('startup failure simulations against real SQLite', () => {
  it('fresh install and ten consecutive boots preserve user data', async () => {
    const db = open(join(directory, 'healthy.db'));
    await initializeDatabaseForStartup(db);
    await vehicle(db);
    for (let boot = 0; boot < 10; boot++)
      await initializeDatabaseForStartup(db);
    expect(
      await db.getFirstAsync('SELECT COUNT(*) AS c FROM vehicles'),
    ).toEqual({ c: 1 });
    expect(await db.getFirstAsync('SELECT COUNT(*) AS c FROM users')).toEqual({
      c: 1,
    });
  });

  it('valid driver assignments survive startup', async () => {
    const db = open();
    await initializeDatabase(db);
    await db.runAsync(
      "INSERT INTO drivers (id, name) VALUES (99, 'Valid driver')",
    );
    await vehicle(db, 99);
    await initializeDatabaseForStartup(db);
    expect(
      await db.getFirstAsync('SELECT driver_id FROM vehicle_drivers'),
    ).toEqual({ driver_id: 99 });
  });

  it('orphaned legacy driver reference causes persistent startup failure, not corruption', async () => {
    const path = join(directory, 'orphan.db');
    const db = open(path);
    await initializeDatabase(db);
    // vehicles.driver_id has no FK, so this is accepted even with FK enforcement ON.
    await vehicle(db, 999);
    await expect(initializeDatabaseForStartup(db)).rejects.toThrow(
      /FOREIGN KEY constraint failed/,
    );
    expect(db.closeAsync).toHaveBeenCalledTimes(1);
    const reopened = open(path);
    expect(await reopened.getFirstAsync('PRAGMA integrity_check')).toEqual({
      integrity_check: 'ok',
    });
    expect(
      await reopened.getFirstAsync('SELECT COUNT(*) AS c FROM vehicles'),
    ).toEqual({ c: 1 });
    await expect(initializeDatabaseForStartup(reopened)).rejects.toThrow(
      /FOREIGN KEY constraint failed/,
    );
  });

  it('repairing only the invalid assignment allows startup without deleting the vehicle', async () => {
    const db = open();
    await initializeDatabase(db);
    await vehicle(db, 999);
    await expect(initializeDatabase(db)).rejects.toThrow(/FOREIGN KEY/);
    await db.runAsync(
      'UPDATE vehicles SET driver_id = NULL WHERE driver_id = 999',
    );
    await initializeDatabaseForStartup(db);
    expect(
      await db.getFirstAsync('SELECT COUNT(*) AS c FROM vehicles'),
    ).toEqual({ c: 1 });
  });

  it('a second connection holding a write lock defeats both startup attempts', async () => {
    const path = join(directory, 'locked.db');
    const owner = open(path);
    await initializeDatabase(owner);
    const contender = open(path);
    const exec = contender.execAsync.bind(contender);
    // Keep actual lock semantics, shorten the production 3s busy wait for tests.
    jest
      .spyOn(contender, 'execAsync')
      .mockImplementation((sql) =>
        exec(sql.includes('busy_timeout') ? 'PRAGMA busy_timeout = 1' : sql),
      );
    const transactions = jest.spyOn(contender, 'withTransactionAsync');
    await owner.execAsync('BEGIN IMMEDIATE');
    try {
      await expect(initializeDatabaseForStartup(contender)).rejects.toThrow(
        /locked/,
      );
      expect(transactions).toHaveBeenCalledTimes(2);
    } finally {
      await owner.execAsync('ROLLBACK');
    }
    await initializeDatabaseForStartup(open(path));
  });

  it('temporary contention released before the second attempt recovers', async () => {
    const db = open();
    const transaction = db.withTransactionAsync.bind(db);
    jest
      .spyOn(db, 'withTransactionAsync')
      .mockRejectedValueOnce(new Error('database is locked'))
      .mockImplementation(transaction);
    await initializeDatabaseForStartup(db);
    expect(db.closeAsync).not.toHaveBeenCalled();
  });

  it('interrupted migration rolls back and the same file recovers on reopen', async () => {
    const path = join(directory, 'interrupted.db');
    const db = open(path);
    const run = db.runAsync.bind(db);
    jest.spyOn(db, 'runAsync').mockImplementation(async (sql, ...params) => {
      if (sql.includes('INSERT INTO checklist_template_items'))
        throw new Error('simulated interruption');
      return run(sql, ...params);
    });
    await expect(initializeDatabaseForStartup(db)).rejects.toThrow(
      'simulated interruption',
    );
    const reopened = open(path);
    await initializeDatabaseForStartup(reopened);
    expect(
      await reopened.getFirstAsync(
        'SELECT COUNT(*) AS c FROM checklist_templates',
      ),
    ).toEqual({ c: 4 });
  });

  it('a malformed existing schema fails differently from a damaged database file', async () => {
    const db = open();
    await db.execAsync('CREATE TABLE fuel_logs (id INTEGER PRIMARY KEY)');
    await expect(initializeDatabaseForStartup(db)).rejects.toThrow(
      /vehicle_id/,
    );
    const path = join(directory, 'invalid.db');
    writeFileSync(path, 'This is not a SQLite database');
    const damaged = open(path);
    await expect(initializeDatabaseForStartup(damaged)).rejects.toThrow(
      /not a database/,
    );
  });

  it('exhausted SQLite page capacity aborts startup with a storage error', async () => {
    const db = open(join(directory, 'full.db'));
    // Real SQLite allocation failure, not a mocked exception or filled host disk.
    await db.execAsync('PRAGMA max_page_count = 1');
    await expect(initializeDatabaseForStartup(db)).rejects.toThrow(/full/);
    expect(db.closeAsync).toHaveBeenCalledTimes(1);
  });

  it('read-only storage prevents startup even for an already initialized schema', async () => {
    const db = open();
    await initializeDatabase(db);
    await db.execAsync('PRAGMA query_only = ON');
    await expect(initializeDatabaseForStartup(db)).rejects.toThrow(/readonly/);
  });
});
