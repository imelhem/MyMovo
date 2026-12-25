// Port of legacy-rn/src/backup/crypto.ts: AES-256-GCM under a
// PBKDF2-HMAC-SHA256 key. Legacy used @noble (pure JS); this uses
// `cryptography`, native on Android and iOS through cryptography_flutter.
// Both append the 16-byte GCM tag to the ciphertext, use no AAD and encode
// the password as UTF-8, so files move between the apps either way.
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

import 'types.dart';

/// The sealed fields of an encrypted envelope.
typedef Sealed = ({String salt, String iv, int iterations, String ciphertext});

final _random = Random.secure();

/// CSPRNG bytes. Never a predictable source: that defeats the cipher.
Uint8List randomBytes(int length) =>
    Uint8List.fromList([for (var i = 0; i < length; i++) _random.nextInt(256)]);

/// 256-bit key. Slow on purpose (600k iterations): callers show progress.
Future<SecretKey> deriveKey(
  String password,
  List<int> salt, [
  int iterations = pbkdf2Iterations,
]) => Pbkdf2(
  macAlgorithm: Hmac.sha256(),
  iterations: iterations,
  bits: keyBytes * 8,
).deriveKey(secretKey: SecretKey(utf8.encode(password)), nonce: salt);

Future<Sealed> encryptJson(
  String plaintext,
  String password, [
  int iterations = pbkdf2Iterations,
]) async {
  if (password.isEmpty) {
    throw const BackupException(
      'empty_password',
      'A password is required to encrypt a backup.',
    );
  }
  if (iterations < pbkdf2Iterations) {
    // Refuse to weaken a file we ourselves produce.
    throw BackupException(
      'weak_iterations',
      'Refusing to encrypt with $iterations iterations; minimum is '
          '$pbkdf2Iterations.',
    );
  }
  final salt = randomBytes(saltBytes);
  final iv = randomBytes(ivBytes);
  final key = await deriveKey(password, salt, iterations);
  final box = await AesGcm.with256bits().encrypt(
    utf8.encode(plaintext),
    secretKey: key,
    nonce: iv,
  );
  return (
    salt: base64Encode(salt),
    iv: base64Encode(iv),
    iterations: iterations,
    ciphertext: base64Encode([...box.cipherText, ...box.mac.bytes]),
  );
}

/// Decrypts and AUTHENTICATES. A wrong password and a tampered file both
/// fail as `decrypt_failed`, so the app cannot be used as an oracle.
Future<String> decryptToJson(
  ({String salt, String iv, num iterations, String ciphertext}) sealed,
  String password,
) async {
  if (password.isEmpty) {
    throw const BackupException('empty_password', 'A password is required.');
  }
  final iterations = sealed.iterations;
  if (!iterations.isFinite ||
      iterations != iterations.truncateToDouble() ||
      iterations < pbkdf2Iterations) {
    throw BackupException(
      'weak_iterations',
      'This file claims $iterations KDF iterations, below the supported '
          'minimum of $pbkdf2Iterations. It was not produced by this app.',
    );
  }
  final Uint8List salt, iv, data;
  try {
    salt = base64Decode(sealed.salt);
    iv = base64Decode(sealed.iv);
    data = base64Decode(sealed.ciphertext);
  } on FormatException catch (cause) {
    throw BackupException(
      'corrupt_file',
      'The backup file is not valid base64 and appears to be corrupt.',
      cause,
    );
  }
  if (salt.length != saltBytes || iv.length != ivBytes) {
    throw const BackupException(
      'corrupt_file',
      'The backup file has a malformed salt or initialisation vector.',
    );
  }
  if (data.length < authTagBytes) {
    throw const BackupException(
      'corrupt_file',
      'The backup file is shorter than an authentication tag.',
    );
  }
  final key = await deriveKey(password, salt, iterations.toInt());
  try {
    final clear = await AesGcm.with256bits().decrypt(
      SecretBox(
        data.sublist(0, data.length - authTagBytes),
        nonce: iv,
        mac: Mac(data.sublist(data.length - authTagBytes)),
      ),
      secretKey: key,
    );
    // TextDecoder semantics: malformed UTF-8 is replaced, never thrown.
    return utf8.decode(clear, allowMalformed: true);
  } on SecretBoxAuthenticationError catch (cause) {
    throw BackupException(
      'decrypt_failed',
      'Incorrect password, or the file has been modified.',
      cause,
    );
  }
}
