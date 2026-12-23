import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/legacy/legacy_kv_store.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('mymovo_kv_'));
  tearDown(() => tmp.deleteSync(recursive: true));

  test('reads language and onboarding from the Android RKStorage DB', () {
    final filesDir = Directory('${tmp.path}/files')..createSync();
    final store = LegacyKv.androidStore(filesDir)
      ..parent.createSync(recursive: true);
    final db = sqlite3.open(store.path)
      ..execute(
        'CREATE TABLE catalystLocalStorage (key TEXT UNIQUE NOT NULL, value TEXT NOT NULL)',
      )
      ..execute(
        "INSERT INTO catalystLocalStorage VALUES ('app_language', 'ar'), "
        "('vehico_onboarding_completed', 'true'), ('other', 'x')",
      );
    db.close();

    expect(LegacyKv.readAndroid(store), {
      'app_language': 'ar',
      'vehico_onboarding_completed': 'true',
    });
  });

  test('reads values from the iOS manifest', () {
    final manifest = LegacyKv.iosManifest(tmp)
      ..parent.createSync(recursive: true);
    manifest.writeAsStringSync(jsonEncode({'app_language': 'ru', 'big': null}));
    expect(LegacyKv.readIos(manifest), {'app_language': 'ru'});
  });

  test('missing or broken stores read as empty', () {
    expect(LegacyKv.readAndroid(File('${tmp.path}/none')), isEmpty);
    final bad = File('${tmp.path}/manifest.json')..writeAsStringSync('{oops');
    expect(LegacyKv.readIos(bad), isEmpty);
  });
}
