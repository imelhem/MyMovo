// Port of legacy-rn/src/backup/types.ts: the `.mymovo` file format and the
// shared backup types.
//
// A `.mymovo` file is one UTF-8 JSON document. Two envelope shapes exist,
// told apart by `encrypted`:
//
//   Plaintext: { formatVersion, appVersion, createdAt, encrypted: false,
//                payload: { schema, tables, attachments } }
//   Encrypted: { formatVersion, appVersion, createdAt, encrypted: true,
//                algorithm: "AES-256-GCM", kdf: "PBKDF2-HMAC-SHA256",
//                iterations, salt, iv, ciphertext }
//
// Metadata stays in the clear in both shapes, so the restore screen can
// show it before asking for a password. Only the payload is sealed.
//
// The format is shared with the legacy app in BOTH directions: a file either
// app writes must restore in the other (docs/migration/TRACKER.md).

const backupFormatVersion = 1;
const backupExtension = 'mymovo';
const backupMimeType = 'application/json';

const cipherAlgorithm = 'AES-256-GCM';
const kdfAlgorithm = 'PBKDF2-HMAC-SHA256';

/// OWASP floor for PBKDF2-HMAC-SHA256. Every call site shows progress.
const pbkdf2Iterations = 600000;

const saltBytes = 16;
const ivBytes = 12;
const authTagBytes = 16;
const keyBytes = 32;

enum RestoreMode { replace, merge }

/// A row as read from SQLite, keyed by column name.
typedef BackupRow = Map<String, Object?>;

/// Legacy `BackupError`: any condition that aborts a backup operation.
/// [code] picks the message (`backup.errors.<code>`).
class BackupException implements Exception {
  const BackupException(this.code, this.message, [this.cause]);

  final String code;
  final String message;
  final Object? cause;

  @override
  String toString() => 'BackupException($code): $message';
}

class ValidationIssue {
  const ValidationIssue({
    required this.severity,
    required this.code,
    required this.message,
    this.table,
  });

  /// `error` or `warning`.
  final String severity;
  final String code;
  final String message;
  final String? table;
}

class ValidationResult {
  const ValidationResult({
    required this.ok,
    required this.errors,
    required this.warnings,
    required this.counts,
  });

  final bool ok;
  final List<ValidationIssue> errors;
  final List<ValidationIssue> warnings;

  /// Rows per table.
  final Map<String, int> counts;
}

class RestoreOutcome {
  const RestoreOutcome({
    required this.mode,
    required this.inserted,
    required this.skipped,
    required this.warnings,
    this.safetyBackupUri,
  });

  final RestoreMode mode;

  /// Rows inserted. In replace mode, every row in the file.
  final Map<String, int> inserted;

  /// Rows skipped because an equal row already existed (merge only).
  final Map<String, int> skipped;
  final String? safetyBackupUri;
  final List<ValidationIssue> warnings;

  int get insertedTotal => inserted.values.fold(0, (a, b) => a + b);
  int get skippedTotal => skipped.values.fold(0, (a, b) => a + b);

  RestoreOutcome withSafetyBackup(String? uri) => RestoreOutcome(
    mode: mode,
    inserted: inserted,
    skipped: skipped,
    warnings: warnings,
    safetyBackupUri: uri,
  );
}

/// A backup file in the backup folder.
class StoredBackup {
  const StoredBackup({
    required this.uri,
    required this.name,
    required this.sizeBytes,
    required this.modifiedAt,
  });

  /// Opaque handle (an absolute path); pass it back to the store.
  final String uri;
  final String name;
  final int sizeBytes;

  /// Epoch milliseconds; 0 when unknown.
  final int modifiedAt;
}

/// Pick-time metadata of a backup file, read without decrypting it.
class BackupInfo {
  const BackupInfo({
    required this.uri,
    required this.sizeBytes,
    required this.formatVersion,
    required this.appVersion,
    required this.createdAt,
    required this.encrypted,
  });

  final String uri;
  final int sizeBytes;
  final int formatVersion;
  final String appVersion;
  final String createdAt;
  final bool encrypted;
}

/// JavaScript's `Date.prototype.toISOString()`: UTC, always milliseconds,
/// e.g. `2026-09-29T14:20:22.000Z`. Dart's own form prints microseconds
/// when present, which legacy never writes.
String jsIsoString(DateTime time) {
  final t = time.toUtc();
  String two(int v) => v.toString().padLeft(2, '0');
  final ms = t.millisecond.toString().padLeft(3, '0');
  return '${t.year.toString().padLeft(4, '0')}-${two(t.month)}-${two(t.day)}'
      'T${two(t.hour)}:${two(t.minute)}:${two(t.second)}.${ms}Z';
}
