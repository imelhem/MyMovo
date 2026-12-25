// Ports legacy-rn/test/unit/backup/crypto.test.ts (the base64 helpers are
// dart:convert's and are not re-tested).
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/backup/crypto.dart';
import 'package:mymovo/data/backup/types.dart';

const payload = '{"tables":{"vehicles":[{"id":1,"name":"Hilux – ١٢٣"}]}}';
const slow = Timeout(Duration(minutes: 3));

Matcher throwsCode(String code) =>
    throwsA(isA<BackupException>().having((e) => e.code, 'code', code));

void main() {
  group('randomBytes', () {
    test('returns the requested length and never repeats', () {
      expect(randomBytes(16), hasLength(16));
      final seen = {for (var i = 0; i < 50; i++) base64Encode(randomBytes(16))};
      expect(seen, hasLength(50));
    });
  });

  group('deriveKey', () {
    final salt = Uint8List(16);
    Future<List<int>> key(String pw, List<int> s) async =>
        (await deriveKey(pw, s, 1000)).extractBytes();

    test(
      'is 32 bytes, deterministic, and depends on salt and password',
      () async {
        final a = await key('pw', salt);
        expect(a, hasLength(32));
        expect(await key('pw', salt), a);
        expect(await key('pw', Uint8List(16)..[0] = 1), isNot(a));
        expect(await key('other', salt), isNot(a));
      },
    );
  });

  group('encryptJson / decryptToJson', () {
    test('round-trips at the production count with fresh salt and IV; '
        'rejects a wrong password and every kind of tampering', () async {
      final sealed = await encryptJson(payload, 'pw');
      expect(sealed.iterations, pbkdf2Iterations);
      expect(base64Decode(sealed.salt), hasLength(16));
      expect(base64Decode(sealed.iv), hasLength(12));

      Future<String> open(
        Sealed s, {
        String password = 'pw',
        String? salt,
        String? iv,
        num? iterations,
        String? ciphertext,
      }) => decryptToJson((
        salt: salt ?? s.salt,
        iv: iv ?? s.iv,
        iterations: iterations ?? s.iterations,
        ciphertext: ciphertext ?? s.ciphertext,
      ), password);

      expect(await open(sealed), payload);
      await expectLater(
        open(sealed, password: 'wrong'),
        throwsCode('decrypt_failed'),
      );

      final bytes = base64Decode(sealed.ciphertext);
      final flipped = Uint8List.fromList(bytes)..[0] ^= 1;
      await expectLater(
        open(sealed, ciphertext: base64Encode(flipped)),
        throwsCode('decrypt_failed'),
      );
      await expectLater(
        open(
          sealed,
          ciphertext: base64Encode(bytes.sublist(0, bytes.length - 16)),
        ),
        throwsCode('decrypt_failed'),
      );
      await expectLater(
        open(sealed, ciphertext: base64Encode(bytes.sublist(0, 4))),
        throwsCode('corrupt_file'),
      );
      await expectLater(
        open(sealed, salt: base64Encode(randomBytes(8))),
        throwsCode('corrupt_file'),
      );
      await expectLater(
        open(sealed, iv: base64Encode(randomBytes(16))),
        throwsCode('corrupt_file'),
      );
      await expectLater(
        open(sealed, iv: base64Encode(randomBytes(12))),
        throwsCode('decrypt_failed'),
      );
      await expectLater(
        open(sealed, salt: base64Encode(randomBytes(16))),
        throwsCode('decrypt_failed'),
      );
      await expectLater(
        open(sealed, ciphertext: '!!'),
        throwsCode('corrupt_file'),
      );
      for (final iterations in [1.5, double.nan, 1000]) {
        await expectLater(
          open(sealed, iterations: iterations),
          throwsCode('weak_iterations'),
        );
      }

      final second = await encryptJson(payload, 'pw');
      expect(second.salt, isNot(sealed.salt));
      expect(second.iv, isNot(sealed.iv));
      expect(second.ciphertext, isNot(sealed.ciphertext));
    }, timeout: slow);

    test('refuses weak iteration counts and empty passwords', () async {
      for (final iterations in [0, -1, 1, 599999]) {
        await expectLater(
          encryptJson(payload, 'pw', iterations),
          throwsCode('weak_iterations'),
        );
      }
      await expectLater(encryptJson(payload, ''), throwsCode('empty_password'));
      await expectLater(
        decryptToJson((
          salt: '',
          iv: '',
          iterations: 600000,
          ciphertext: '',
        ), ''),
        throwsCode('empty_password'),
      );
    });
  });
}
