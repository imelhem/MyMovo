import 'dart:io';

import '../shared/widgets/launch_intro.dart';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/settings/currency_catalog.dart';
import '../data/db/legacy_boot.dart';
import '../data/db/database.dart' hide AppSettings;
import '../data/db/open_database.dart';
import '../data/legacy/legacy_kv_store.dart';
import '../data/settings/app_settings.dart';
import '../data/vehicles/vehicles.dart';
import 'language.dart';
import 'onboarding.dart';
import 'providers.dart';
import 'session.dart';

/// Preference keys. The legacy AsyncStorage names are kept so the importer
/// is a plain copy and the code reads like the legacy source.
abstract final class PrefKeys {
  static const language = LegacyKv.languageKey;
  static const onboardingCompleted = LegacyKv.onboardingKey;
  static const legacyKvImported = 'migration.legacy_kv_imported';
}

class Bootstrapped {
  const Bootstrapped({
    required this.db,
    required this.prefs,
    required this.settings,
    required this.language,
    this.session = SessionState.closed,
    this.vehicleCount = 0,
  });
  final AppDatabase db;
  final SharedPreferences prefs;
  final AppSettings settings;
  final String language;
  final SessionState session;

  /// Vehicles at startup, for the onboarding gate.
  final int vehicleCount;

  List<Override> get overrides => [
    databaseProvider.overrideWithValue(db),
    preferencesProvider.overrideWithValue(prefs),
    initialSettingsProvider.overrideWithValue(settings),
    startupLanguageProvider.overrideWithValue(language),
    initialSessionProvider.overrideWithValue(session),
    initialVehicleCountProvider.overrideWithValue(vehicleCount),
    launchIntroProvider.overrideWithValue(true),
  ];
}

/// Everything the first frame needs: the database (opened in place at the
/// legacy location), preferences (with legacy values imported once), the
/// settings and the language.
Future<Bootstrapped> bootstrap() async {
  final db = await openAppDatabaseGuarded();
  final prefs = await SharedPreferences.getInstance();
  await importLegacyPreferences(prefs);
  // Without the catalog the legacy eight currencies still work.
  try {
    await CurrencyCatalog.load();
  } on Object catch (_) {}
  return prepareSession(
    db,
    prefs,
    deviceLocales: WidgetsBinding.instance.platformDispatcher.locales,
  );
}

/// Loads settings and resolves the language (legacy SettingsProvider boot):
/// a language adopted from SQLite becomes the saved choice, and the SQLite
/// row is kept as a mirror of the effective language.
Future<Bootstrapped> prepareSession(
  AppDatabase db,
  SharedPreferences prefs, {
  required List<Locale> deviceLocales,
}) async {
  final repo = SettingsRepository(db);
  var settings = await repo.load();
  final (:code, :adoptedFromDb) = resolveStartupLanguage(
    saved: prefs.getString(PrefKeys.language),
    dbLanguage: settings.isStored(SettingKey.language)
        ? settings.language
        : null,
    deviceLocales: deviceLocales,
  );
  if (adoptedFromDb) {
    await prefs.setString(PrefKeys.language, code);
  } else if (settings.language != code ||
      !settings.isStored(SettingKey.language)) {
    await repo.save({SettingKey.language: code});
    settings = settings.withPatch({SettingKey.language: code});
  }
  // Legacy initializeDatabase's data steps (backfills, seeds, the default
  // owner), on every launch.
  await runLegacyBootStepsForStartup(db);
  return Bootstrapped(
    db: db,
    prefs: prefs,
    settings: settings,
    language: code,
    session: await loadSession(db),
    vehicleCount: await _vehicleCount(db),
  );
}

/// Legacy AppGate's `getVehicles(db).length`; a failed read counts as none.
Future<int> _vehicleCount(AppDatabase db) async {
  try {
    return (await VehicleRepository(db).all()).length;
  } catch (_) {
    return 0;
  }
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
