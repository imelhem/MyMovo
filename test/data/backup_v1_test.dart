import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/backup/backup_file.dart';

/// Backups written by the legacy app must open in Flutter (plan §4.5).
/// Fixtures: `cd legacy-rn && npx jest test/migration-export`.
const dir = 'test/fixtures/backup';

void main() {
  final expected = jsonDecode(
    File('$dir/v1_expected.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final password = expected['password'] as String;

  void checkPayload(Map<String, dynamic> payload) {
    final tables = payload['tables'] as Map<String, dynamic>;
    final counts = {
      for (final e in tables.entries) e.key: (e.value as List).length,
    };
    expect(counts, expected['tableRowCounts']);
    final vehicle = (tables['vehicles'] as List).single as Map;
    expect(vehicle['name'], expected['vehicleName']);
  }

  test('reads a plaintext v1 backup', () async {
    final env = BackupEnvelope.parse(
      File('$dir/v1_plain.mymovo').readAsStringSync(),
    );
    expect(env.encrypted, isFalse);
    expect(env.appVersion, '1.0.16');
    checkPayload(await env.payload());
  });

  test('decrypts an encrypted v1 backup made by the legacy app', () async {
    final env = BackupEnvelope.parse(
      File('$dir/v1_encrypted.mymovo').readAsStringSync(),
    );
    expect(env.encrypted, isTrue);
    checkPayload(await env.payload(password: password));
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('a wrong password fails as decrypt_failed', () async {
    final env = BackupEnvelope.parse(
      File('$dir/v1_encrypted.mymovo').readAsStringSync(),
    );
    await expectLater(
      env.payload(password: 'wrong'),
      throwsA(
        isA<BackupException>().having((e) => e.code, 'code', 'decrypt_failed'),
      ),
    );
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('rejects non-backup files', () {
    expect(
      () => BackupEnvelope.parse('{"hello": 1}'),
      throwsA(isA<BackupException>()),
    );
  });
}
