import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/db/database.dart';
import 'bootstrap.dart';
import 'theme.dart';

/// Overridden in main() with the opened database.
final databaseProvider = Provider<AppDatabase>(
  (ref) => throw UnimplementedError('databaseProvider must be overridden'),
);

/// Overridden in main() with the loaded preferences.
final preferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('preferencesProvider must be overridden'),
);

/// Languages bundled offline (legacy src/i18n/types.ts SUPPORTED_LANGUAGES).
const supportedLanguages = ['en', 'ar', 'es', 'ru'];

/// The chosen language, or null to follow the device (legacy precedence:
/// saved choice, then device locale, then English).
/// TODO(migration): also adopt the legacy SQLite `language` setting when no
/// saved choice exists (legacy src/i18n/languageService.ts).
class LanguageController extends Notifier<Locale?> {
  @override
  Locale? build() {
    final code = ref.watch(preferencesProvider).getString(PrefKeys.language);
    return supportedLanguages.contains(code) ? Locale(code!) : null;
  }

  Future<void> set(String code) async {
    await ref.read(preferencesProvider).setString(PrefKeys.language, code);
    state = Locale(code);
  }
}

final languageProvider = NotifierProvider<LanguageController, Locale?>(
  LanguageController.new,
);

/// TODO(migration): read the persisted preference from app settings
/// (legacy src/context/settings.tsx).
final themePreferenceProvider = Provider<ThemePreference>(
  (ref) => ThemePreference.auto,
);
