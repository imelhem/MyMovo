// Port of legacy-rn/src/i18n/languageService.ts (startup resolution) and the
// language half of legacy-rn/src/context/settings.tsx.
import 'dart:ui' show Locale;

/// Languages bundled offline (legacy src/i18n/types.ts SUPPORTED_LANGUAGES).
const supportedLanguages = ['en', 'ar', 'es', 'ru'];
const fallbackLanguage = 'en';

/// Legacy `normalizeToSupportedLanguage`: `ar-SA` / `ar_AE` / `AR` → `ar`.
String? normalizeLanguage(String? tag) {
  if (tag == null) return null;
  final base = tag.split(RegExp('[-_]')).first.trim().toLowerCase();
  return supportedLanguages.contains(base) ? base : null;
}

/// Startup language. Precedence (legacy languageService.ts header):
/// 1. the saved choice (`app_language`);
/// 2. the SQLite `language` setting, when no choice was saved;
/// 3. the device locales, in order;
/// 4. English.
///
/// Deliberate change: legacy settings.tsx read a *missing* SQLite row as its
/// default 'en' and adopted it, overriding the device locale on a fresh
/// install. Here only a stored row counts (tracker §2 notes).
({String code, bool adoptedFromDb}) resolveStartupLanguage({
  required String? saved,
  required String? dbLanguage,
  required List<Locale> deviceLocales,
}) {
  if (normalizeLanguage(saved) case final s? when s == saved) {
    return (code: s, adoptedFromDb: false);
  }
  if (normalizeLanguage(dbLanguage) case final d?) {
    return (code: d, adoptedFromDb: true);
  }
  for (final locale in deviceLocales) {
    if (normalizeLanguage(locale.toLanguageTag()) case final d?) {
      return (code: d, adoptedFromDb: false);
    }
  }
  return (code: fallbackLanguage, adoptedFromDb: false);
}
