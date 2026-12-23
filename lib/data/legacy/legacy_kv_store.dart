import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

/// Reads the legacy app's AsyncStorage values (plan §4.3). Read-only: the
/// legacy files are left in place so a rollback build still finds them.
///
/// - Android: AsyncStorage v2 keeps a SQLite DB `dataDir/databases/RKStorage`
///   with table `catalystLocalStorage(key, value)`.
/// - iOS: `Application Support/{bundle id}/RCTAsyncLocalStorage_V1/manifest.json`,
///   a JSON object of key → value. Values over 1024 chars
///   are stored in side files instead; the keys we import are all short.
abstract final class LegacyKv {
  static const languageKey = 'app_language';
  static const onboardingKey = 'vehico_onboarding_completed';
  static const keys = [languageKey, onboardingKey];

  /// Frozen legacy bundle id (iOS storage folder).
  static const iosBundleId = 'mymovo.mypp';

  /// [filesDir] is Android `filesDir` (path_provider
  /// `getApplicationSupportDirectory()`), whose parent is the app data dir.
  static File androidStore(Directory filesDir) =>
      File(p.join(filesDir.parent.path, 'databases', 'RKStorage'));

  /// [applicationSupport] is iOS `Library/Application Support`
  /// (path_provider `getApplicationSupportDirectory()`).
  static File iosManifest(Directory applicationSupport) => File(
    p.join(
      applicationSupport.path,
      iosBundleId,
      'RCTAsyncLocalStorage_V1',
      'manifest.json',
    ),
  );

  /// Values for [keys] found in the Android store, or an empty map.
  static Map<String, String> readAndroid(File store) {
    if (!store.existsSync()) return const {};
    final db = sqlite3.open(store.path, mode: OpenMode.readOnly);
    try {
      final rows = db.select(
        'SELECT key, value FROM catalystLocalStorage WHERE key IN (${List.filled(keys.length, '?').join(', ')})',
        keys,
      );
      return {for (final r in rows) r['key'] as String: r['value'] as String};
    } on SqliteException {
      return const {};
    } finally {
      db.close();
    }
  }

  /// Values for [keys] found in the iOS manifest, or an empty map.
  static Map<String, String> readIos(File manifest) {
    if (!manifest.existsSync()) return const {};
    try {
      final json = jsonDecode(manifest.readAsStringSync());
      if (json is! Map) return const {};
      return {
        for (final k in keys)
          if (json[k] is String) k: json[k] as String,
      };
    } on FormatException {
      return const {};
    }
  }
}
