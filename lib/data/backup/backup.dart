// Port of legacy-rn/src/backup/index.ts: export, inspect, parse, validate
// and restore (replace or merge) `.mymovo` backups.
import 'dart:convert';

import '../db/database.dart' show AppDatabase;
import '../sql.dart';
import 'crypto.dart';
import 'store.dart';
import 'tables.dart';
import 'types.dart';

typedef JsonMap = Map<String, dynamic>;

/// Upgrades a payload written by an older format, one version at a time.
/// v0 was an internal prototype with the tables at the payload root.
final Map<int, JsonMap Function(JsonMap)> _upgraders = {
  0: (payload) => {...payload, 'tables': payload['tables'] ?? payload},
};

JsonMap _upgradePayload(JsonMap payload, int from) {
  var current = payload;
  for (var v = from; v < backupFormatVersion; v++) {
    final step = _upgraders[v];
    if (step != null) current = step(current);
  }
  return current;
}

/// The backup engine over one database and one backup folder.
class BackupService {
  BackupService(
    this.db,
    this.store, {
    required this.appVersion,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final AppDatabase db;
  final BackupStore store;
  final String appVersion;
  final DateTime Function() _now;

  String _stamp() => jsIsoString(_now()).replaceAll(RegExp('[:.]'), '-');

  // -------------------------------------------------------------- export

  /// Reads every manifest table, by its pinned column list.
  Future<JsonMap> buildPayload() async {
    final tables = <String, List<BackupRow>>{};
    for (final spec in backupTables) {
      final columns = spec.columns.map((c) => '"$c"').join(', ');
      final rows = await db
          .customSelect('SELECT $columns FROM ${spec.name}')
          .get();
      tables[spec.name] = [
        for (final row in rows) {for (final c in spec.columns) c: row.data[c]},
      ];
    }
    return {
      'schema': {
        'appVersion': appVersion,
        'exportedAt': jsIsoString(_now()),
        'includeAttachments': false,
      },
      'tables': tables,
      'attachments': {'files': <Object>[]},
    };
  }

  /// The file envelope. [password] seals the payload when [encrypt].
  Future<JsonMap> serializeBackup(
    JsonMap payload, {
    required bool encrypt,
    String? password,
  }) async {
    final createdAt = jsIsoString(_now());
    if (!encrypt) {
      return {
        'formatVersion': backupFormatVersion,
        'appVersion': appVersion,
        'createdAt': createdAt,
        'encrypted': false,
        'payload': payload,
      };
    }
    final sealed = await encryptJson(jsonEncode(payload), password ?? '');
    return {
      'formatVersion': backupFormatVersion,
      'appVersion': appVersion,
      'createdAt': createdAt,
      'encrypted': true,
      'algorithm': cipherAlgorithm,
      'kdf': kdfAlgorithm,
      'iterations': sealed.iterations,
      'salt': sealed.salt,
      'iv': sealed.iv,
      'ciphertext': sealed.ciphertext,
    };
  }

  /// Writes `<fileName ?? mymovo-<stamp>>.mymovo` to the backup folder.
  Future<({StoredBackup stored, JsonMap file})> exportBackup({
    required bool encrypt,
    String? password,
    String? fileName,
  }) async {
    final file = await serializeBackup(
      await buildPayload(),
      encrypt: encrypt,
      password: password,
    );
    final name = '${fileName ?? 'mymovo-${_stamp()}'}.$backupExtension';
    final stored = await store.write(name, jsonEncode(file));
    return (stored: stored, file: file);
  }

  /// Snapshots the current data to a plaintext file before a restore.
  Future<StoredBackup> createSafetyBackup() async {
    final file = await serializeBackup(await buildPayload(), encrypt: false);
    return store.write(
      'mymovo-safety-${_stamp()}.$backupExtension',
      jsonEncode(file),
    );
  }

  Future<String> _read(String uri) async {
    try {
      return await store.read(uri);
    } catch (cause) {
      throw BackupException(
        'file_missing',
        'The selected backup file no longer exists.',
        cause,
      );
    }
  }

  /// Pick-time metadata, WITHOUT decrypting: a corrupt or newer file fails
  /// here, before the user types a password.
  Future<BackupInfo> inspectBackup(String uri) async {
    final raw = await _read(uri);
    final envelope = _parseEnvelope(raw);
    final version = envelope.parsed['appVersion'];
    return BackupInfo(
      uri: uri,
      sizeBytes: utf8.encode(raw).length,
      formatVersion: envelope.formatVersion,
      appVersion: version is String ? version : 'unknown',
      createdAt: envelope.createdAt,
      encrypted: envelope.encrypted,
    );
  }

  /// Full restore: parse, validate, safety backup, apply.
  Future<RestoreOutcome> restoreBackup(
    String uri, {
    required RestoreMode mode,
    String? password,
  }) async {
    final raw = await _read(uri);
    // Parse first: an unreadable file must not cost a safety backup.
    final payload = await parseBackupFile(raw, password);
    final validation = validatePayload(payload);
    if (!validation.ok) throw _validationFailed(validation);
    // Always snapshot: merge can still insert many rows.
    final safety = await createSafetyBackup();
    try {
      final outcome = await applyRestore(db, payload, mode);
      return outcome.withSafetyBackup(safety.uri);
    } catch (error) {
      throw BackupException(
        'restore_failed',
        'Restore failed and was rolled back. Your previous data is safe in '
            '${safety.uri}.',
        error,
      );
    }
  }
}

// ------------------------------------------------------------- parsing

typedef _Envelope = ({
  JsonMap parsed,
  int formatVersion,
  String createdAt,
  bool encrypted,
});

bool _isWhole(Object? v) => v is num && v.isFinite && v == v.truncate();

_Envelope _parseEnvelope(String raw) {
  final Object? parsed;
  try {
    parsed = jsonDecode(raw);
  } on FormatException catch (cause) {
    throw BackupException(
      'corrupt_file',
      'This file is not valid JSON and appears to be corrupt.',
      cause,
    );
  }
  if (parsed is! JsonMap) {
    throw const BackupException(
      'corrupt_file',
      'This file is not a myMovo backup.',
    );
  }
  final version = parsed['formatVersion'];
  if (!_isWhole(version) || (version as num) < 0) {
    throw const BackupException(
      'corrupt_file',
      'This file has no valid format version and is not a myMovo backup.',
    );
  }
  if (version > backupFormatVersion) {
    throw BackupException(
      'unsupported_version',
      'This backup was created by a newer version of myMovo (format '
          '$version; this app understands $backupFormatVersion). Update the '
          'app before restoring.',
    );
  }
  final createdAt = parsed['createdAt'];
  if (createdAt is! String) {
    throw const BackupException(
      'corrupt_file',
      'This backup has no creation date.',
    );
  }
  final encrypted = parsed['encrypted'];
  if (encrypted is! bool) {
    throw const BackupException(
      'corrupt_file',
      'This file has no recognisable backup payload.',
    );
  }
  if (encrypted &&
      (parsed['algorithm'] != cipherAlgorithm ||
          parsed['kdf'] != kdfAlgorithm ||
          parsed['salt'] is! String ||
          parsed['iv'] is! String ||
          parsed['ciphertext'] is! String ||
          parsed['iterations'] is! num)) {
    throw const BackupException(
      'corrupt_file',
      'This encrypted backup is missing its cipher parameters.',
    );
  }
  return (
    parsed: parsed,
    formatVersion: version.toInt(),
    createdAt: createdAt,
    encrypted: encrypted,
  );
}

/// Parses and authenticates a file; returns its (upgraded) payload.
/// Order: envelope, version, password, payload shape.
Future<JsonMap> parseBackupFile(String raw, [String? password]) async {
  final envelope = _parseEnvelope(raw);
  final parsed = envelope.parsed;
  if (envelope.encrypted) {
    if (password == null || password.isEmpty) {
      // Nothing was tried: ask for a password, never call it wrong.
      throw const BackupException(
        'password_required',
        'This backup is encrypted. Enter its password to restore it.',
      );
    }
    final json = await decryptToJson((
      salt: parsed['salt'] as String,
      iv: parsed['iv'] as String,
      iterations: parsed['iterations'] as num,
      ciphertext: parsed['ciphertext'] as String,
    ), password);
    return _parsePayload(json, envelope.formatVersion);
  }
  if (parsed['payload'] is! JsonMap) {
    throw const BackupException(
      'corrupt_file',
      'This file has no recognisable backup payload.',
    );
  }
  return _parsePayload(parsed['payload'], envelope.formatVersion);
}

JsonMap _parsePayload(Object? json, int formatVersion) {
  Object? value;
  try {
    value = json is String ? jsonDecode(json) : json;
  } on FormatException catch (cause) {
    throw BackupException(
      'corrupt_file',
      'The decrypted backup is not valid JSON.',
      cause,
    );
  }
  if (value is! JsonMap) {
    throw const BackupException(
      'invalid_schema',
      'The backup does not contain a tables section.',
    );
  }
  // Upgrade before the shape check: v0 keeps its tables at the root.
  final upgraded = _upgradePayload(value, formatVersion);
  if (upgraded['tables'] is! JsonMap) {
    throw const BackupException(
      'invalid_schema',
      'The backup does not contain a tables section.',
    );
  }
  return upgraded;
}

// ---------------------------------------------------------- validation

/// JS `String(value)` for ids: `1` and `1.0` are the same id.
String _idKey(Object? v) => _isWhole(v) ? (v as num).toInt().toString() : '$v';

List<dynamic> _rows(JsonMap tables, String name) =>
    tables[name] is List ? tables[name] as List : const [];

Map<String, Set<String>> _idSets(JsonMap tables) => {
  for (final spec in backupTables)
    if (spec.hasId)
      spec.name: {
        for (final row in _rows(tables, spec.name))
          if (row is Map && row['id'] != null) _idKey(row['id']),
      },
};

const _maxWarnings = 200;

/// Schema, required-table and referential checks. A dangling soft reference
/// is a warning (it is cleared on restore); a dangling hard one is an error.
ValidationResult validatePayload(JsonMap payload) {
  final errors = <ValidationIssue>[];
  final warnings = <ValidationIssue>[];
  final counts = <String, int>{};
  final tables = payload['tables'];
  if (tables is! JsonMap) {
    errors.add(
      const ValidationIssue(
        severity: 'error',
        code: 'invalid_schema',
        message: 'The backup has no tables section.',
      ),
    );
    return ValidationResult(
      ok: false,
      errors: errors,
      warnings: warnings,
      counts: counts,
    );
  }

  for (final spec in backupTables) {
    final present = tables.containsKey(spec.name);
    if (!present) {
      if (spec.optional) {
        warnings.add(
          ValidationIssue(
            severity: 'warning',
            code: 'missing_optional_table',
            message:
                'This backup predates the "${spec.name}" table, so none of '
                'its rows are included.',
            table: spec.name,
          ),
        );
      } else {
        errors.add(
          ValidationIssue(
            severity: 'error',
            code: 'missing_table',
            message:
                'Required table "${spec.name}" is missing from the backup.',
            table: spec.name,
          ),
        );
      }
    } else if (tables[spec.name] is! List) {
      // Legacy checks this for required tables only; an optional table that
      // is not a list crashed its restore, so it is an error here too.
      errors.add(
        ValidationIssue(
          severity: 'error',
          code: 'invalid_table',
          message: 'Table "${spec.name}" is not a list of rows.',
          table: spec.name,
        ),
      );
    } else if (!spec.optional) {
      counts[spec.name] = (tables[spec.name] as List).length;
    }
  }
  if (errors.isNotEmpty) {
    return ValidationResult(
      ok: false,
      errors: errors,
      warnings: warnings,
      counts: counts,
    );
  }

  final idSets = _idSets(tables);
  void warn(ValidationIssue issue) {
    if (warnings.length < _maxWarnings) {
      warnings.add(issue);
    } else if (warnings.length == _maxWarnings) {
      warnings.add(
        const ValidationIssue(
          severity: 'warning',
          code: 'warnings_truncated',
          message: 'Further warnings were suppressed.',
        ),
      );
    }
  }

  for (final spec in backupTables) {
    final rows = _rows(tables, spec.name);
    for (var index = 0; index < rows.length; index++) {
      final row = rows[index];
      if (row is! Map) {
        errors.add(
          ValidationIssue(
            severity: 'error',
            code: 'invalid_row',
            message: 'Row $index of "${spec.name}" is not an object.',
            table: spec.name,
          ),
        );
        continue;
      }
      for (final column in spec.columns) {
        if (!row.containsKey(column)) {
          warn(
            ValidationIssue(
              severity: 'warning',
              code: 'missing_column',
              message:
                  '"${spec.name}" row $index has no "$column" column; it '
                  'will be stored as NULL.',
              table: spec.name,
            ),
          );
        }
      }
      for (final ref in spec.refs) {
        final value = row[ref.column];
        if (value == null) continue;
        // A composite-key parent has no single id column.
        final targetIds = idSets[ref.table];
        if (targetIds == null || targetIds.contains(_idKey(value))) continue;
        if (ref.soft) {
          warn(
            ValidationIssue(
              severity: 'warning',
              code: 'dangling_soft_reference',
              message:
                  '"${spec.name}" row $index points at ${ref.table} '
                  '${_idKey(value)}, which is not in the backup. The value '
                  'will be cleared.',
              table: spec.name,
            ),
          );
        } else {
          errors.add(
            ValidationIssue(
              severity: 'error',
              code: 'dangling_reference',
              message:
                  '"${spec.name}" row $index points at ${ref.table} '
                  '${_idKey(value)}, which is not in the backup.',
              table: spec.name,
            ),
          );
        }
      }
    }
  }
  return ValidationResult(
    ok: errors.isEmpty,
    errors: errors,
    warnings: warnings,
    counts: counts,
  );
}

BackupException _validationFailed(ValidationResult validation) =>
    BackupException(
      'validation_failed',
      'Backup validation failed: '
          '${validation.errors.firstOrNull?.message ?? 'unknown error'}',
    );

// ------------------------------------------------------------- restore

String _naturalKeyWhere(TableSpec spec, Map row) => spec.mergeKeys
    .map((k) => row[k] == null ? '"$k" IS NULL' : '"$k" = ?')
    .join(' AND ');

List<Object?> _naturalKeyParams(TableSpec spec, Map row) => [
  for (final k in spec.mergeKeys)
    if (row[k] != null) row[k],
];

/// Applies a validated payload in ONE transaction.
///
/// Replace: wipe, then insert verbatim, keeping the file's ids.
/// Merge: per row, point references at local ids, skip a natural-key
/// duplicate (never overwrite), else insert under a fresh local id.
Future<RestoreOutcome> applyRestore(
  AppDatabase db,
  JsonMap payload,
  RestoreMode mode,
) async {
  final validation = validatePayload(payload);
  if (!validation.ok) throw _validationFailed(validation);
  final tables = payload['tables'] as JsonMap;
  final inserted = {for (final s in backupTables) s.name: 0};
  final skipped = {for (final s in backupTables) s.name: 0};
  final fileIds = _idSets(tables);

  Future<bool> exists(TableSpec spec, Map row) async {
    if (spec.mergeKeys.isEmpty) return false;
    // Without every key column the key is untrustworthy: treat it as new.
    if (spec.mergeKeys.any((k) => !row.containsKey(k))) return false;
    // SELECT 1: app_settings and vehicle_drivers have no id column.
    final found = await db
        .customSelect(
          'SELECT 1 AS hit FROM ${spec.name} WHERE '
          '${_naturalKeyWhere(spec, row)} LIMIT 1',
          variables: sqlArgs(_naturalKeyParams(spec, row)),
        )
        .getSingleOrNull();
    return found != null;
  }

  await db.transaction(() async {
    if (mode == RestoreMode.replace) {
      // Children first, so foreign keys never block the wipe.
      for (final spec in backupTables.reversed) {
        await db.customStatement('DELETE FROM ${spec.name}');
      }
      // Reset AUTOINCREMENT counters. sqlite_sequence exists only once an
      // AUTOINCREMENT table has had a row.
      final hasSequence = await db
          .customSelect(
            "SELECT 1 FROM sqlite_master WHERE name = 'sqlite_sequence'",
          )
          .getSingleOrNull();
      if (hasSequence != null) {
        final names = backupTables.map((s) => "'${s.name}'").join(',');
        await db.customStatement(
          'DELETE FROM sqlite_sequence WHERE name IN ($names)',
        );
      }
    }

    // File id -> local id, per table.
    final idMap = {for (final s in backupTables) s.name: <String, Object>{}};

    for (final spec in backupTables) {
      final map = idMap[spec.name]!;
      for (final original in _rows(tables, spec.name).cast<Map>()) {
        final row = Map<String, Object?>.from(original);
        // Clear references to rows absent from the file.
        for (final ref in spec.refs) {
          final value = row[ref.column];
          final targetIds = fileIds[ref.table];
          if (value != null &&
              targetIds != null &&
              !targetIds.contains(_idKey(value))) {
            row[ref.column] = null;
          }
        }
        // Remap BEFORE the duplicate check: a natural key often includes
        // the parent id, which may differ locally. Parents come first in
        // the manifest, so the map is already filled.
        for (final ref in spec.refs) {
          final value = row[ref.column];
          if (value == null) continue;
          row[ref.column] = idMap[ref.table]?[_idKey(value)];
        }

        if (mode == RestoreMode.merge && await exists(spec, row)) {
          skipped[spec.name] = skipped[spec.name]! + 1;
          // Children of this row must still find the existing parent.
          if (spec.hasId && row['id'] != null) {
            final local = await db
                .customSelect(
                  'SELECT id FROM ${spec.name} WHERE '
                  '${_naturalKeyWhere(spec, row)} LIMIT 1',
                  variables: sqlArgs(_naturalKeyParams(spec, row)),
                )
                .getSingleOrNull();
            if (local != null) {
              map[_idKey(row['id'])] = local.data['id']!;
            }
          }
          continue;
        }

        // A fresh merged row gets a new local id, so it cannot collide.
        if (mode == RestoreMode.merge && spec.hasId) row.remove('id');

        final columns = spec.columns.where(row.containsKey).toList();
        final id = await db.customInsert(
          'INSERT INTO ${spec.name} (${columns.map((c) => '"$c"').join(', ')}) '
          'VALUES (${List.filled(columns.length, '?').join(', ')})',
          variables: sqlArgs([for (final c in columns) row[c]]),
        );
        if (spec.hasId && original['id'] != null) {
          map[_idKey(original['id'])] = id;
        }
        inserted[spec.name] = inserted[spec.name]! + 1;
      }
    }
  });

  return RestoreOutcome(
    mode: mode,
    inserted: inserted,
    skipped: skipped,
    warnings: validation.warnings,
  );
}
