import { beforeEach, expect, it, jest } from '@jest/globals';
import { withLogTransaction } from '@/db/logTransaction';
import type { SQLiteDatabase } from 'expo-sqlite';
const mockOpen = jest.fn<(...args: unknown[]) => Promise<SQLiteDatabase>>();
jest.mock('expo-sqlite', () => ({
  openDatabaseAsync: (...args: unknown[]) => mockOpen(...args),
}));
jest.mock('react-native/Libraries/Utilities/Platform', () => ({
  __esModule: true,
  default: {
    OS: 'android',
    select: (s: Record<string, unknown>) => s.android ?? s.default,
  },
}));
const exec = jest.fn<(sql: string) => Promise<void>>(async () => {});
const close = jest.fn<() => Promise<void>>(async () => {});
const tx = { execAsync: exec, closeAsync: close } as unknown as SQLiteDatabase;
const db = {
  databasePath: '/app/SQLite/vehico.db',
  options: {},
  withExclusiveTransactionAsync: () => {},
} as unknown as SQLiteDatabase;
beforeEach(() => {
  jest.clearAllMocks();
  mockOpen.mockResolvedValue(tx);
});
it('sets foreign keys before beginning on a separate connection and reuses the scope', async () => {
  const value = await withLogTransaction(db, async (scope) =>
    withLogTransaction(scope, async () => 42),
  );
  expect(value).toBe(42);
  expect(mockOpen).toHaveBeenCalledTimes(1);
  expect(mockOpen).toHaveBeenCalledWith(
    'vehico.db',
    { useNewConnection: true },
    '/app/SQLite',
  );
  expect(exec.mock.calls.map((c) => c[0])).toEqual([
    'PRAGMA foreign_keys = ON; PRAGMA busy_timeout = 3000;',
    'BEGIN IMMEDIATE',
    'COMMIT',
  ]);
  expect(close).toHaveBeenCalledTimes(1);
});
it('rolls back and closes after a writer failure', async () => {
  await expect(
    withLogTransaction(db, async () => {
      throw new Error('disk full');
    }),
  ).rejects.toThrow('disk full');
  expect(exec.mock.calls.map((c) => c[0])).toContain('ROLLBACK');
  expect(exec.mock.calls.map((c) => c[0])).not.toContain('COMMIT');
  expect(close).toHaveBeenCalledTimes(1);
});

it('does not report an already committed save as failed when closing the connection fails', async () => {
  const log = jest.spyOn(console, 'error').mockImplementation(() => {});
  close.mockRejectedValueOnce(new Error('close failed'));
  expect(await withLogTransaction(db, async () => 42)).toBe(42);
  expect(exec.mock.calls.map((c) => c[0])).toContain('COMMIT');
  expect(log).toHaveBeenCalled();
  log.mockRestore();
});
