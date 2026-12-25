import 'dart:io';

import 'package:drift/drift.dart' hide isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/db/database.dart';
import 'package:mymovo/data/db/open_database.dart';
import 'package:sqlite3/sqlite3.dart' as raw;

/// The Flutter schema must be the legacy schema, column for column, so the
/// Flutter build can open a legacy `vehico.db` in place (plan §4.1–4.2).
///
/// Fixtures come from the REAL legacy boot:
/// `cd legacy-rn && npx jest test/migration-export`.
const fixtureDir = 'test/fixtures/legacy';

/// Tables the legacy app creates lazily, so a fresh legacy DB lacks them.
const lazyLegacyTables = {'reminder_log_links'};

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('mymovo_db_'));
  tearDown(() => tmp.deleteSync(recursive: true));

  File copyFixture() =>
      File('$fixtureDir/fresh_install.db').copySync('${tmp.path}/vehico.db');

  test('fresh drift schema matches the legacy schema exactly', () async {
    final db = openMemoryDatabase();
    await db.customSelect('SELECT 1').get();
    final legacy = raw.sqlite3.open('$fixtureDir/fresh_install.db');
    addTearDown(legacy.close);
    addTearDown(db.close);

    final legacyTables = _names(
      legacy.select(
        "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%'",
      ),
    );
    final driftTables = {for (final t in db.allTables) t.actualTableName};
    expect(driftTables.difference(lazyLegacyTables), legacyTables);

    for (final table in legacyTables) {
      for (final pragma in ['table_info', 'foreign_key_list', 'index_list']) {
        final expected = _normalize(
          pragma,
          legacy.select('PRAGMA $pragma("$table")'),
        );
        final actual = _normalize(
          pragma,
          (await db.customSelect('PRAGMA $pragma("$table")').get())
              .map((r) => r.data)
              .toList(),
        );
        expect(actual, expected, reason: '$table $pragma');
      }
    }
  });

  test(
    'opens a legacy database in place without losing or duplicating rows',
    () async {
      final file = copyFixture();
      final before = _rowCounts(file);
      final seed = File('$fixtureDir/seed.json').readAsStringSync();

      final db = openDatabaseFile(file, seedJson: seed);
      await db.customSelect('SELECT 1').get();
      expect(await db.hasTable('reminder_log_links'), isTrue);
      final version = await db.customSelect('PRAGMA user_version').getSingle();
      expect(version.data.values.single, AppDatabase.latestSchemaVersion);
      await db.close();

      final after = _rowCounts(file)..remove('reminder_log_links');
      expect(after, before, reason: 'legacy seed must not be inserted twice');
    },
  );

  test('a fresh install gets exactly the legacy seed rows', () async {
    final seed = File('$fixtureDir/seed.json').readAsStringSync();
    final file = File('${tmp.path}/fresh.db');
    final db = openDatabaseFile(file, seedJson: seed);
    await db.customSelect('SELECT 1').get();
    await db.close();
    expect(
      _rowCounts(file)..removeWhere((_, n) => n == 0),
      _rowCounts(File('$fixtureDir/fresh_install.db'))
        ..removeWhere((_, n) => n == 0),
    );
  });

  test('repairs columns an older legacy install lacks', () async {
    final file = copyFixture();
    final conn = raw.sqlite3.open(file.path);
    // Simulate a pre-1.0 install: vehicles without later columns.
    conn.execute('''
      PRAGMA foreign_keys = OFF;
      CREATE TABLE vehicles_old (
        id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
        make TEXT NOT NULL, model TEXT NOT NULL, year INTEGER,
        license_plate TEXT, vin TEXT,
        odometer INTEGER NOT NULL DEFAULT 0, notes TEXT,
        created_at TEXT NOT NULL DEFAULT (datetime('now')),
        updated_at TEXT NOT NULL DEFAULT (datetime('now'))
      );
      INSERT INTO vehicles_old (make, model, odometer) VALUES ('Toyota', 'Hilux', 120000);
      DROP TABLE vehicles;
      ALTER TABLE vehicles_old RENAME TO vehicles;
      DROP INDEX IF EXISTS idx_routes_vehicle_id;
    ''');
    conn.close();

    final db = openDatabaseFile(file);
    final row = await db
        .customSelect(
          'SELECT make, odometer, odometer_unit, vehicle_type, is_active FROM vehicles',
        )
        .getSingle();
    expect(row.data, {
      'make': 'Toyota',
      'odometer': 120000,
      'odometer_unit': 'km',
      'vehicle_type': 'Car',
      'is_active': 1,
    });
    final idx = await db
        .customSelect(
          "SELECT 1 FROM sqlite_master WHERE name = 'idx_routes_vehicle_id'",
        )
        .get();
    expect(idx, isNotEmpty);
    await db.close();
  });
}

Set<String> _names(Iterable<Map<String, Object?>> rows) => {
  for (final r in rows) r['name']! as String,
};

/// Drops fields that legitimately differ (sequence numbers, generated names).
List<String> _normalize(String pragma, List<Map<String, Object?>> rows) {
  final out = rows.map((r) {
    final m = Map.of(r);
    if (pragma == 'foreign_key_list') m.remove('id');
    if (pragma == 'foreign_key_list') m.remove('seq');
    if (pragma == 'index_list') m.remove('seq');
    if (pragma == 'table_info') {
      m['type'] = (m['type'] as String).toUpperCase();
      m['dflt_value'] = (m['dflt_value'] as String?)?.replaceAll(' ', '');
    }
    return (m.entries.toList()..sort((a, b) => a.key.compareTo(b.key)))
        .map((e) => '${e.key}=${e.value}')
        .join(',');
  }).toList()..sort();
  return out;
}

Map<String, int> _rowCounts(File file) {
  final conn = raw.sqlite3.open(file.path);
  try {
    final tables = _names(
      conn.select(
        "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%'",
      ),
    );
    // The Flutter app's own schema stamp (AppDatabase.schemaCheckedKey) is
    // bookkeeping, not legacy data.
    String where(String t) => t == 'app_settings'
        ? " WHERE key != '${AppDatabase.schemaCheckedKey}'"
        : '';
    return {
      for (final t in tables)
        t:
            conn.select('SELECT count(*) AS n FROM "$t"${where(t)}').first['n']
                as int,
    };
  } finally {
    conn.close();
  }
}

// Keeps the drift import used when the file is trimmed.
// ignore: unused_element
typedef _Unused = QueryExecutor;
