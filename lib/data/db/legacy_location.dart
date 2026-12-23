import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Where the legacy React Native app kept its files. These are FROZEN: the
/// Flutter app installs over the legacy one and must find the same files.
/// Guarded by test/core/frozen_identifiers_test.dart.
///
/// - SQLite: expo-sqlite's `defaultDatabaseDirectory`, which is
///   `<filesDir>/SQLite` on Android and `<Documents>/SQLite` on iOS.
/// - Photos and attachments: expo-file-system `Paths.document`, which is
///   `filesDir` on Android and `Documents` on iOS. Rows store absolute
///   `file://` URIs into these folders.
///
/// On Android, path_provider's `getApplicationSupportDirectory()` is
/// `filesDir`. `getApplicationDocumentsDirectory()` is `app_flutter`, which
/// is NOT what the legacy app used.
abstract final class LegacyLocation {
  static const databaseName = 'vehico.db';
  static const sqliteFolder = 'SQLite';
  static const photosFolder = 'vehicle-photos';
  static const attachmentsFolder = 'attachments';

  /// Android `filesDir` / iOS `Documents`: the legacy `Paths.document`.
  static Future<Directory> documentRoot() async {
    if (Platform.isAndroid) return getApplicationSupportDirectory();
    return getApplicationDocumentsDirectory();
  }

  static Future<File> databaseFile() async {
    final root = await documentRoot();
    final dir = Directory(p.join(root.path, sqliteFolder));
    await dir.create(recursive: true);
    return File(p.join(dir.path, databaseName));
  }
}
