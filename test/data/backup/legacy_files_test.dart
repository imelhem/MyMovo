// Backups written by the legacy app must restore in Flutter (plan §4.5).
// Fixtures: `cd legacy-rn && npx jest test/migration-export`.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/backup/backup.dart';
import 'package:mymovo/data/backup/store.dart';
import 'package:mymovo/data/backup/types.dart';
import 'package:mymovo/data/db/open_database.dart';

import '../../support/fake_media.dart';

const dir = 'test/fixtures/backup';

void main() {
  final expected = jsonDecode(
    File('$dir/v1_expected.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final password = expected['password'] as String;

  void checkPayload(JsonMap payload) {
    final tables = payload['tables'] as JsonMap;
    final counts = {
      for (final e in tables.entries) e.key: (e.value as List).length,
    };
    expect(counts, expected['tableRowCounts']);
    final vehicle = (tables['vehicles'] as List).single as Map;
    expect(vehicle['name'], expected['vehicleName']);
  }

  test('reads a plaintext v1 backup', () async {
    final payload = await parseBackupFile(
      File('$dir/v1_plain.mymovo').readAsStringSync(),
    );
    checkPayload(payload);
    expect(validatePayload(payload).ok, isTrue);
  });

  test('decrypts an encrypted v1 backup made by the legacy app', () async {
    final raw = File('$dir/v1_encrypted.mymovo').readAsStringSync();
    checkPayload(await parseBackupFile(raw, password));
    await expectLater(
      parseBackupFile(raw, 'wrong'),
      throwsA(
        isA<BackupException>().having((e) => e.code, 'code', 'decrypt_failed'),
      ),
    );
  }, timeout: const Timeout(Duration(minutes: 3)));

  test('restores a legacy file into the Flutter database (replace)', () async {
    final db = openMemoryDatabase();
    final root = await Directory.systemTemp.createTemp('mymovo_legacy');
    addTearDown(() async {
      await db.close();
      await root.delete(recursive: true);
    });
    final service = BackupService(
      db,
      FileBackupStore(() async => root, FakeMedia()),
      appVersion: '2.0.0',
    );
    final stored = await service.store.write(
      'legacy.mymovo',
      File('$dir/v1_plain.mymovo').readAsStringSync(),
    );
    final info = await service.inspectBackup(stored.uri);
    expect(info.appVersion, '1.0.16');
    expect(info.encrypted, isFalse);

    await service.restoreBackup(stored.uri, mode: RestoreMode.replace);

    final counts = expected['tableRowCounts'] as Map<String, dynamic>;
    for (final e in counts.entries) {
      final n =
          (await db
                  .customSelect('SELECT COUNT(*) AS n FROM ${e.key}')
                  .getSingle())
              .read<int>('n');
      expect(n, e.value, reason: e.key);
    }
  });
}
