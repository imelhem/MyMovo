import { initializeDatabase, DATABASE_NAME } from '@/db/database';
import { openTestDatabase, pragma } from '../../support/sqlite-adapter';
import {
  bareDatabase,
  expenseItemRows,
  expenseItemSum,
  seedExpense,
  seedExpenseItems,
} from '../../support/factory';

/**
 * SUITE 2 — MIGRATION SYSTEM
 *
 * Regression guard for the audited bug: an UNGUARDED boot-time UPDATE used a
 * legitimate business value (`amount = 0`) to detect "not yet migrated", so a
 * user who legitimately left the first category's cost blank had it silently
 * overwritten with the entire expense total on the next launch.
 *
 * These tests drive the REAL `initializeDatabase` against real SQLite rather
 * than re-stating its SQL. That matters: re-stating the SQL would let the test
 * pass while the shipped statement is wrong.
 */

describe('boot is idempotent', () => {
  it('rolls back interrupted first-install seeding and succeeds on retry', async () => {
    const db = openTestDatabase();
    const run = db.runAsync.bind(db);
    const failure = jest
      .spyOn(db, 'runAsync')
      .mockImplementation(async (sql, ...params) => {
        if (sql.includes('INSERT INTO checklist_template_items')) {
          throw new Error('Interrupted setup');
        }
        return run(sql, ...params);
      });

    await expect(initializeDatabase(db)).rejects.toThrow('Interrupted setup');
    expect(
      await db.getFirstAsync(
        "SELECT name FROM sqlite_master WHERE name = 'users'",
      ),
    ).toBeNull();
    failure.mockRestore();
    await initializeDatabase(db);

    expect(
      await db.getFirstAsync('SELECT COUNT(*) AS c FROM checklist_templates'),
    ).toEqual({ c: 4 });
    expect(
      await db.getFirstAsync(
        'SELECT COUNT(*) AS c FROM checklist_template_items',
      ),
    ).toEqual({ c: 26 });
    expect(await db.getFirstAsync('SELECT COUNT(*) AS c FROM users')).toEqual({
      c: 1,
    });
  });

  it('running initializeDatabase twice produces an identical schema', async () => {
    const db = openTestDatabase();

    await initializeDatabase(db);
    const first = await db.getAllAsync<{
      type: string;
      name: string;
      sql: string | null;
    }>(
      "SELECT type, name, sql FROM sqlite_master WHERE name NOT LIKE 'sqlite_%' ORDER BY type, name",
    );

    await initializeDatabase(db);
    const second = await db.getAllAsync<{
      type: string;
      name: string;
      sql: string | null;
    }>(
      "SELECT type, name, sql FROM sqlite_master WHERE name NOT LIKE 'sqlite_%' ORDER BY type, name",
    );

    expect(second).toEqual(first);
    expect(first.length).toBeGreaterThan(20);
  });

  it('a second boot does not duplicate seeded rows', async () => {
    const db = openTestDatabase();
    await initializeDatabase(db);

    const templates1 = await db.getFirstAsync<{ c: number }>(
      'SELECT COUNT(*) AS c FROM checklist_templates',
    );
    await initializeDatabase(db);
    const templates2 = await db.getFirstAsync<{ c: number }>(
      'SELECT COUNT(*) AS c FROM checklist_templates',
    );
    const items1 = await db.getFirstAsync<{ c: number }>(
      'SELECT COUNT(*) AS c FROM checklist_template_items',
    );
    await initializeDatabase(db);
    const items2 = await db.getFirstAsync<{ c: number }>(
      'SELECT COUNT(*) AS c FROM checklist_template_items',
    );

    expect(templates2?.c).toBe(templates1?.c);
    expect(items2?.c).toBe(items1?.c);
  });

  it('seeds exactly one default owner and does not add more', async () => {
    const db = openTestDatabase();
    await initializeDatabase(db);
    await initializeDatabase(db);

    const owners = await db.getAllAsync<{
      id: number;
      name: string;
      role: string;
      pin: string | null;
    }>("SELECT id, name, role, pin FROM users WHERE role = 'owner'");
    expect(owners).toHaveLength(1);
    expect(owners[0].name).toBe('Owner');
    expect(owners[0].pin).toBeNull(); // documents: no credential required by default
  });
});

