/* global jest, it, expect */
import { deleteBackupFile, exportBackup, listBackups } from '@/backup';
import { readBackupFile } from '@/backup/store';
import { migratedDatabase, seedVehicle } from '../../support/factory';
import { closeTestDatabase } from '../../support/sqlite-adapter';

jest.mock('expo-file-system', () =>
  // eslint-disable-next-line @typescript-eslint/no-require-imports
  require('../../support/backup-file-system-mock'),
);

it('deletes only the selected backup file, preserving the other backup and live database', async () => {
  const db = await migratedDatabase();
  try {
    await seedVehicle(db);
    const first = await exportBackup(db, {
      encrypt: false,
      fileName: 'delete-this',
    });
    const second = await exportBackup(db, {
      encrypt: false,
      fileName: 'keep-this',
    });
    const before = await readBackupFile(second.uri);
    await deleteBackupFile(first.uri);
    const files = await listBackups();
    expect(files.some((file) => file.uri === first.uri)).toBe(false);
    expect(files.some((file) => file.uri === second.uri)).toBe(true);
    expect(await readBackupFile(second.uri)).toBe(before);
    expect(
      await db.getFirstAsync('SELECT COUNT(*) AS c FROM vehicles'),
    ).toEqual({ c: 1 });
  } finally {
    closeTestDatabase(db);
  }
});
