import type { SQLiteDatabase } from 'expo-sqlite';

import { appVersion } from '@/utils/app-version';

import { decryptToJson, encryptJson } from './crypto';
import {
  listBackupFiles,
  pickBackupFile,
  presentBackupFile,
  readBackupFile,
  writeBackupFile,
} from './store';
import { BACKUP_TABLES, REQUIRED_TABLES, type TableSpec } from './tables';
import {
  BACKUP_EXTENSION,
  BACKUP_FORMAT_VERSION,
  BACKUP_MIME_TYPE,
  BackupError,
  CIPHER_ALGORITHM,
  KDF_ALGORITHM,
  PBKDF2_ITERATIONS,
  type BackupFile,
  type BackupPayload,
  type EncryptedBackup,
  type ExportOptions,
  type PlaintextBackup,
  type RestoreMode,
  type RestoreOptions,
  type RestoreOutcome,
  type Row,
  type TableData,
  type ValidationIssue,
  type ValidationResult,
} from './types';

/**
 * Version registry.
 *
 * A payload written by an OLDER app is upgraded on import; a payload from a
 * NEWER app is refused rather than guessed at. Adding a future version means
 * appending an entry here and bumping BACKUP_FORMAT_VERSION — no other file
 * changes. The chain runs one step at a time (v1 → v2 → v3), so every
 * intermediate migration stays small and independently testable.
 */
const UPGRADERS: Record<number, (payload: BackupPayload) => BackupPayload> = {
  // v0 was an internal prototype: tables lived at the payload root.
  0: (payload) => ({
    ...payload,
    tables: payload.tables ?? (payload as never),
  }),
};

function upgradePayload(payload: BackupPayload, from: number): BackupPayload {
  let current = payload;
  for (let v = from; v < BACKUP_FORMAT_VERSION; v += 1) {
    const step = UPGRADERS[v];
    if (step) {
      current = step(current);
    }
  }
  return current;
}

export { appVersion };

function stamp(): string {
  return new Date().toISOString().replace(/[:.]/g, '-');
}

// ---------------------------------------------------------------- export ----

/** Reads every table in the manifest into a plain object. */
export async function buildPayload(db: SQLiteDatabase): Promise<BackupPayload> {
  const tables: TableData = {};
  for (const spec of BACKUP_TABLES) {
    // Column list is explicit, so an unexpected extra column never widens a
    // backup and a missing one degrades to NULL rather than throwing.
    const columns = spec.columns.map((c) => `"${c}"`).join(', ');
    const rows = await db.getAllAsync<Row>(
      `SELECT ${columns} FROM ${spec.name}`,
    );
    tables[spec.name] = rows.map((row) => {
      const out: Row = {};
      for (const column of spec.columns) {
        const value = row[column];
        out[column] = value === undefined ? null : value;
      }
      return out;
    });
  }
  return {
    schema: {
      appVersion: appVersion(),
      exportedAt: new Date().toISOString(),
      includeAttachments: false,
    },
    tables,
    attachments: { files: [] },
  };
}

export function serializeBackup(
  payload: BackupPayload,
  options: ExportOptions,
): BackupFile {
  const createdAt = new Date().toISOString();
  const version = appVersion();
  if (!options.encrypt) {
    return {
      formatVersion: BACKUP_FORMAT_VERSION,
      appVersion: version,
      createdAt,
      encrypted: false,
      payload,
    };
  }
  const sealed = encryptJson(
    JSON.stringify(payload),
    options.password ?? '',
    PBKDF2_ITERATIONS,
  );
  return {
    formatVersion: BACKUP_FORMAT_VERSION,
    appVersion: version,
    createdAt,
    encrypted: true,
    algorithm: CIPHER_ALGORITHM,
    kdf: KDF_ALGORITHM,
    iterations: sealed.iterations,
    salt: sealed.salt,
    iv: sealed.iv,
    ciphertext: sealed.ciphertext,
  };
}

/** Writes the backup to a `.mymovo` file and returns its URI and byte size. */
export async function exportBackup(
  db: SQLiteDatabase,
  options: ExportOptions,
): Promise<{ uri: string; sizeBytes: number; file: BackupFile }> {
  const payload = await buildPayload(db);
  const file = serializeBackup(payload, options);
  const name = `${options.fileName ?? `mymovo-${stamp()}`}.${BACKUP_EXTENSION}`;
  const stored = await writeBackupFile(name, JSON.stringify(file));
  return { uri: stored.uri, sizeBytes: stored.sizeBytes, file };
}