describe('PRAGMA foreign_keys is actually enforced', () => {
  // Guards a load-bearing assumption. If this fails, every ON DELETE CASCADE
  // in the schema is decorative and deleteVehicle orphans 8 tables.
  it('is ON after initializeDatabase', async () => {
    const db = openTestDatabase();
    await initializeDatabase(db);
    const fk = await pragma<{ foreign_keys: number }>(db, 'foreign_keys');
    expect(fk.foreign_keys).toBe(1);
  });

  it('deleting a vehicle cascades to its fuel logs and expenses', async () => {
    const db = openTestDatabase();
    await initializeDatabase(db);

    const vehicleId = await db
      .runAsync(
        "INSERT INTO vehicles (make, model) VALUES ('Toyota','Corolla')",
      )
      .then((r) => r.lastInsertRowId);
    await db.runAsync(
      'INSERT INTO fuel_logs (vehicle_id, liters, cost) VALUES (?, ?, ?)',
      vehicleId,
      10,
      35,
    );
    await db.runAsync(
      'INSERT INTO expenses (vehicle_id, category, amount) VALUES (?, ?, ?)',
      vehicleId,
      'Fuel',
      35,
    );

    await db.runAsync('DELETE FROM vehicles WHERE id = ?', vehicleId);

    const fuel = await db.getFirstAsync<{ c: number }>(
      'SELECT COUNT(*) AS c FROM fuel_logs',
    );
    const expenses = await db.getFirstAsync<{ c: number }>(
      'SELECT COUNT(*) AS c FROM expenses',
    );
    expect(fuel?.c).toBe(0);
    expect(expenses?.c).toBe(0);
  });
});

describe('boot-time data rewrite: legitimate zeros must survive', () => {
  // THE REGRESSION. Reproduces the audited bug end-to-end through the real
  // boot path: a multi-category expense whose FIRST item is legitimately 0
  // (the user left that cost blank) must not be overwritten with the parent total.
  it('does not overwrite a legitimate zero on the first item of a multi-item expense', async () => {
    const db = await bareDatabase();
    // Parent total 100. User selected ['Warranty','Labour'], filled Labour only.
    const expenseId = await seedExpense(db, {
      category: 'Warranty',
      amount: 100,
    });
    await seedExpenseItems(db, expenseId, [
      { category: 'Warranty', amount: 0 }, // MIN(id) row, legitimately blank
      { category: 'Labour', amount: 100 },
    ]);

    await initializeDatabase(db);

    const rows = await expenseItemRows(db, expenseId);
    expect(rows[0].amount).toBe(0); // unchanged
    expect(rows[1].amount).toBe(100);
    expect(await expenseItemSum(db, expenseId)).toBe(100);
  });

  it('does not corrupt a three-category expense with a blank first item', async () => {
    const db = await bareDatabase();
    const expenseId = await seedExpense(db, { category: 'Fee', amount: 90 });
    await seedExpenseItems(db, expenseId, [
      { category: 'Fee', amount: 0 },
      { category: 'Parts', amount: 40 },
      { category: 'Labour', amount: 50 },
    ]);

    await initializeDatabase(db);

    expect(await expenseItemSum(db, expenseId)).toBe(90);
  });

  it('the parent expense amount is never mutated by the migration', async () => {
    const db = await bareDatabase();
    const expenseId = await seedExpense(db, {
      category: 'Warranty',
      amount: 100,
      discount: 5,
    });
    await seedExpenseItems(db, expenseId, [
      { category: 'Warranty', amount: 0 },
      { category: 'Labour', amount: 100 },
    ]);

    await initializeDatabase(db);

    const parent = await db.getFirstAsync<{ amount: number; discount: number }>(
      'SELECT amount, discount FROM expenses WHERE id = ?',
      expenseId,
    );
    expect(parent?.amount).toBe(100);
    expect(parent?.discount).toBe(5);
  });

  it('STILL backfills a single-item expense awaiting migration (the migration purpose)', async () => {
    // The guarded fix must not break the legacy migration's intent: an expense
    // with ONE not-yet-backfilled category should receive the parent amount.
    const db = await bareDatabase();
    const expenseId = await seedExpense(db, { category: 'Fuel', amount: 80 });
    await seedExpenseItems(db, expenseId, [{ category: 'Fuel', amount: 0 }]);

    await initializeDatabase(db);

    const rows = await expenseItemRows(db, expenseId);
    expect(rows[0].amount).toBe(80);
  });

  it('STILL backfills on a fresh install and is stable thereafter', async () => {
    const db = await bareDatabase();
    const expenseId = await seedExpense(db, { category: 'Fuel', amount: 80 });
    await seedExpenseItems(db, expenseId, [{ category: 'Fuel', amount: 0 }]);

    await initializeDatabase(db);
    expect((await expenseItemRows(db, expenseId))[0].amount).toBe(80);

    await initializeDatabase(db);
    await initializeDatabase(db);
    expect((await expenseItemRows(db, expenseId))[0].amount).toBe(80);
  });

  it('re-zeroing an item does not re-trigger a rewrite on a healthy multi-item expense', async () => {
    const db = await bareDatabase();
    const expenseId = await seedExpense(db, { category: 'Parts', amount: 100 });
    await seedExpenseItems(db, expenseId, [
      { category: 'Parts', amount: 70 },
      { category: 'Labour', amount: 30 },
    ]);

    await initializeDatabase(db);
    expect(await expenseItemSum(db, expenseId)).toBe(100);
  });

  it('the invariant holds: SUM(items) == amount + discount for every expense', async () => {
    const db = await bareDatabase();
    const cases = [
      {
        category: 'A',
        amount: 100,
        discount: 0,
        items: [
          { category: 'A', amount: 0 },
          { category: 'B', amount: 100 },
        ],
      },
      {
        // The app computes `total = itemsTotal - discount`
        // (src/app/expense-form.tsx:200-201), so a well-formed row has
        // SUM(items) == amount + discount. amount 60 + discount 10 requires the
        // items to sum to 70, not 60.
        category: 'C',
        amount: 60,
        discount: 10,
        items: [
          { category: 'C', amount: 0 },
          { category: 'D', amount: 70 },
        ],
      },
      {
        category: 'E',
        amount: 80,
        discount: 0,
        items: [{ category: 'E', amount: 80 }],
      },
    ];
    for (const c of cases) {
      const id = await seedExpense(db, {
        category: c.category,
        amount: c.amount,
        discount: c.discount,
      });
      await seedExpenseItems(db, id, c.items);
    }

    await initializeDatabase(db);

    const rows = await db.getAllAsync<{
      id: number;
      amount: number;
      discount: number;
    }>('SELECT id, amount, discount FROM expenses ORDER BY id');
    for (const row of rows) {
      expect(await expenseItemSum(db, row.id)).toBeCloseTo(
        row.amount + row.discount,
        6,
      );
    }
  });
});

