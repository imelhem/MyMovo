// Phase 0 on-device check: run AFTER the Flutter build has been installed over
// a legacy React Native install that has real data (docs/migration/TRACKER.md
// §2, plan §4). It opens the user's data exactly as the app does at startup.
//
//   flutter test integration_test/legacy_upgrade_test.dart -d <device> \
//     --dart-define=EXPECT_VEHICLES="Name A|Name B" \
//     --dart-define=EXPECT_LANGUAGE=ar \
//     --dart-define=BACKUP_PASSWORD=...
//
// Every number it measures is printed as a `PHASE0` line for the tracker.
//
// WARNING: `flutter test` UNINSTALLS the app when an on-device run ends, which
// deletes the app's data. Run it only on an emulator or a test phone, and
// snapshot the data first if you need it again:
//   adb exec-out run-as mymovo.mypp tar -cf - files databases > snap.tar
// Restore into a debuggable install with:
//   adb exec-in run-as mymovo.mypp tar -xf - < snap.tar
// Full procedure: docs/migration/PHASE0_RESULTS.md.
import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mymovo/app/bootstrap.dart';
import 'package:mymovo/data/backup/backup.dart';
import 'package:mymovo/data/db/database.dart';
import 'package:mymovo/data/db/legacy_location.dart';
import 'package:mymovo/data/legacy/legacy_files.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import 'backup_fixture.g.dart';

const expectVehicles = String.fromEnvironment('EXPECT_VEHICLES');
const expectLanguage = String.fromEnvironment('EXPECT_LANGUAGE');
const backupPassword = String.fromEnvironment('BACKUP_PASSWORD');

void report(String key, Object value) =>
    // ignore: avoid_print
    print('PHASE0 $key: $value');

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late SharedPreferences prefs;

  setUpAll(() async {
    final file = await LegacyLocation.databaseFile();
    report('db.path', file.path);
    report('db.existedBeforeOpen', file.existsSync());
    final ready = await bootstrap();
    db = ready.db;
    prefs = ready.prefs;
  });

  test('legacy database opened in place with its rows', () async {
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    report('db.user_version', version.data.values.single);
    expect(version.data.values.single, AppDatabase.latestSchemaVersion);

    for (final t in db.allTables) {
      final n = await db
          .customSelect('SELECT count(*) AS n FROM "${t.actualTableName}"')
          .getSingle();
      report('rows.${t.actualTableName}', n.read<int>('n'));
    }
    final vehicles = await db
        .customSelect(
          'SELECT name, make, model, odometer, photo_uri FROM vehicles',
        )
        .get();
    report('vehicles', vehicles.map((r) => r.data).toList());
    if (expectVehicles.isNotEmpty) {
      final names = vehicles.map((r) => r.read<String?>('name')).toSet();
      for (final name in expectVehicles.split('|')) {
        expect(
          names,
          contains(name),
          reason: 'vehicle "$name" survived update',
        );
      }
    }
    final fk = await db.customSelect('PRAGMA foreign_key_check').get();
    final integrity = await db
        .customSelect('PRAGMA integrity_check')
        .getSingle();
    report('db.foreign_key_check', fk.length);
    report('db.integrity_check', integrity.data.values.single);
    expect(fk, isEmpty);
    expect(integrity.data.values.single, 'ok');
  });

  test('photo and attachment URIs resolve to files', () async {
    final rows = await db
        .customSelect(
          "SELECT photo_uri FROM vehicles WHERE photo_uri IS NOT NULL AND photo_uri <> ''",
        )
        .get();
    final root = await LegacyLocation.documentRoot();
    report('documentRoot', root.path);
    for (final r in rows) {
      final stored = r.read<String>('photo_uri');
      final asStored = File(Uri.parse(stored).toFilePath()).existsSync();
      final resolved = LegacyFiles.resolve(stored, root);
      report(
        'photo',
        '$stored storedPathExists=$asStored resolved=${resolved?.path}',
      );
      expect(resolved?.existsSync(), isTrue);
    }
    report('photos.checked', rows.length);
  });

  test('legacy preferences were imported', () {
    report('prefs.language', prefs.getString(PrefKeys.language) ?? '(none)');
    report(
      'prefs.onboarding',
      prefs.getString(PrefKeys.onboardingCompleted) ?? '(none)',
    );
    if (expectLanguage.isNotEmpty) {
      expect(prefs.getString(PrefKeys.language), expectLanguage);
    }
    expect(prefs.getString(PrefKeys.onboardingCompleted), isNotNull);
  });

  test('legacy-made backup fixture decrypts natively; PBKDF2 timing', () async {
    report('pbkdf2.impl', Cryptography.instance.runtimeType);
    final sw = Stopwatch()..start();
    final payload = await parseBackupFile(fixtureBackup, fixturePassword);
    report('backup.fixture.decryptMs', sw.elapsedMilliseconds);
    final vehicles = (payload['tables'] as Map)['vehicles'] as List;
    expect((vehicles.single as Map)['name'], fixtureVehicleName);
  });

  test('backups the legacy app wrote on this device decrypt', () async {
    final dir = Directory(
      p.join((await LegacyLocation.documentRoot()).path, 'backups'),
    );
    final files = dir.existsSync()
        ? dir
              .listSync()
              .whereType<File>()
              .where((f) => f.path.endsWith('.mymovo'))
              .toList()
        : <File>[];
    report('backups.found', files.map((f) => p.basename(f.path)).toList());
    for (final f in files) {
      final raw = await f.readAsString();
      if ((jsonDecode(raw) as Map)['encrypted'] == true &&
          backupPassword.isEmpty) {
        report(
          'backup.${p.basename(f.path)}',
          'encrypted; no BACKUP_PASSWORD given',
        );
        continue;
      }
      final sw = Stopwatch()..start();
      final payload = await parseBackupFile(raw, backupPassword);
      final counts = {
        for (final e in (payload['tables'] as Map).entries)
          e.key: (e.value as List).length,
      };
      report(
        'backup.${p.basename(f.path)}',
        'encrypted=${(jsonDecode(raw) as Map)['encrypted']} ms=${sw.elapsedMilliseconds} rows=$counts',
      );
    }
  });
}
