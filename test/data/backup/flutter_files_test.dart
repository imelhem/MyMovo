// Backups written by Flutter must restore in the legacy app, which still
// ships hotfixes until the rollout completes. This writes them with the real
// Flutter code; legacy-rn/test/migration-export/flutter-backup-import.test.ts
// restores them with the real legacy code.
//
// Regenerate after a format change:
//   MYMOVO_WRITE_FIXTURES=1 flutter test test/data/backup/flutter_files_test.dart
//   cd legacy-rn && npx jest test/migration-export/flutter-backup-import
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/backup/backup.dart';
import 'package:mymovo/data/backup/store.dart';
import 'package:mymovo/data/db/open_database.dart';

import '../../support/fake_media.dart';

const dir = 'test/fixtures/backup';
// Non-ASCII on purpose: both sides must UTF-8 encode the password.
const password = 'Flütter-مرحبا-42';
const vehicleName = 'Hilux — فريق ٢';

void main() {
  test('Flutter-written fixtures exist and match the expectations', () async {
    if (Platform.environment['MYMOVO_WRITE_FIXTURES'] == '1') {
      await _write();
    }
    final expected = jsonDecode(
      File('$dir/flutter_v1_expected.json').readAsStringSync(),
    ) as JsonMap;
    for (final (name, pw) in [
      ('flutter_v1_plain.mymovo', null),
      ('flutter_v1_encrypted.mymovo', password),
    ]) {
      final payload = await parseBackupFile(
        File('$dir/$name').readAsStringSync(),
        pw,
      );
      final tables = payload['tables'] as JsonMap;
      expect({
        for (final e in tables.entries) e.key: (e.value as List).length,
      }, expected['tableRowCounts']);
    }
  }, timeout: const Timeout(Duration(minutes: 3)));
}

Future<void> _write() async {
  final db = openMemoryDatabase();
  final root = await Directory.systemTemp.createTemp('mymovo_fixtures');
  try {
    final service = BackupService(
      db,
      FileBackupStore(() async => root, FakeMedia()),
      appVersion: '2.0.0',
    );
    final v = await db.customInsert(
      'INSERT INTO vehicles (name, make, model, fuel_type, odometer, '
      "odometer_unit) VALUES ('$vehicleName', 'Toyota', 'Hilux', 'Diesel', "
      "120500, 'km')",
    );
    await db.customStatement(
      'INSERT INTO expenses (vehicle_id, date, category, amount, discount) '
      "VALUES ($v, '2026-12-01', 'Tolls', 12.5, 0)",
    );
    // 64.0 is a REAL Dart writes as `64.0`; legacy must read it as 64.
    await db.customStatement(
      'INSERT INTO fuel_logs (vehicle_id, date, odometer, liters, cost, '
      "full_tank) VALUES ($v, '2026-12-02', 120400, 64.0, 98.73, 1)",
    );
    final payload = await service.buildPayload();
    final plain = await service.serializeBackup(payload, encrypt: false);
    final sealed = await service.serializeBackup(
      payload,
      encrypt: true,
      password: password,
    );
    File('$dir/flutter_v1_plain.mymovo').writeAsStringSync(jsonEncode(plain));
    File('$dir/flutter_v1_encrypted.mymovo')
        .writeAsStringSync(jsonEncode(sealed));
    final tables = payload['tables'] as Map;
    File('$dir/flutter_v1_expected.json').writeAsStringSync(
      '${const JsonEncoder.withIndent('  ').convert({
        'password': password,
        'vehicleName': vehicleName,
        'tableRowCounts': {for (final e in tables.entries) e.key: (e.value as List).length},
      })}\n',
    );
  } finally {
    await db.close();
    await root.delete(recursive: true);
  }
}
