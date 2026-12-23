/**
 * Web backup store tests, over a real IndexedDB implementation.
 *
 * WHY THESE EXIST
 * ---------------
 * The native store is exercised by `test/integration/backup/restore.test.ts`
 * through real files on disk. That harness could never have caught the bug this
 * file now guards against: `expo-file-system` is a **stub** on web, so the
 * native path passing said nothing about the browser.
 *
 * `fake-indexeddb` supplies a genuine IndexedDB (same spec, in-process), so
 * `store.web.ts` runs its actual promise code here -- object store creation,
 * `put`/`get`/`delete`, key handling -- rather than a hand-written mock that
 * could agree with a broken implementation.
 *
 * Jest does not apply Metro's `.web.ts` resolution, so this suite imports the
 * web module by its explicit path. That is also what makes it a real test of
 * the file Metro picks for the browser.
 */
import 'fake-indexeddb/auto';

import {
  deleteBackupFile,
  listBackupFiles,
  presentBackupFile,
  readBackupFile,
  writeBackupFile,
} from '@/backup/store.web';

const NAME = 'mymovo-test.mymovo';

/** Removes every stored row so each test starts from a known state. */
async function reset(): Promise<void> {
  for (const entry of await listBackupFiles()) {
    await deleteBackupFile(entry.uri);
  }
}

beforeEach(reset);

describe('web store: write and read', () => {
  it('round-trips backup contents', async () => {
    const written = await writeBackupFile(NAME, '{"formatVersion":1}');

    expect(written.name).toBe(NAME);
    expect(written.uri).toBe(`idb:${NAME}`);
    await expect(readBackupFile(written.uri)).resolves.toBe(
      '{"formatVersion":1}',
    );
  });

  it('reports a byte size and a modification time', async () => {
    const before = Date.now();
    const written = await writeBackupFile(NAME, 'abcd');

    expect(written.sizeBytes).toBe(4);
    expect(written.modifiedAt).toBeGreaterThanOrEqual(before);
  });

  it('overwrites rather than throwing when a name repeats', async () => {
    await writeBackupFile(NAME, 'first');
    await writeBackupFile(NAME, 'second');

    expect(await listBackupFiles()).toHaveLength(1);
    const only = await listBackupFiles();
    await expect(readBackupFile(only[0].uri)).resolves.toBe('second');
  });

  it('rejects a handle it did not issue', async () => {
    await expect(readBackupFile('idb:missing.mymovo')).rejects.toThrow(
      /no longer stored/,
    );
    await expect(readBackupFile('file:///etc/passwd')).rejects.toThrow(
      /Not a backup handle/,
    );
  });
});

describe('web store: listing', () => {
  it('is empty before anything is written', async () => {
    await expect(listBackupFiles()).resolves.toEqual([]);
  });

  it('ignores files that are not backups', async () => {
    await writeBackupFile(NAME, '{}');
    await writeBackupFile('notes.txt', 'hello');

    const listed = await listBackupFiles();
    expect(listed).toHaveLength(1);
    expect(listed[0].name).toBe(NAME);
  });

  it('returns the newest backup first', async () => {
    await writeBackupFile('mymovo-old.mymovo', '{}');
    await writeBackupFile('mymovo-new.mymovo', '{}');

    const listed = await listBackupFiles();
    expect(listed.map((entry) => entry.name)).toEqual([
      'mymovo-new.mymovo',
      'mymovo-old.mymovo',
    ]);
  });
});

describe('web store: delete', () => {
  it('removes only the requested backup', async () => {
    const keep = await writeBackupFile('mymovo-keep.mymovo', '{}');
    const drop = await writeBackupFile('mymovo-drop.mymovo', '{}');

    await deleteBackupFile(drop.uri);

    const listed = await listBackupFiles();
    expect(listed.map((entry) => entry.name)).toEqual(['mymovo-keep.mymovo']);
    await expect(readBackupFile(keep.uri)).resolves.toBe('{}');
  });
});

describe('web store: presenting a file', () => {
  it('offers the stored backup as a download', async () => {
    // The two browser gestures the store performs are stubbed at the DOM edge
    // only; the contents still come out of IndexedDB.
    const clicks: string[] = [];
    const revoked: string[] = [];
    const objectUrls = new Map<string, Blob>();

    const anchor = {
      href: '',
      download: '',
      rel: '',
      click: () => clicks.push(anchor.download),
      remove: () => undefined,
    };

    type Globals = {
      document: {
        createElement: () => unknown;
        body: { appendChild: () => void };
      };
      URL: {
        createObjectURL: (blob: Blob) => string;
        revokeObjectURL: (url: string) => void;
      };
    };
    const g = globalThis as unknown as Globals;
    const previous = {
      document: g.document,
      createObjectURL: g.URL.createObjectURL,
      revokeObjectURL: g.URL.revokeObjectURL,
    };

    g.document = {
      createElement: () => anchor,
      body: { appendChild: () => undefined },
    };
    g.URL.createObjectURL = (blob: Blob) => {
      objectUrls.set('blob:mock', blob);
      return 'blob:mock';
    };
    g.URL.revokeObjectURL = (url: string) => revoked.push(url);

    try {
      const entry = await writeBackupFile(NAME, '{"formatVersion":1}');
      await expect(presentBackupFile(entry)).resolves.toBe(true);

      expect(clicks).toEqual([NAME]);
      expect(anchor.download).toBe(NAME);
      // The blob really holds the backup, not a placeholder.
      await expect(objectUrls.get('blob:mock')?.text()).resolves.toBe(
        '{"formatVersion":1}',
      );
      // Revoked on the next tick so the browser can start the download.
      await new Promise((resolve) => setTimeout(resolve, 5));
      expect(revoked).toEqual(['blob:mock']);
    } finally {
      g.document = previous.document;
      g.URL.createObjectURL = previous.createObjectURL;
      g.URL.revokeObjectURL = previous.revokeObjectURL;
    }
  });
});
