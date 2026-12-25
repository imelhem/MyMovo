// Startup skips repairSchema while PRAGMA schema_version is unchanged, and
// runs it again after anything (an RN hotfix build, say) changes the schema.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/db/database.dart';
import 'package:mymovo/data/db/open_database.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  late Directory dir;
  late File file;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('mymovo-schema-check-');
    file = File('${dir.path}/vehico.db');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Future<void> launch() async => (await openWithSnapshot(file)).close();

  String? stamp() {
    final db = sqlite3.open(file.path);
    try {
      final rows = db.select('SELECT value FROM app_settings WHERE key = ?', [
        AppDatabase.schemaCheckedKey,
      ]);
      return rows.isEmpty ? null : rows.single['value'] as String;
    } finally {
      db.close();
    }
  }

  bool hasTable(String name) {
    final db = sqlite3.open(file.path);
    try {
      return db.select(
        "SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = ?",
        [name],
      ).isNotEmpty;
    } finally {
      db.close();
    }
  }

  test('the stamp records the schema it checked and stays put', () async {
    await launch();
    final first = stamp();
    expect(first, endsWith(':${AppDatabase.latestSchemaVersion}'));
    await launch();
    expect(stamp(), first);
  });

  test('a schema change made outside the app triggers repair again', () async {
    await launch();
    final before = stamp();
    // What an older build could leave: a lazily created table missing.
    final raw = sqlite3.open(file.path);
    raw.execute('DROP TABLE reminder_log_links');
    raw.close();
    expect(hasTable('reminder_log_links'), isFalse);
    await launch();
    expect(hasTable('reminder_log_links'), isTrue);
    expect(stamp(), isNot(before));
  });

  test('an unchanged schema with a stale stamp format still repairs', () async {
    await launch();
    final raw = sqlite3.open(file.path);
    raw.execute("UPDATE app_settings SET value = 'old' WHERE key = ?", [
      AppDatabase.schemaCheckedKey,
    ]);
    raw.close();
    await launch();
    expect(stamp(), endsWith(':${AppDatabase.latestSchemaVersion}'));
  });
}