/** Snapshots current data to a safety file before a destructive import. */
export async function createSafetyBackup(
  db: SQLiteDatabase,
): Promise<{ uri: string; sizeBytes: number }> {
  const payload = await buildPayload(db);
  const file = serializeBackup(payload, { encrypt: false });
  const name = `mymovo-safety-${stamp()}.${BACKUP_EXTENSION}`;
  const stored = await writeBackupFile(name, JSON.stringify(file));
  return { uri: stored.uri, sizeBytes: stored.sizeBytes };
}

export async function listBackups() {
  return listBackupFiles();
}

// --------------------------------------------------------------- parsing ----

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === 'object' && value !== null && !Array.isArray(value);
}

/**
 * Envelope checks shared by `parseBackupFile` and `inspectBackup`.
 *
 * Deliberately does NOT decrypt: reading a file's format version, creation date
 * and whether it is encrypted must cost no password, so the import UI can
 * auto-detect an encrypted file and ask for its password before any work — or
 * any misleading error — happens.
 */
function parseEnvelope(raw: string): {
  parsed: Record<string, unknown>;
  formatVersion: number;
  createdAt: string;
  encrypted: boolean;
} {
  let parsed: unknown;
  try {
    parsed = JSON.parse(raw);
  } catch (cause) {
    throw new BackupError(
      'corrupt_file',
      'This file is not valid JSON and appears to be corrupt.',
      cause,
    );
  }
  if (!isRecord(parsed)) {
    throw new BackupError('corrupt_file', 'This file is not a myMovo backup.');
  }
  if (
    typeof parsed.formatVersion !== 'number' ||
    !Number.isInteger(parsed.formatVersion) ||
    parsed.formatVersion < 0
  ) {
    throw new BackupError(
      'corrupt_file',
      'This file has no valid format version and is not a myMovo backup.',
    );
  }
  if (parsed.formatVersion > BACKUP_FORMAT_VERSION) {
    throw new BackupError(
      'unsupported_version',
      `This backup was created by a newer version of myMovo (format ${parsed.formatVersion}; this app understands ${BACKUP_FORMAT_VERSION}). Update the app before restoring.`,
    );
  }
  if (typeof parsed.createdAt !== 'string') {
    throw new BackupError('corrupt_file', 'This backup has no creation date.');
  }
  if (typeof parsed.encrypted !== 'boolean') {
    throw new BackupError(
      'corrupt_file',
      'This file has no recognisable backup payload.',
    );
  }
  if (
    parsed.encrypted &&
    ((parsed as { algorithm?: unknown }).algorithm !== CIPHER_ALGORITHM ||
      (parsed as { kdf?: unknown }).kdf !== KDF_ALGORITHM ||
      typeof parsed.salt !== 'string' ||
      typeof parsed.iv !== 'string' ||
      typeof parsed.ciphertext !== 'string' ||
      typeof parsed.iterations !== 'number')
  ) {
    throw new BackupError(
      'corrupt_file',
      'This encrypted backup is missing its cipher parameters.',
    );
  }
  return {
    parsed,
    formatVersion: parsed.formatVersion,
    createdAt: parsed.createdAt,
    encrypted: parsed.encrypted,
  };
}

/**
 * Metadata for a picked backup file, WITHOUT decrypting it.
 *
 * This is what lets the import screen auto-detect encrypted vs plain and show
 * file size, created date and app version before the user is asked for a
 * password. The whole envelope is validated (structure, format version, cipher
 * parameters), so an unsupported or corrupt file fails HERE — at pick time —
 * rather than after a password has been typed.
 */
export async function inspectBackup(uri: string): Promise<{
  uri: string;
  sizeBytes: number;
  formatVersion: number;
  appVersion: string;
  createdAt: string;
  encrypted: boolean;
}> {
  let raw: string;
  try {
    raw = await readBackupFile(uri);
  } catch (cause) {
    throw new BackupError(
      'file_missing',
      'The selected backup file no longer exists.',
      cause,
    );
  }
  const { parsed, formatVersion, createdAt, encrypted } = parseEnvelope(raw);
  return {
    uri,
    // UTF-8 byte length, which is what the file system reports: the envelope
    // is JSON text, so the encoded length is the file's real size.
    sizeBytes: new TextEncoder().encode(raw).length,
    formatVersion,
    appVersion:
      typeof parsed.appVersion === 'string' ? parsed.appVersion : 'unknown',
    createdAt,
    encrypted,
  };
}

