/**
 * Backup file format and shared types.
 *
 * A `.mymovo` file is a single UTF-8 JSON document. Two envelope shapes exist,
 * discriminated by `encrypted`:
 *
 *   Plaintext (default)
 *   {
 *     "formatVersion": 1,
 *     "appVersion": "1.0.0",
 *     "createdAt": "2026-09-29T14:20:22.000Z",
 *     "encrypted": false,
 *     "payload": { ... }
 *   }
 *
 *   Encrypted
 *   {
 *     "formatVersion": 1,
 *     "appVersion": "1.0.0",
 *     "createdAt": "2026-09-29T14:20:22.000Z",
 *     "encrypted": true,
 *     "algorithm": "AES-256-GCM",
 *     "kdf": "PBKDF2-HMAC-SHA256",
 *     "iterations": 600000,
 *     "salt": "<base64 16 bytes>",
 *     "iv": "<base64 12 bytes>",
 *     "ciphertext": "<base64 ciphertext||tag>"
 *   }
 *
 * Metadata (formatVersion, appVersion, createdAt) stays in the clear in BOTH
 * shapes. That is deliberate: the restore screen must show the creation date
 * and app version before the user is asked for a password, and none of those
 * fields are sensitive. The user DATA — the entire payload — is what the
 * passphrase protects.
 */

export const BACKUP_FORMAT_VERSION = 1;
export const BACKUP_EXTENSION = 'mymovo';
export const BACKUP_MIME_TYPE = 'application/json';

/** Bumped only for a breaking envelope change. */
export const CIPHER_ALGORITHM = 'AES-256-GCM';
export const KDF_ALGORITHM = 'PBKDF2-HMAC-SHA256';

/**
 * OWASP-recommended floor for PBKDF2-HMAC-SHA256. Costs ~2.6s of pure-JS work
 * on a desktop and materially longer on a budget phone, so every call site must
 * show progress rather than appearing to hang.
 */
export const PBKDF2_ITERATIONS = 600_000;

export const SALT_BYTES = 16;
/** 96-bit nonce is the AES-GCM standard; 12 bytes, never reused per key. */
export const IV_BYTES = 12;
export const AUTH_TAG_BYTES = 16;
export const KEY_BYTES = 32; // AES-256

export type RestoreMode = 'replace' | 'merge';

/** A single row as read from SQLite, keyed by column name. */
export type Row = Record<string, string | number | null>;

export type TableData = Record<string, Row[]>;

/**
 * The exported data. `tables` is keyed by table name; `attachments` is a
 * reserved slot for the future binary attachment strategy and is always an
 * empty object in formatVersion 1 (metadata only, never image bytes).
 */
export type BackupPayload = {
  schema: {
    /** Present so a restore can detect a payload produced by a newer app. */
    appVersion: string;
    exportedAt: string;
    includeAttachments: boolean;
  };
  tables: TableData;
  attachments: {
    /** v1: always empty. See `AttachmentBundle` for the v2 design. */
    files: never[];
  };
};

/**
 * Future (formatVersion 2) attachment bundle — designed here, implemented in a
 * later version so v1 files stay byte-compatible.
 *
 * Photos and invoice scans currently live as files in
 * `Paths.document/vehicle-photos` and `Paths.document/attachments`, referenced
 * by URI from `vehicles.photo_uri`, `expenses.attachments`,
 * `maintenance_records.attachments`, `routes.attachments` and
 * `readings.attachments`. v1 exports the METADATA only, so a restored database
 * points at file URIs that do not exist on the target device.
 *
 * v2 would add, keyed by original absolute URI:
 *   { version: 2, includeAttachments: true,
 *     attachments: { files: [{ uri, name, mimeType, bytesBase64, sha256 }] } }
 * and on restore rewrite every `*_uri` / `attachments` column through the map
 * from old URI to newly written file URI. Embedding is opt-in because a single
 * vehicle photo set can add tens of megabytes to the JSON and roughly doubles
 * with base64 overhead.
 */
export type AttachmentBundle = never;

export type PlaintextBackup = {
  formatVersion: number;
  appVersion: string;
  createdAt: string;
  encrypted: false;
  payload: BackupPayload;
};

export type EncryptedBackup = {
  formatVersion: number;
  appVersion: string;
  createdAt: string;
  encrypted: true;
  algorithm: typeof CIPHER_ALGORITHM;
  kdf: typeof KDF_ALGORITHM;
  iterations: number;
  salt: string;
  iv: string;
  /** base64 of ciphertext with the 16-byte GCM tag appended. */
  ciphertext: string;
};

export type BackupFile = PlaintextBackup | EncryptedBackup;

export type ExportOptions = {
  /** When false the payload is written as plain JSON. */
  encrypt: boolean;
  /** Required when `encrypt` is true. */
  password?: string;
  /** Reserved for v2. Always false in formatVersion 1. */
  includeAttachments?: boolean;
  /** Overrides the generated filename stem; used by tests. */
  fileName?: string;
};

export type RestoreOptions = {
  mode: RestoreMode;
  /** Required when the file is encrypted. */
  password?: string;
};

export type ValidationIssue = {
  severity: 'error' | 'warning';
  code: string;
  message: string;
  table?: string;
  rowId?: number | string;
};

export type ValidationResult = {
  ok: boolean;
  errors: ValidationIssue[];
  warnings: ValidationIssue[];
  /** Rows per table, for the pre-import summary. */
  counts: Record<string, number>;
};

export type RestoreOutcome = {
  mode: RestoreMode;
  /** Rows actually inserted. In replace mode this is every row in the file. */
  inserted: Record<string, number>;
  /** Rows skipped because an equivalent row already existed (merge only). */
  skipped: Record<string, number>;
  safetyBackupUri: string | null;
  warnings: ValidationIssue[];
};

/** Thrown for any condition that must abort the restore. */
export class BackupError extends Error {
  readonly code: string;
  readonly cause?: unknown;
  constructor(code: string, message: string, cause?: unknown) {
    super(message);
    this.name = 'BackupError';
    this.code = code;
    this.cause = cause;
  }
}
