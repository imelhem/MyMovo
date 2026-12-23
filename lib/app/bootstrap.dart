import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/db/database.dart';
import '../data/db/open_database.dart';
import '../data/legacy/legacy_kv_store.dart';

/// Preference keys. The legacy AsyncStorage names are kept so the importer
/// is a plain copy and the code reads like the legacy source.
abstract final class PrefKeys {
  static const language = LegacyKv.languageKey;
  static const onboardingCompleted = LegacyKv.onboardingKey;
  static const legacyKvImported = 'migration.legacy_kv_imported';
}

class Bootstrapped {
  const Bootstrapped(this.db, this.prefs);
  final AppDatabase db;
  final SharedPreferences prefs;
}

/// Everything the first frame needs: the database (opened in place at the
/// legacy location) and preferences (with legacy values imported once).
Future<Bootstrapped> bootstrap() async {
  final db = await openAppDatabaseGuarded();
  final prefs = await SharedPreferences.getInstance();
  await importLegacyPreferences(prefs);
  return Bootstrapped(db, prefs);
}

/// One-time copy of the legacy AsyncStorage values (plan §4.3). Values the
/// Flutter app already has win; the legacy files are left untouched.
Future<void> importLegacyPreferences(
  SharedPreferences prefs, {
  Map<String, String>? legacyValues,
}) async {
  if (prefs.getBool(PrefKeys.legacyKvImported) ?? false) return;
  final values = legacyValues ?? await _readLegacyKv();
  for (final entry in values.entries) {
    if (!prefs.containsKey(entry.key)) {
      await prefs.setString(entry.key, entry.value);
    }
  }
  await prefs.setBool(PrefKeys.legacyKvImported, true);
}

Future<Map<String, String>> _readLegacyKv() async {
  final support = await getApplicationSupportDirectory();
  if (Platform.isAndroid) {
    return LegacyKv.readAndroid(LegacyKv.androidStore(support));
  }
  if (Platform.isIOS) return LegacyKv.readIos(LegacyKv.iosManifest(support));
  return const {};
}