/**
 * Parses and authenticates a backup file.
 *
 * Validation happens in a strict order so the user gets the most specific
 * message: envelope shape, then version, then password, then payload schema.
 */
export function parseBackupFile(
  raw: string,
  password?: string,
): { file: BackupFile; payload: BackupPayload } {
  const { parsed, formatVersion, encrypted } = parseEnvelope(raw);

  if (encrypted) {
    if (typeof password !== 'string' || password.length === 0) {
      // Distinguished from decrypt_failed: nothing was attempted, so the
      // message must ask for a password rather than imply it was wrong.
      throw new BackupError(
        'password_required',
        'This backup is encrypted. Enter its password to restore it.',
      );
    }
    const file = parsed as unknown as EncryptedBackup;
    const json = decryptToJson(
      {
        salt: file.salt,
        iv: file.iv,
        iterations: file.iterations,
        ciphertext: file.ciphertext,
      },
      password,
    );
    return {
      file: file as BackupFile,
      payload: parsePayload(json, formatVersion),
    };
  }

  if (!isRecord(parsed.payload)) {
    throw new BackupError(
      'corrupt_file',
      'This file has no recognisable backup payload.',
    );
  }
  return {
    file: parsed as unknown as PlaintextBackup,
    payload: parsePayload(parsed.payload, formatVersion),
  };
}

function parsePayload(json: unknown, formatVersion: number): BackupPayload {
  let value: unknown;
  try {
    value = typeof json === 'string' ? JSON.parse(json) : json;
  } catch (cause) {
    throw new BackupError(
      'corrupt_file',
      'The decrypted backup is not valid JSON.',
      cause,
    );
  }
  if (!isRecord(value)) {
    throw new BackupError(
      'invalid_schema',
      'The backup does not contain a tables section.',
    );
  }
  // Migrations run BEFORE the structural check: a pre-v1 file carries its
  // tables at the payload root, and only the v0 upgrader can move them under
  // `tables` where the check looks. For the current version this is a no-op.
  const upgraded = upgradePayload(
    value as unknown as BackupPayload,
    formatVersion,
  );
  if (!isRecord(upgraded.tables)) {
    throw new BackupError(
      'invalid_schema',
      'The backup does not contain a tables section.',
    );
  }
  return upgraded;
}

// ------------------------------------------------------------ validation ----

function rowCount(table: unknown): number {
  return Array.isArray(table) ? table.length : 0;
}

/**
 * Schema, version, required-table and referential checks.
 *
 * Soft references (declared `soft: true` in the manifest) are reported as
 * WARNINGS because the app can already leave them dangling —
 * `deleteDriver` does not sweep `incomes.driver_id`. Hard FK violations abort
 * the restore.
 */
