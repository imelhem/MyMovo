import 'format.dart';

import '../core/platform/purchases/provider.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/db/database.dart' hide AppSettings;
import '../data/settings/app_settings.dart';
import 'bootstrap.dart';
import 'language.dart';
import 'theme.dart';

/// Overridden with [Bootstrapped.overrides] (main() and tests).
final databaseProvider = Provider<AppDatabase>(
  (ref) => throw UnimplementedError('databaseProvider must be overridden'),
);

final preferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('preferencesProvider must be overridden'),
);

/// Settings as loaded before the first frame. Legacy SettingsProvider
/// rendered nothing until they loaded, so no screen formats money, units or
/// dates against the defaults.
final initialSettingsProvider = Provider<AppSettings>(
  (ref) =>
      throw UnimplementedError('initialSettingsProvider must be overridden'),
);

/// The language resolved at startup ([resolveStartupLanguage]).
final startupLanguageProvider = Provider<String>(
  (ref) =>
      throw UnimplementedError('startupLanguageProvider must be overridden'),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepository(ref.watch(databaseProvider)),
);

/// Legacy `useAppSettings()`: `state` is `settings`; [update] and [reload]
/// as legacy.
class SettingsController extends Notifier<AppSettings> {
  @override
  AppSettings build() => ref.watch(initialSettingsProvider);

  Future<void> update(Map<SettingKey, Object> patch) async {
    await ref.read(settingsRepositoryProvider).save(patch);
    state = state.withPatch(patch);
  }

  /// After a backup restore: re-read the table and re-apply its language
  /// (or keep the current one if the restored value isn't supported).
  Future<void> reload() async {
    final restored = await ref.read(settingsRepositoryProvider).load();
    final language = normalizeLanguage(restored.language) == restored.language
        ? restored.language
        : ref.read(languageProvider).languageCode;
    await ref.read(languageProvider.notifier).persist(language);
    state = restored.withPatch({SettingKey.language: language});
  }
}

final settingsProvider = NotifierProvider<SettingsController, AppSettings>(
  SettingsController.new,
);

/// The app language. `app_language` (preferences) is the source of truth;
/// the SQLite `language` row is a mirror for legacy compatibility.
class LanguageController extends Notifier<Locale> {
  @override
  Locale build() => Locale(ref.watch(startupLanguageProvider));

  /// Legacy LanguageSelector.select: persist the choice, then mirror it.
  Future<void> set(String code) async {
    await persist(code);
    try {
      await ref.read(settingsProvider.notifier).update({
        SettingKey.language: code,
      });
    } on Object {
      // Settings DB unavailable: the saved choice still applies.
    }
  }

  /// Saves [code] as the explicit choice without touching the mirror.
  Future<void> persist(String code) async {
    assert(supportedLanguages.contains(code), code);
    await ref.read(preferencesProvider).setString(PrefKeys.language, code);
    state = Locale(code);
  }
}

final languageProvider = NotifierProvider<LanguageController, Locale>(
  LanguageController.new,
);

final themePreferenceProvider = Provider<ThemePreference>(
  (ref) => ThemePreference.parse(ref.watch(settingsProvider).theme),
);

/// The chosen colour theme, as stored. See [effectiveColorThemeProvider].
class ColorThemeController extends Notifier<AppColorTheme> {
  static const key = 'ui.color_theme';

  @override
  AppColorTheme build() =>
      AppColorTheme.parse(ref.watch(preferencesProvider).getString(key));

  Future<void> set(AppColorTheme theme) async {
    await ref.read(preferencesProvider).setString(key, theme.name);
    state = theme;
  }
}

final colorThemeProvider =
    NotifierProvider<ColorThemeController, AppColorTheme>(
      ColorThemeController.new,
    );

/// The colour theme the app paints with. Themes are a Pro feature: without
/// Pro (where purchases are supported) it falls back to classic, and the
/// choice is kept for when Pro comes back.
final effectiveColorThemeProvider = Provider<AppColorTheme>((ref) {
  final purchases = ref.watch(purchasesProvider);
  final unlocked = !purchases.supported || purchases.hasPro;
  return unlocked ? ref.watch(colorThemeProvider) : AppColorTheme.classic;
});

/// Formatting with the current settings and language.
final appFormatProvider = Provider<AppFormat>(
  (ref) => AppFormat(
    ref.watch(settingsProvider),
    ref.watch(languageProvider).languageCode,
  ),
);
