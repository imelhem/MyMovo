/**
 * Backup file storage contract.
 *
 * WHY THIS IS A SEPARATE MODULE
 * -----------------------------
 * `expo-file-system`'s SDK 54+ class API (`File`, `Directory`, `Paths`) is a
 * **native-only** API. Its web build is a set of stubs that do nothing but
 * `console.warn('expo-file-system is not supported on web')` -- there is no
 * `validatePath`, no `create`, no `write`. Touching `new Directory(...)` in a
 * browser throws `this.validatePath is not a function`, which is exactly the
 * crash that prompted this split.
 *
 * So the engine (export, encrypt, validate, replace/merge) talks only to the
 * six functions below, and each platform supplies its own implementation:
 *
 *   store.ts      -- native: a real folder under `Paths.document`
 *   store.web.ts  -- web:    IndexedDB for storage, a Blob download to hand
 *                             the file to the user, and <input type="file">
 *                             to read one back
 *
 * This mirrors the existing `photo.ts` / `photo.web.ts` convention in this
 * project: a `.web.ts` sibling with a genuine browser implementation rather
 * than a stub that silently does nothing.
 *
 * `uri` is deliberately opaque. On native it is a `file://` URL; on web it is
 * an `idb:` handle. The engine only ever passes it back to this module, so it
 * never needs to parse one.
 */
import { Directory, File, Paths } from 'expo-file-system';

import { BACKUP_EXTENSION } from './types';

export type StoredBackup = {
  /** Opaque handle. Pass back to `readBackupFile` / `deleteBackupFile`. */
  uri: string;
  name: string;
  sizeBytes: number;
  /** Epoch milliseconds; 0 when the platform cannot report it. */
  modifiedAt: number;
};

const BACKUP_DIR = 'backups';

function backupDirectory(): Directory {
  const dir = new Directory(Paths.document, BACKUP_DIR);
  if (!dir.exists) {
    dir.create({ intermediates: true, idempotent: true });
  }
  return dir;
}

function fileSize(file: File): number {
  try {
    // `size` is 0 when the handle has not been opened on some platforms;
    // `bytesSync` is authoritative and the file is small enough to re-read.
    return file.size > 0 ? file.size : file.bytesSync().byteLength;
  } catch {
    return 0;
  }
}

function describe(file: File): StoredBackup {
  return {
    uri: file.uri,
    name: file.name,
    sizeBytes: fileSize(file),
    modifiedAt: file.modificationTime ?? 0,
  };
}

export async function listBackupFiles(): Promise<StoredBackup[]> {
  const dir = backupDirectory();
  if (!dir.exists) {
    return [];
  }
  return dir
    .list()
    .filter((entry): entry is File => entry instanceof File)
    .filter((file) => file.name.endsWith(`.${BACKUP_EXTENSION}`))
    .map(describe)
    .sort((a, b) => b.modifiedAt - a.modifiedAt);
}

export async function writeBackupFile(
  name: string,
  contents: string,
): Promise<StoredBackup> {
  const target = new File(backupDirectory(), name);
  // The default filename embeds an ISO timestamp, but an explicit `fileName`
  // can collide with an existing export, so overwrite rather than throw.
  target.create({ overwrite: true, intermediates: true });
  target.write(contents);
  return describe(target);
}

export async function readBackupFile(uri: string): Promise<string> {
  return new File(uri).text();
}

export async function deleteBackupFile(uri: string): Promise<void> {
  new File(uri).delete();
}

/**
 * Hands the file to the user. On native that is the system share sheet; when
 * sharing is unavailable the file simply stays in the backup folder, which the
 * UI states explicitly rather than pretending the share happened.
 */
// Only the handle and the name are needed to hand a file to the user; the UI
// does not always have the rest of the metadata to hand.
export async function presentBackupFile(
  entry: Pick<StoredBackup, 'uri' | 'name'>,
): Promise<boolean> {
  const Sharing = await import('expo-sharing');
  if (!(await Sharing.isAvailableAsync())) {
    return false;
  }
  await Sharing.shareAsync(entry.uri, {
    mimeType: 'application/json',
    dialogTitle: entry.name,
    UTI: 'public.json',
  });
  return true;
}

/** Opens the system picker. Resolves to null when the user cancels. */
export async function pickBackupFile(): Promise<string | null> {
  const result = await File.pickFileAsync({
    // `.mymovo` files are JSON; some Android pickers report them as octet-stream.
    mimeTypes: ['application/json', 'application/octet-stream', 'text/plain'],
  });
  if (result.canceled || !result.result) {
    return null;
  }
  return result.result.uri;
}