export function validatePayload(payload: BackupPayload): ValidationResult {
  const errors: ValidationIssue[] = [];
  const warnings: ValidationIssue[] = [];
  const counts: Record<string, number> = {};
  const tables = payload.tables ?? {};

  if (tables == null || typeof tables !== 'object') {
    errors.push({
      severity: 'error',
      code: 'invalid_schema',
      message: 'The backup has no tables section.',
    });
    return { ok: false, errors, warnings, counts };
  }

  for (const name of REQUIRED_TABLES) {
    if (!(name in tables)) {
      errors.push({
        severity: 'error',
        code: 'missing_table',
        message: `Required table "${name}" is missing from the backup.`,
        table: name,
      });
    } else if (!Array.isArray(tables[name])) {
      errors.push({
        severity: 'error',
        code: 'invalid_table',
        message: `Table "${name}" is not a list of rows.`,
        table: name,
      });
    } else {
      counts[name] = rowCount(tables[name]);
    }
  }

  // Optional tables are the tables added after formatVersion 1 first shipped
  // (insurance, maintenance schedules). A backup from the release before them
  // is legitimate, so absence is reported rather than fatal — the restore then
  // imports them as empty. At most a handful of tables carry this flag, so
  // these warnings cannot flood the cap below.
  for (const spec of BACKUP_TABLES) {
    if (spec.optional && !(spec.name in tables)) {
      warnings.push({
        severity: 'warning',
        code: 'missing_optional_table',
        message: `This backup predates the "${spec.name}" table, so none of its rows are included.`,
        table: spec.name,
      });
    }
  }

  if (errors.length > 0) {
    return { ok: false, errors, warnings, counts };
  }

  // Ids present per table, used for referential checks.
  const idSets = new Map<string, Set<string>>();
  for (const spec of BACKUP_TABLES) {
    if (spec.hasId) {
      idSets.set(
        spec.name,
        new Set(
          (tables[spec.name] ?? [])
            .map((row) => row.id)
            .filter((id) => id !== null && id !== undefined)
            .map(String),
        ),
      );
    }
  }

  // A multi-thousand-row legacy file can legitimately produce one warning per
  // row. Cap collection so a bad file cannot exhaust memory, and say so once.
  const MAX_WARNINGS = 200;
  const pushWarning = (issue: ValidationIssue) => {
    if (warnings.length < MAX_WARNINGS) {
      warnings.push(issue);
    } else if (warnings.length === MAX_WARNINGS) {
      warnings.push({
        severity: 'warning',
        code: 'warnings_truncated',
        message: 'Further warnings were suppressed.',
      });
    }
  };

  for (const spec of BACKUP_TABLES) {
    const rows = tables[spec.name] ?? [];
    rows.forEach((row, index) => {
      if (!isRecord(row)) {
        errors.push({
          severity: 'error',
          code: 'invalid_row',
          message: `Row ${index} of "${spec.name}" is not an object.`,
          table: spec.name,
        });
        return;
      }
      for (const column of spec.columns) {
        if (!(column in row)) {
          pushWarning({
            severity: 'warning',
            code: 'missing_column',
            message: `"${spec.name}" row ${index} has no "${column}" column; it will be stored as NULL.`,
            table: spec.name,
          });
        }
      }
      for (const ref of spec.refs) {
        const value = row[ref.column];
        if (value === null || value === undefined) {
          continue;
        }
        const targetIds = idSets.get(ref.table);
        // A composite-key parent (vehicle_drivers) has no single id column.
        if (!targetIds) {
          continue;
        }
        if (!targetIds.has(String(value))) {
          if (ref.soft) {
            pushWarning({
              severity: 'warning',
              code: 'dangling_soft_reference',
              message: `"${spec.name}" row ${index} points at ${ref.table} ${String(value)}, which is not in the backup. The value will be cleared.`,
              table: spec.name,
            });
          } else {
            errors.push({
              severity: 'error',
              code: 'dangling_reference',
              message: `"${spec.name}" row ${index} points at ${ref.table} ${String(value)}, which is not in the backup.`,
              table: spec.name,
            });
          }
        }
      }
    });
  }

  return { ok: errors.length === 0, errors, warnings, counts };
}

// --------------------------------------------------------------- restore ----

function insertStatement(spec: TableSpec, row: Row): string {
  const columns = spec.columns.filter((c) => c in row);
  const placeholders = columns.map(() => '?').join(', ');
  return `INSERT INTO ${spec.name} (${columns
    .map((c) => `"${c}"`)
    .join(', ')}) VALUES (${placeholders})`;
}

function insertParams(row: Row, columns: string[]): (string | number | null)[] {
  return columns.map((c) => {
    const value = row[c];
    return value === undefined ? null : (value as string | number | null);
  });
}

/** True when a row with the same natural key already exists locally. */
async function findExisting(
  db: SQLiteDatabase,
  spec: TableSpec,
  row: Row,
): Promise<boolean> {
  if (spec.mergeKeys.length === 0) {
    return false;
  }
  // A key column that is absent from the row means we cannot build a
  // trustworthy natural key, so treat the row as new rather than risk skipping
  // a row that should have landed.
  if (spec.mergeKeys.some((k) => !(k in row))) {
    return false;
  }
  // `SELECT 1`, never `SELECT id`: `app_settings` and `vehicle_drivers` have
  // no `id` column, so selecting it is a hard SQL error, not a soft miss.
  const found = await db.getFirstAsync<{ hit: number }>(
    `SELECT 1 AS hit FROM ${spec.name} WHERE ${naturalKeyWhere(spec, row)} LIMIT 1`,
    ...naturalKeyParams(spec, row),
  );
  return found != null;
}

