/* global jest, beforeEach, afterEach, describe, it, expect */
import { initializeDatabase } from '@/db/database';
import { resetOwnerPin } from '@/db/app-lock';
import { verifyDeviceOwner } from '@/services/device-owner-auth';
import {
  openTestDatabase,
  closeTestDatabase,
  type TestDatabase,
} from '../../support/sqlite-adapter';

jest.mock('@/services/device-owner-auth', () => ({
  verifyDeviceOwner: jest.fn(),
}));
const verify = jest.mocked(verifyDeviceOwner);
let db: TestDatabase;
let owner: number;
beforeEach(async () => {
  db = openTestDatabase();
  await initializeDatabase(db);
  owner = (await db.getFirstAsync<{ id: number }>(
    "SELECT id FROM users WHERE role = 'owner'",
  ))!.id;
  await db.runAsync('UPDATE users SET pin = ? WHERE id = ?', '1234', owner);
  await db.runAsync(
    "INSERT OR REPLACE INTO app_settings (key, value) VALUES ('app_lock_enabled', '1')",
  );
  await db.runAsync(
    "INSERT INTO vehicles (make, model) VALUES ('Toyota', 'Corolla')",
  );
  verify.mockReset();
  verify.mockResolvedValue('verified');
});
afterEach(() => closeTestDatabase(db));
const pin = () =>
  db.getFirstAsync<{ pin: string }>(
    'SELECT pin FROM users WHERE id = ?',
    owner,
  );

describe('Owner PIN recovery', () => {
  it('requires OS verification and preserves lock state and vehicle/log data', async () => {
    await db.runAsync(
      "INSERT INTO expenses (vehicle_id, date, category, amount) VALUES (1, '2026-10-31', 'Tax', 42)",
    );
    expect(await resetOwnerPin(db, owner, '5678', '5678', 'Verify')).toBe(
      'reset',
    );
    expect(verify).toHaveBeenCalledWith('Verify');
    expect(await pin()).toEqual({ pin: '5678' });
    expect(
      await db.getFirstAsync(
        "SELECT value FROM app_settings WHERE key = 'app_lock_enabled'",
      ),
    ).toEqual({ value: '1' });
    expect(await db.getFirstAsync('SELECT amount FROM expenses')).toEqual({
      amount: 42,
    });
    expect(
      await db.getFirstAsync('SELECT COUNT(*) AS c FROM vehicles'),
    ).toEqual({ c: 1 });
    await initializeDatabase(db);
    expect(await pin()).toEqual({ pin: '5678' });
  });
  it.each(['cancelled', 'unavailable'] as const)(
    'does not change the PIN when verification is %s',
    async (result) => {
      verify.mockResolvedValue(result);
      expect(await resetOwnerPin(db, owner, '5678', '5678', 'Verify')).toBe(
        result,
      );
      expect(await pin()).toEqual({ pin: '1234' });
    },
  );
  it.each(['', '12', 'abcd', '1234567890123'])(
    'rejects invalid PIN %j before authentication',
    async (value) => {
      expect(await resetOwnerPin(db, owner, value, value, 'Verify')).toBe(
        'invalidPin',
      );
      expect(verify).not.toHaveBeenCalled();
      expect(await pin()).toEqual({ pin: '1234' });
    },
  );
  it('requires matching confirmation', async () => {
    expect(await resetOwnerPin(db, owner, '5678', '5679', 'Verify')).toBe(
      'pinMismatch',
    );
    expect(verify).not.toHaveBeenCalled();
  });
  it.each(['driver', 'manager', 'viewer'])(
    'does not recover a %s profile',
    async (role) => {
      const created = await db.runAsync(
        'INSERT INTO users (name,role,pin) VALUES (?,?,?)',
        'Other',
        role,
        '1234',
      );
      expect(
        await resetOwnerPin(
          db,
          created.lastInsertRowId,
          '5678',
          '5678',
          'Verify',
        ),
      ).toBe('notOwner');
      expect(verify).not.toHaveBeenCalled();
    },
  );
  it('rejects inactive and missing owners', async () => {
    await db.runAsync('UPDATE users SET is_active = 0 WHERE id = ?', owner);
    expect(await resetOwnerPin(db, owner, '5678', '5678', 'Verify')).toBe(
      'notOwner',
    );
    expect(await resetOwnerPin(db, 9999, '5678', '5678', 'Verify')).toBe(
      'notOwner',
    );
    expect(verify).not.toHaveBeenCalled();
  });
  it('rechecks authorization after the OS prompt', async () => {
    verify.mockImplementation(async () => {
      await db.runAsync('UPDATE users SET is_active = 0 WHERE id = ?', owner);
      return 'verified';
    });
    expect(await resetOwnerPin(db, owner, '5678', '5678', 'Verify')).toBe(
      'notOwner',
    );
    expect(await pin()).toEqual({ pin: '1234' });
  });
  it('propagates write failure without changing the PIN', async () => {
    await db.execAsync(
      "CREATE TRIGGER reject_pin BEFORE UPDATE OF pin ON users BEGIN SELECT RAISE(ABORT, 'write failed'); END",
    );
    await expect(
      resetOwnerPin(db, owner, '5678', '5678', 'Verify'),
    ).rejects.toThrow('write failed');
    expect(await pin()).toEqual({ pin: '1234' });
  });
});
