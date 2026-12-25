// The pre-migration copy of vehico.db (Milleem's openLocalDatabase pattern).
import 'dart:io';

import 'package:drift/drift.dart' show MigrationStrategy;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/db/database.dart';
import 'package:mymovo/data/db/db_snapshot.dart';
import 'package:mymovo/data/db/open_database.dart';
import 'package:sqlite3/sqlite3.dart';

/// A database whose migration damages the data, then throws.
class _FailingMigration extends AppDatabase {
  _FailingMigration(super.e);

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await customStatement('DELETE FROM vehicles');
      throw StateError('step failed');
    },
  );
}

void main() {
  late Directory dir;
  late File file;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('mymovo-snapshot-');
    file = File('${dir.path}/vehico.db');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  /// What the RN app leaves: the legacy schema (schema.drift is it,
  /// verbatim), a row of data and user_version 0, which RN never set.
  Future<void> legacyDatabase() async {
    final app = openDatabaseFile(file);
    await app.customStatement(
      "INSERT INTO vehicles (make, model) VALUES ('Toyota', 'Hilux')",
    );
    await app.customStatement('PRAGMA user_version = 0');
    await app.close();
  }

  int userVersion(String path) {
    final db = sqlite3.open(path, mode: OpenMode.readOnly);
    try {
      return db.select('PRAGMA user_version').single.values.first! as int;
    } finally {
      db.close();
    }
  }

  Future<void> launch() async => (await openWithSnapshot(file)).close();

  test('the first launch over the RN app keeps a copy of the old file, '
      'removed after three clean launches', () async {
    await legacyDatabase();
    final snapshot = DatabaseSnapshot(file);
    await launch();
    expect(snapshot.version, 0);
    expect(userVersion('${file.path}.pre-v0'), 0);
    expect(userVersion(file.path), AppDatabase.latestSchemaVersion);
    await launch();
    expect(snapshot.version, 0, reason: 'two clean launches so far');
    await launch();
    expect(snapshot.version, isNull);
    expect(File('${file.path}.pre-v0').existsSync(), isFalse);
    expect(File('${file.path}.snapshot-launches').existsSync(), isFalse);
  });

  test('a fresh install takes no copy', () async {
    await launch();
    expect(DatabaseSnapshot(file).version, isNull);
  });

  test('a failed step puts the old file back and says so', () async {
    await legacyDatabase();
    await expectLater(
      openWithSnapshot(file, open: (f) => _FailingMigration(NativeDatabase(f))),
      throwsA(
        isA<DatabaseMigrationException>()
            .having((e) => e.from, 'from', 0)
            .having((e) => e.to, 'to', AppDatabase.latestSchemaVersion),
      ),
    );
    final db = sqlite3.open(file.path);
    addTearDown(db.close);
    expect(db.select('SELECT make FROM vehicles').single['make'], 'Toyota');
    expect(userVersion(file.path), 0);
    expect(DatabaseSnapshot(file).version, isNull);
  });

  test(
    'after the copy is restored the next launch migrates normally',
    () async {
      await legacyDatabase();
      await expectLater(
        openWithSnapshot(
          file,
          open: (f) => _FailingMigration(NativeDatabase(f)),
        ),
        throwsA(isA<DatabaseMigrationException>()),
      );
      final db = await openWithSnapshot(file);
      addTearDown(db.close);
      final rows = await db.customSelect('SELECT make FROM vehicles').get();
      expect(rows.single.data['make'], 'Toyota');
    },
  );
}