/** Removes a value that references a row absent from the file. */
function clearDangling(
  spec: TableSpec,
  row: Row,
  idSets: Map<string, Set<string>>,
): Row {
  const out: Row = { ...row };
  for (const ref of spec.refs) {
    const value = out[ref.column];
    if (value === null || value === undefined) {
      continue;
    }
    const targetIds = idSets.get(ref.table);
    if (targetIds && !targetIds.has(String(value))) {
      out[ref.column] = null;
    }
  }
  return out;
}

function idSetsFor(tables: TableData): Map<string, Set<string>> {
  const sets = new Map<string, Set<string>>();
  for (const spec of BACKUP_TABLES) {
    if (!spec.hasId) {
      continue;
    }
    sets.set(
      spec.name,
      new Set(
        (tables[spec.name] ?? [])
          .map((row) => row.id)
          .filter((id) => id !== null && id !== undefined)
          .map(String),
      ),
    );
  }
  return sets;
}

/**
 * Applies a validated payload.
 *
 * Replace: wipe, then insert verbatim preserving original ids.
 * Merge:   per row, remap references to local ids, skip if the natural key
 *          already exists, otherwise insert under a fresh local id.
 *
 * Both modes run inside ONE transaction. Note that SQLite ignores
 * `PRAGMA foreign_keys` inside a transaction, which is precisely why
 * `validatePayload` performs its own referential check beforehand.
 */
export async function applyRestore(
  db: SQLiteDatabase,
  payload: BackupPayload,
  options: RestoreOptions,
): Promise<RestoreOutcome> {
  const mode: RestoreMode = options.mode;
  const tables = payload.tables ?? {};
  const validation = validatePayload(payload);
  if (!validation.ok) {
    throw new BackupError(
      'validation_failed',
      `Backup validation failed: ${validation.errors[0]?.message ?? 'unknown error'}`,
    );
  }

  const inserted: Record<string, number> = {};
  const skipped: Record<string, number> = {};
  for (const spec of BACKUP_TABLES) {
    inserted[spec.name] = 0;
    skipped[spec.name] = 0;
  }

  const fileIds = idSetsFor(tables);

  await db.withTransactionAsync(async () => {
    if (mode === 'replace') {
      // Children first so a FK-enabled connection never blocks the wipe.
      for (const spec of [...BACKUP_TABLES].reverse()) {
        await db.runAsync(`DELETE FROM ${spec.name}`);
      }
      // Reset AUTOINCREMENT counters so re-inserted ids cannot collide later.
      try {
        await db.runAsync(
          'DELETE FROM sqlite_sequence WHERE name IN (' +
            BACKUP_TABLES.map((s) => `'${s.name}'`).join(',') +
            ')',
        );
      } catch {
        // sqlite_sequence only exists once an AUTOINCREMENT table has a row.
      }
    }

    // Maps an id in the backup file to the id it now has locally.
    const idMap = new Map<string, Map<string, number | string>>();
    for (const spec of BACKUP_TABLES) {
      idMap.set(spec.name, new Map());
    }

    for (const spec of BACKUP_TABLES) {
      const map = idMap.get(spec.name)!;
      const rows = tables[spec.name] ?? [];

      for (const original of rows) {
        const row = clearDangling(spec, original, fileIds);

        // Point every reference at the id the parent will actually have here.
        //
        // This MUST run before the duplicate check. A row's natural key often
        // includes its parent id, and in merge mode that parent may live under a
        // completely different local id. Checking first would compare a file id
        // against a local id, find no match, and insert a duplicate of every
        // child. Parents are always processed before their children (the
        // manifest is in FK-safe order), so the map is already populated.
        //
        // A missing entry means the parent was absent from the file, and
        // clearDangling already nulled those columns, so this is defensive.
        for (const ref of spec.refs) {
          const value = row[ref.column];
          if (value === null || value === undefined) {
            continue;
          }
          const mapped = idMap.get(ref.table)?.get(String(value));
          row[ref.column] = mapped !== undefined ? mapped : null;
        }

        if (mode === 'merge' && (await findExisting(db, spec, row))) {
          // Merge never overwrites. Record where the file's id now lives so
          // children of this row still resolve to the pre-existing parent.
          skipped[spec.name] = (skipped[spec.name] ?? 0) + 1;
          if (spec.hasId && row.id !== null && row.id !== undefined) {
            const local = await db.getFirstAsync<{ id: number }>(
              `SELECT id FROM ${spec.name} WHERE ${naturalKeyWhere(spec, row)} LIMIT 1`,
              ...naturalKeyParams(spec, row),
            );
            if (local) {
              map.set(String(row.id), local.id);
            }
          }
          continue;
        }

        if (mode === 'merge' && spec.hasId) {
          // Fresh row: drop the file's id and let SQLite assign a new one,
          // otherwise it collides with a local row that already owns that id.
          delete row.id;
        }

        const columns = spec.columns.filter((c) => c in row);
        const result = await db.runAsync(
          insertStatement(spec, row),
          ...insertParams(row, columns),
        );
        if (spec.hasId && original.id !== null && original.id !== undefined) {
          map.set(String(original.id), result.lastInsertRowId);
        }
        inserted[spec.name] = (inserted[spec.name] ?? 0) + 1;
      }
    }
  });

  return {
    mode,
    inserted,
    skipped,
    safetyBackupUri: null,
    warnings: validation.warnings,
  };
}

