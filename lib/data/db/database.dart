import 'dart:convert';

import 'package:drift/drift.dart';

import 'schema_repair.dart';

part 'database.g.dart';

/// The MyMovo database: the legacy React Native `vehico.db`, opened in place.
///
/// The schema lives in `schema.drift`, copied from the real legacy schema.
/// The legacy app never set `PRAGMA user_version`, so drift sees 0 on both a
/// fresh install and every legacy DB, and calls [MigrationStrategy.onCreate]
/// for both. [_onCreate] tells them apart by checking for the `vehicles`
/// table.
@DriftDatabase(include: {'schema.drift'})
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e, {this.seedJson});

  /// The legacy fresh-install seed rows (assets/seed/legacy_seed.json).
  /// When null, a fresh database is created without seed rows (tests).
  final String? seedJson;

  /// v1: the legacy React Native schema as of release 1.0.16 (code 23).
  static const latestSchemaVersion = 1;

  @override
  int get schemaVersion => latestSchemaVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: _onCreate,
    onUpgrade: (m, from, to) async {
      // Add `if (from < N)` steps here. Keep them additive until the
      // legacy-rn build is retired (docs/FLUTTER_MIGRATION_PLAN.md §5 Phase 8).
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
      await _repairIfSchemaChanged();
    },
  );

  /// app_settings key holding `<PRAGMA schema_version>:<latestSchemaVersion>`
  /// as of the last [repairSchema] run.
  static const schemaCheckedKey = 'flutter_schema_checked';

  /// Runs [repairSchema] (adds any table, column or index the schema expects
  /// but an older install lacks, e.g. the lazily created reminder_log_links)
  /// only when the schema may have changed since it last ran. SQLite bumps
  /// `schema_version` on every schema change, whoever makes it (an RN hotfix
  /// build included), so an unchanged stamp means nothing to repair. This
  /// saves a full table and column scan on every launch.
  Future<void> _repairIfSchemaChanged() async {
    Future<String> stamp() async {
      final row = await customSelect('PRAGMA schema_version').getSingle();
      return '${row.data.values.first}:$latestSchemaVersion';
    }

    String? seen;
    try {
      seen =
          (await customSelect(
                'SELECT value FROM app_settings WHERE key = ?',
                variables: [Variable.withString(schemaCheckedKey)],
              ).getSingleOrNull())?.data['value']
              as String?;
    } catch (_) {
      // No app_settings yet: repair creates it.
    }
    if (seen != null && seen == await stamp()) return;
    await repairSchema(this, Migrator(this));
    await customStatement(
      "INSERT OR REPLACE INTO app_settings (key, value, updated_at) VALUES (?, ?, datetime('now'))",
      [schemaCheckedKey, await stamp()],
    );
  }

  Future<void> _onCreate(Migrator m) async {
    if (await hasTable('vehicles')) {
      // A legacy React Native database: keep every row, fill schema gaps.
      await repairSchema(this, m);
      return;
    }
    await m.createAll();
    final seed = seedJson;
    if (seed != null) await insertLegacySeed(seed);
  }

  Future<bool> hasTable(String name) async {
    final rows = await customSelect(
      "SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = ?",
      variables: [Variable.withString(name)],
    ).get();
    return rows.isNotEmpty;
  }

  /// Inserts the legacy app's first-launch rows (lists, Owner user, checklist
  /// and reminder templates, seed-version markers) with fresh timestamps.
  Future<void> insertLegacySeed(String json) async {
    final seed = jsonDecode(json) as Map<String, dynamic>;
    await transaction(() async {
      // The seed is keyed by table name, not dependency order: check FKs at
      // commit instead of per row.
      await customStatement('PRAGMA defer_foreign_keys = ON');
      for (final entry in seed.entries) {
        for (final row in (entry.value as List).cast<Map<String, dynamic>>()) {
          final values = Map.of(row)
            ..removeWhere((k, _) => k == 'created_at' || k == 'updated_at');
          final columns = values.keys.toList();
          await customInsert(
            'INSERT INTO "${entry.key}" (${columns.map((c) => '"$c"').join(', ')}) '
            'VALUES (${List.filled(columns.length, '?').join(', ')})',
            variables: [for (final c in columns) _variable(values[c])],
          );
        }
      }
    });
  }

  static Variable<Object> _variable(Object? value) => switch (value) {
    null => const Variable(null),
    final int v => Variable.withInt(v),
    final double v => Variable.withReal(v),
    final String v => Variable.withString(v),
    final bool v => Variable.withInt(v ? 1 : 0),
    _ => throw ArgumentError('Unsupported seed value: $value'),
  };
}
