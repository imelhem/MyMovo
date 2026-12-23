import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/db/database.dart';
import 'package:mymovo/data/db/open_database.dart';
import 'package:mymovo/data/legacy/legacy_kv_store.dart';
import 'package:path/path.dart' as p;

/// Files written ON A DEVICE by the production legacy build (1.0.16, code 23):
/// app data of `mymovo.mypp` captured with `run-as ... tar` right after the
/// in-place update, before the Flutter app first opened it (2026-12-23,
/// Android 17 emulator). Recent writes are only in the WAL sidecar, as on a
/// real phone. See docs/migration/PHASE0_RESULTS.md.
const snapshot = 'test/fixtures/legacy/device_1.0.16';

void main() {
  late Directory app;
  setUp(() {
    app = Directory.systemTemp.createTempSync('mymovo_device_');
    for (final f in Directory(
      snapshot,
    ).listSync(recursive: true).whereType<File>()) {
      final rel = p.relative(f.path, from: snapshot);
      File(p.join(app.path, rel)).parent.createSync(recursive: true);
      f.copySync(p.join(app.path, rel));
    }
  });
  tearDown(() => app.deleteSync(recursive: true));

  test(
    'device-written legacy DB (with WAL) opens in place, nothing lost',
    () async {
      final db = openDatabaseFile(
        File(p.join(app.path, 'files/SQLite/vehico.db')),
      );
      final v = await db.customSelect('PRAGMA user_version').getSingle();
      expect(v.data.values.single, AppDatabase.latestSchemaVersion);
      final vehicle = await db
          .customSelect(
            'SELECT name, make, model, odometer, photo_uri FROM vehicles',
          )
          .getSingle();
      expect(vehicle.data['name'], 'Hilux Flota');
      expect(vehicle.data['odometer'], 121351);
      expect(
        vehicle.read<String>('photo_uri'),
        'file:///data/user/0/mymovo.mypp/files/vehicle-photos/vehicle-1798054940992.jpg',
      );
      final fuel = await db
          .customSelect('SELECT odometer, liters FROM fuel_logs')
          .getSingle();
      expect(fuel.data, {'odometer': 121350, 'liters': 64.2});
      expect(
        await db.customSelect('SELECT 1 FROM expenses').get(),
        hasLength(1),
      );
      expect(
        await db.customSelect('SELECT 1 FROM reminders').get(),
        hasLength(3),
      );
      expect(await db.hasTable('reminder_log_links'), isTrue);
      final integrity = await db
          .customSelect('PRAGMA integrity_check')
          .getSingle();
      expect(integrity.data.values.single, 'ok');
      await db.close();
    },
  );

  test('device-written AsyncStorage values are read', () {
    final values = LegacyKv.readAndroid(
      LegacyKv.androidStore(Directory(p.join(app.path, 'files'))),
    );
    // The legacy app stores the onboarding flag as '1', not 'true'.
    expect(values, {'app_language': 'es', 'vehico_onboarding_completed': '1'});
  });
}