function naturalKeyWhere(spec: TableSpec, row: Row): string {
  return spec.mergeKeys
    .map((k) =>
      normaliseKeyValue(row[k]) === null ? `"${k}" IS NULL` : `"${k}" = ?`,
    )
    .join(' AND ');
}

function naturalKeyParams(spec: TableSpec, row: Row): (string | number)[] {
  return spec.mergeKeys
    .map((k) => normaliseKeyValue(row[k]))
    .filter((v): v is string | number => v !== null);
}

function normaliseKeyValue(value: unknown): string | number | null {
  // undefined and null must behave identically so a partially-shaped row can
  // never produce a `"col" = ?` with an undefined bind.
  if (value === null || value === undefined) {
    return null;
  }
  return value as string | number;
}

/** Full restore flow: safety backup, parse, validate, apply. */
export async function restoreBackup(
  db: SQLiteDatabase,
  uri: string,
  options: RestoreOptions,
): Promise<RestoreOutcome> {
  let raw: string;
  try {
    raw = await readBackupFile(uri);
  } catch (cause) {
    throw new BackupError(
      'file_missing',
      'The selected backup file no longer exists.',
      cause,
    );
  }

  // Parse first: an unparsable file must not cost the user a safety backup.
  const { payload } = await parseBackupFile(raw, options.password);

  const validation = validatePayload(payload);
  if (!validation.ok) {
    throw new BackupError(
      'validation_failed',
      `Backup validation failed: ${validation.errors[0]?.message ?? 'unknown error'}`,
    );
  }

  // Always snapshot first. Merge skips duplicates but can still insert many
  // rows, so "only replace is destructive" is not a safe assumption.
  const safety = await createSafetyBackup(db);

  try {
    const outcome = await applyRestore(db, payload, options);
    return { ...outcome, safetyBackupUri: safety?.uri ?? null };
  } catch (error) {
    // Make the safety file discoverable so the data is never simply lost.
    throw new BackupError(
      'restore_failed',
      safety
        ? `Restore failed and was rolled back. Your previous data is safe in ${safety.uri}.`
        : 'Restore failed and was rolled back. No data was changed.',
      error,
    );
  }
}

/**
 * Hands a stored backup to the user: the system share sheet on native, a file
 * download in the browser. Resolves false when the platform cannot present it,
 * so the UI can say the file is still in the backup folder rather than implying
 * a share happened.
 */
export async function shareBackup(entry: {
  uri: string;
  name: string;
}): Promise<boolean> {
  return presentBackupFile(entry);
}

export { pickBackupFile };
export { deleteBackupFile } from './store';

// Public surface for the UI: the format constants, the error type it maps to a
// localized message, and the value types it needs to render choices.
export {
  BACKUP_EXTENSION,
  BACKUP_FORMAT_VERSION,
  BACKUP_MIME_TYPE,
  BackupError,
  CIPHER_ALGORITHM,
  KDF_ALGORITHM,
  PBKDF2_ITERATIONS,
  type RestoreMode,
  type RestoreOutcome,
  type ValidationIssue,
};
