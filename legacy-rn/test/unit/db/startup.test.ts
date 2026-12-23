import type { SQLiteDatabase } from 'expo-sqlite';
import { initializeDatabase } from '@/db/database';
import { initializeDatabaseForStartup } from '@/db/startup';

jest.mock('@/db/database', () => ({ initializeDatabase: jest.fn() }));
const initialize = jest.mocked(initializeDatabase);

beforeEach(() => initialize.mockReset());

function connection() {
  return {
    closeAsync: jest.fn().mockResolvedValue(undefined),
  } as unknown as SQLiteDatabase;
}

it('keeps a successfully initialized database open', async () => {
  const db = connection();
  initialize.mockResolvedValue(undefined);
  await initializeDatabaseForStartup(db);
  expect(initialize).toHaveBeenCalledTimes(1);
  expect(db.closeAsync).not.toHaveBeenCalled();
});

it('recovers from temporary lock contention without asking for a reload', async () => {
  const db = connection();
  initialize
    .mockRejectedValueOnce(new Error('database is locked'))
    .mockResolvedValueOnce(undefined);
  await initializeDatabaseForStartup(db);
  expect(initialize).toHaveBeenCalledTimes(2);
  expect(db.closeAsync).not.toHaveBeenCalled();
});

it.each(['database is locked', 'disk full'])(
  'closes failed initialization before manual retry: %s',
  async (message) => {
    const db = connection();
    const error = new Error(message);
    initialize.mockRejectedValue(error);
    await expect(initializeDatabaseForStartup(db)).rejects.toBe(error);
    expect(db.closeAsync).toHaveBeenCalledTimes(1);
    expect(initialize).toHaveBeenCalledTimes(message === 'disk full' ? 1 : 2);
  },
);
