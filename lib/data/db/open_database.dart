import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:sqlite3/sqlite3.dart';

import 'database.dart';
import 'db_snapshot.dart';
import 'legacy_location.dart';

/// Connection settings the legacy app applied on every open
/// (legacy-rn/src/db/database.ts `initializeDatabase`). They run outside any
/// transaction: SQLite ignores `foreign_keys` inside one, and `journal_mode`
/// can't change inside one.
void configureConnection(Database db) {
  db.execute('PRAGMA busy_timeout = 3000;');
  db.execute('PRAGMA journal_mode = WAL;');
  db.execute('PRAGMA foreign_keys = ON;');
}

/// Opens [file] (WAL sidecars included) as the app database.
AppDatabase openDatabaseFile(File file, {String? seedJson}) => AppDatabase(
  NativeDatabase.createInBackground(file, setup: configureConnection),
  seedJson: seedJson,
);

/// Opens the on-device database at the legacy location, creating it there on
/// a fresh install. The first query runs drift's migration.
Future<AppDatabase> openAppDatabase() async {
  final file = await LegacyLocation.databaseFile();
  final seed = await rootBundle.loadString('assets/seed/legacy_seed.json');
  return openWithSnapshot(file, seedJson: seed);
}

/// A schema step threw. The database was put back as it was before it
/// (from its snapshot), so nothing is lost; this build just can't use it.
class DatabaseMigrationException implements Exception {
  DatabaseMigrationException(this.from, this.to, this.cause);
  final int from;
  final int to;
  final Object cause;
  @override
  String toString() => 'Migration v$from → v$to failed: $cause';
}

/// Opens [file] and runs drift's migration, guarded by a [DatabaseSnapshot]
/// when it changes existing data: the first Flutter launch over the RN app
/// (user_version 0) and every later schema bump. If the step throws, the copy
/// goes back in place and [DatabaseMigrationException] is thrown.
Future<AppDatabase> openWithSnapshot(
  File file, {
  String? seedJson,
  AppDatabase Function(File file)? open,
}) async {
  final snapshot = DatabaseSnapshot(file);
  const to = AppDatabase.latestSchemaVersion;
  final from = snapshot.versionNeedingSnapshot(to);
  if (from != null) snapshot.take(from);
  final db = (open ?? (f) => openDatabaseFile(f, seedJson: seedJson))(file);
  try {
    await db.customSelect('SELECT 1').get();
  } catch (e) {
    try {
      await db.close();
    } catch (_) {}
    if (from != null && snapshot.restore()) {
      throw DatabaseMigrationException(from, to, e);
    }
    rethrow;
  }
  snapshot.noteCleanLaunch();
  return db;
}

/// In-memory database for tests.
AppDatabase openMemoryDatabase({String? seedJson}) => AppDatabase(
  NativeDatabase.memory(setup: (db) => db.execute('PRAGMA foreign_keys = ON;')),
  seedJson: seedJson,
);

/// A migration error the UI can show instead of crash-looping.
class DatabaseOpenException implements Exception {
  DatabaseOpenException(this.cause);
  final Object cause;
  @override
  String toString() => 'Could not open the MyMovo database: $cause';
}

/// Opens, wrapping failures. Kept separate so tests can call [openAppDatabase].
Future<AppDatabase> openAppDatabaseGuarded() async {
  try {
    return await openAppDatabase();
  } on Object catch (e) {
    throw DatabaseOpenException(e);
  }
}

/// Lets tests use a [QueryExecutor] directly.
AppDatabase openWithExecutor(QueryExecutor e, {String? seedJson}) =>
    AppDatabase(e, seedJson: seedJson);
