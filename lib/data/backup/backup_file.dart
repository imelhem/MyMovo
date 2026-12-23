import 'dart:convert';

import 'package:cryptography/cryptography.dart';

/// Reader for legacy `.mymovo` backup files, format v1
/// (legacy-rn/src/backup/types.ts, crypto.ts, index.ts).
///
/// One UTF-8 JSON document. Metadata (`formatVersion`, `appVersion`,
/// `createdAt`) is always in the clear. The payload is either inline
/// (`encrypted: false`) or sealed with AES-256-GCM under a PBKDF2-HMAC-SHA256
/// key (600,000+ iterations, 16-byte salt, 12-byte IV, tag appended to the
/// ciphertext, no AAD). The password is UTF-8 encoded.
///
/// This is the Phase 0 spike: reading only. Writing, validation and restore
/// are tracked in docs/migration/TRACKER.md (src/backup/*).
const backupFormatVersion = 1;
const minPbkdf2Iterations = 600000;
const _keyBits = 256;
const _tagBytes = 16;

class BackupException implements Exception {
  const BackupException(this.code, this.message);

  /// Same codes as the legacy `BackupError` where they overlap.
  final String code;
  final String message;

  @override
  String toString() => 'BackupException($code): $message';
}

class BackupEnvelope {
  BackupEnvelope._(this.json);

  final Map<String, dynamic> json;

  int get formatVersion => json['formatVersion'] as int;
  String get appVersion => json['appVersion'] as String;
  DateTime get createdAt => DateTime.parse(json['createdAt'] as String);
  bool get encrypted => json['encrypted'] == true;

  static BackupEnvelope parse(String text) {
    final Object? decoded;
    try {
      decoded = jsonDecode(text);
    } on FormatException {
      throw const BackupException('invalid_file', 'Not a MyMovo backup file.');
    }
    if (decoded is! Map<String, dynamic> ||
        decoded['formatVersion'] is! int ||
        decoded['encrypted'] is! bool) {
      throw const BackupException('invalid_file', 'Not a MyMovo backup file.');
    }
    final envelope = BackupEnvelope._(decoded);
    if (envelope.formatVersion > backupFormatVersion) {
      throw BackupException(
        'newer_format',
        'Backup format ${envelope.formatVersion} is newer than this app supports.',
      );
    }
    return envelope;
  }

  /// The decoded payload (`schema`, `tables`, `attachments`).
  /// [password] is required when [encrypted]. A wrong password and a tampered
  /// file both throw `decrypt_failed`, as in the legacy app.
  Future<Map<String, dynamic>> payload({String? password}) async {
    if (!encrypted) return json['payload'] as Map<String, dynamic>;
    if (password == null || password.isEmpty) {
      throw const BackupException('empty_password', 'A password is required.');
    }
    if (json['algorithm'] != 'AES-256-GCM' ||
        json['kdf'] != 'PBKDF2-HMAC-SHA256') {
      throw const BackupException('unsupported_cipher', 'Unsupported cipher.');
    }
    final iterations = json['iterations'];
    if (iterations is! int || iterations < minPbkdf2Iterations) {
      throw const BackupException(
        'weak_iterations',
        'This file was not produced by MyMovo.',
      );
    }
    final List<int> salt, iv, sealed;
    try {
      salt = base64Decode(json['salt'] as String);
      iv = base64Decode(json['iv'] as String);
      sealed = base64Decode(json['ciphertext'] as String);
    } on Object {
      throw const BackupException('invalid_file', 'Corrupt backup file.');
    }
    if (sealed.length < _tagBytes) {
      throw const BackupException(
        'decrypt_failed',
        'Wrong password or damaged file.',
      );
    }
    final key = await deriveBackupKey(password, salt, iterations);
    try {
      final clear = await AesGcm.with256bits().decrypt(
        SecretBox(
          sealed.sublist(0, sealed.length - _tagBytes),
          nonce: iv,
          mac: Mac(sealed.sublist(sealed.length - _tagBytes)),
        ),
        secretKey: key,
      );
      return jsonDecode(utf8.decode(clear)) as Map<String, dynamic>;
    } on SecretBoxAuthenticationError {
      throw const BackupException(
        'decrypt_failed',
        'Wrong password or damaged file.',
      );
    } on FormatException {
      throw const BackupException(
        'decrypt_failed',
        'Wrong password or damaged file.',
      );
    }
  }
}

/// PBKDF2-HMAC-SHA256 → 256-bit key. Native on Android and iOS once
/// `FlutterCryptography.enable()` has run; pure Dart elsewhere.
Future<SecretKey> deriveBackupKey(
  String password,
  List<int> salt,
  int iterations,
) => Pbkdf2(
  macAlgorithm: Hmac.sha256(),
  iterations: iterations,
  bits: _keyBits,
).deriveKey(secretKey: SecretKey(utf8.encode(password)), nonce: salt);
