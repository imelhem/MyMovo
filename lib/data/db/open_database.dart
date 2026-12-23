import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:sqlite3/sqlite3.dart';

import 'database.dart';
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
  final db = openDatabaseFile(file, seedJson: seed);
  await db.customSelect('SELECT 1').get();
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