describe('driver list migration', () => {
  it('migrates legacy data_lists drivers into the drivers table', async () => {
    const db = openTestDatabase();
    await initializeDatabase(db);
    // Legacy shape: drivers used to live in data_lists.
    await db.runAsync(
      "INSERT INTO data_lists (category, name) VALUES ('driver', 'Ahmed')",
    );

    await initializeDatabase(db);

    const drivers = await db.getAllAsync<{ name: string }>(
      'SELECT name FROM drivers',
    );
    expect(drivers.map((d) => d.name)).toContain('Ahmed');
    const left = await db.getFirstAsync<{ c: number }>(
      "SELECT COUNT(*) AS c FROM data_lists WHERE category = 'driver'",
    );
    expect(left?.c).toBe(0);
  });

  it('does not re-migrate or duplicate on subsequent boots', async () => {
    const db = openTestDatabase();
    await initializeDatabase(db);
    await db.runAsync(
      "INSERT INTO data_lists (category, name) VALUES ('driver', 'Sara')",
    );
    await initializeDatabase(db);
    await initializeDatabase(db);

    const sara = await db.getAllAsync<{ id: number }>(
      "SELECT id FROM drivers WHERE name = 'Sara'",
    );
    expect(sara).toHaveLength(1);
  });
});

describe('checklist seeding', () => {
  it('does NOT resurrect deleted defaults', async () => {
    // Currently fails: ensureChecklistsSeeded returns early only when the table
    // is non-empty, so deleting every template silently restores the defaults.
    const db = openTestDatabase();
    await initializeDatabase(db);

    await db.runAsync('DELETE FROM checklist_templates');
    expect(
      (
        await db.getFirstAsync<{ c: number }>(
          'SELECT COUNT(*) AS c FROM checklist_templates',
        )
      )?.c,
    ).toBe(0);

    await initializeDatabase(db);

    expect(
      (
        await db.getFirstAsync<{ c: number }>(
          'SELECT COUNT(*) AS c FROM checklist_templates',
        )
      )?.c,
    ).toBe(0);
  });
});

describe('schema surface', () => {
  it('exposes the metadata columns required for fuel repair', async () => {
    // Sprint 1 requires these so corrupted fuel rows remain classifiable.
    const db = openTestDatabase();
    await initializeDatabase(db);
    const cols = await db.getAllAsync<{ name: string }>(
      'PRAGMA table_info(fuel_logs)',
    );
    const names = cols.map((c) => c.name);
    expect(names).toEqual(
      expect.arrayContaining(['fill_unit_at_write', 'conversion_version']),
    );
  });

  it('uses a stable database name', () => {
    expect(DATABASE_NAME).toBe('vehico.db');
  });
});
