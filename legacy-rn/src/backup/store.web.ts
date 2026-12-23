/**
 * Web backup storage, over IndexedDB.
 *
 * WHY NOT `expo-file-system`
 * --------------------------
 * Its web build is stubs that only `console.warn`; `new Directory(...)` throws
 * `this.validatePath is not a function`. There is no browser equivalent of a
 * document directory, so the pieces a backup actually needs are supplied
 * directly:
 *
 *   - somewhere persistent to keep exports and safety backups -> IndexedDB
 *   - a way to hand a file to the user                        -> Blob download
 *   - a way to read a file back                               -> <input type=file>
 *
 * IndexedDB rather than localStorage on purpose: a backup is proportional to
 * the whole database and localStorage caps out around 5 MB and blocks the main
 * thread while serialising.
 *
 * `pickBackupFile` deliberately COPIES the chosen file into IndexedDB and
 * returns an `idb:` handle rather than returning the file contents. That keeps
 * a single code path for the engine: everything downstream -- validation,
 * decryption, the safety backup -- treats a picked file exactly like one this
 * app wrote.
 *
 * Testing note: the CRUD half is plain promise code over the `indexedDB`
 * global, so `fake-indexeddb` exercises it for real. The two DOM gestures
 * (download, file input) are thin wrappers over standard APIs.
 */
import { BACKUP_EXTENSION } from './types';

import type { StoredBackup } from './store';

const DB_NAME = 'mymovo-backups';
const DB_VERSION = 1;
const STORE = 'files';

/** URI scheme for a handle stored in IndexedDB. */
const IDB_PREFIX = 'idb:';

function factory(): IDBFactory {
  const idb = (globalThis as { indexedDB?: IDBFactory }).indexedDB;
  if (!idb) {
    throw new Error(
      'IndexedDB is unavailable. Private browsing modes can block it.',
    );
  }
  return idb;
}

function openDb(): Promise<IDBDatabase> {
  return new Promise((resolve, reject) => {
    const request = factory().open(DB_NAME, DB_VERSION);
    request.onupgradeneeded = () => {
      const db = request.result;
      if (!db.objectStoreNames.contains(STORE)) {
        db.createObjectStore(STORE, { keyPath: 'name' });
      }
    };
    request.onsuccess = () => resolve(request.result);
    request.onerror = () =>
      reject(request.error ?? new Error('Could not open the backup store.'));
  });
}

function run<T>(
  // Written out rather than using the `IDBTransactionMode` alias: this project
  // lints with `no-undef`, which does not resolve that global type name.
  mode: 'readonly' | 'readwrite',
  work: (store: IDBObjectStore) => IDBRequest<T>,
): Promise<T> {
  return openDb().then(
    (db) =>
      new Promise<T>((resolve, reject) => {
        const tx = db.transaction(STORE, mode);
        const request = work(tx.objectStore(STORE));
        request.onsuccess = () => resolve(request.result);
        request.onerror = () =>
          reject(request.error ?? new Error('Backup store request failed.'));
        tx.oncomplete = () => db.close();
      }),
  );
}

type StoredRow = {
  name: string;
  contents: string;
  sizeBytes: number;
  modifiedAt: number;
};

function toEntry(row: StoredRow): StoredBackup {
  return {
    uri: `${IDB_PREFIX}${row.name}`,
    name: row.name,
    sizeBytes: row.sizeBytes,
    modifiedAt: row.modifiedAt,
  };
}

function nameFromUri(uri: string): string {
  if (!uri.startsWith(IDB_PREFIX)) {
    throw new Error(`Not a backup handle: ${uri}`);
  }
  return uri.slice(IDB_PREFIX.length);
}

export async function listBackupFiles(): Promise<StoredBackup[]> {
  const rows = await run<StoredRow[]>(
    'readonly',
    (store) => store.getAll() as IDBRequest<StoredRow[]>,
  );
  return rows
    .filter((row) => row.name.endsWith(`.${BACKUP_EXTENSION}`))
    .map(toEntry)
    .sort((a, b) => b.modifiedAt - a.modifiedAt);
}

export async function writeBackupFile(
  name: string,
  contents: string,
): Promise<StoredBackup> {
  const row: StoredRow = {
    name,
    contents,
    sizeBytes: contents.length,
    modifiedAt: Date.now(),
  };
  // `put`, not `add`: an explicit fileName can collide with an existing export.
  await run('readwrite', (store) => store.put(row));
  return toEntry(row);
}

export async function readBackupFile(uri: string): Promise<string> {
  const row = await run<StoredRow | undefined>(
    'readonly',
    (store) => store.get(nameFromUri(uri)) as IDBRequest<StoredRow | undefined>,
  );
  if (!row) {
    throw new Error('That backup is no longer stored on this device.');
  }
  return row.contents;
}

export async function deleteBackupFile(uri: string): Promise<void> {
  await run('readwrite', (store) => store.delete(nameFromUri(uri)));
}

/** Saves the file to the user's downloads via a Blob download. */
// Only the handle and the name are needed to hand a file to the user; the UI
// does not always have the rest of the metadata to hand.
export async function presentBackupFile(
  entry: Pick<StoredBackup, 'uri' | 'name'>,
): Promise<boolean> {
  const contents = await readBackupFile(entry.uri);
  const blob = new Blob([contents], { type: 'application/json' });
  const url = URL.createObjectURL(blob);
  const anchor = document.createElement('a');
  anchor.href = url;
  anchor.download = entry.name;
  anchor.rel = 'noopener';
  document.body.appendChild(anchor);
  anchor.click();
  anchor.remove();
  // Release the object URL once the download has been handed to the browser.
  setTimeout(() => URL.revokeObjectURL(url), 0);
  return true;
}

/**
 * Opens the browser file picker and copies the chosen file into the store, so
 * the rest of the engine can treat it like any other backup.
 */
export async function pickBackupFile(): Promise<string | null> {
  const contents = await new Promise<string | null>((resolve) => {
    const input = document.createElement('input');
    input.type = 'file';
    input.accept = '.mymovo,application/json,application/octet-stream';

    let settled = false;
    const finish = (value: string | null) => {
      if (settled) {
        return;
      }
      settled = true;
      input.remove();
      resolve(value);
    };

    input.onchange = () => {
      const file = input.files?.[0];
      if (!file) {
        finish(null);
        return;
      }
      const reader = new FileReader();
      reader.onload = () => finish(String(reader.result ?? ''));
      reader.onerror = () => finish(null);
      reader.readAsText(file);
    };
    // There is no reliable "cancel" event for <input type="file">; `focus`
    // returning to the window without a change event means the picker closed.
    input.onblur = () => setTimeout(() => finish(null), 500);

    document.body.appendChild(input);
    input.click();
  });

  if (contents === null) {
    return null;
  }
  const entry = await writeBackupFile(
    `mymovo-import-${Date.now()}.${BACKUP_EXTENSION}`,
    contents,
  );
  return entry.uri;
}
