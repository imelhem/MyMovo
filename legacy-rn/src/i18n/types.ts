/**
 * Shared i18n types. Single source of truth for supported languages.
 *
 * To add a future language:
 * 1. Add its code to `SUPPORTED_LANGUAGES`.
 * 2. Add `isRTL` entry in `RTL_LANGUAGES` if it is right-to-left.
 * 3. Add a `LOCALE_TAGS` entry for Intl formatting.
 * 4. Drop a new folder under `src/locales/<code>/` with the same
 *    namespace files. No application logic changes are required.
 */

export const SUPPORTED_LANGUAGES = ['en', 'es', 'ar', 'ru'] as const;

export type SupportedLanguage = (typeof SUPPORTED_LANGUAGES)[number];

export const FALLBACK_LANGUAGE: SupportedLanguage = 'en';

export const RTL_LANGUAGES: Record<SupportedLanguage, boolean> = {
  en: false,
  es: false,
  ar: true,
  ru: false,
};

/**
 * BCP 47 tags used for `Intl` number/date formatting.
 * Arabic keeps its language rules (month names, day order) but the
 * `-u-nu-latn` extension forces Latin digits, which is what the app shows
 * in every language.
 */
export const LOCALE_TAGS: Record<SupportedLanguage, string> = {
  en: 'en-US',
  es: 'es-ES',
  ar: 'ar-EG-u-nu-latn',
  ru: 'ru-RU',
};

export const LANGUAGE_NAMES: Record<SupportedLanguage, string> = {
  en: 'English',
  es: 'Español',
  ar: 'العربية',
  ru: 'Русский',
};

export const NAMESPACES = [
  'common',
  'auth',
  'settings',
  'vehicles',
  'maintenance',
  'backup',
  'reports',
  'insurance',
  'schedules',
  'about',
] as const;

export type Namespace = (typeof NAMESPACES)[number];

export function isSupportedLanguage(
  value: unknown,
): value is SupportedLanguage {
  return (
    typeof value === 'string' &&
    (SUPPORTED_LANGUAGES as readonly string[]).includes(value)
  );
}

export function isRtlLanguage(language: string): boolean {
  return (RTL_LANGUAGES as Record<string, boolean>)[language] === true;
}

export function localeTagFor(language: string): string {
  const tag = (LOCALE_TAGS as Record<string, string>)[language];
  return tag ?? LOCALE_TAGS[FALLBACK_LANGUAGE];
}
