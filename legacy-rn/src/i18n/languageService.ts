/**
 * Language detection, persistence and native RTL handling.
 *
 * Precedence:
 * 1. Manually selected language in AsyncStorage (`app_language`).
 * 2. Legacy `language` value stored in the SQLite settings table
 *    (adopted on first run after this feature ships, then mirrored).
 * 3. Device locale from `expo-localization` (prefix-matched).
 * 4. English fallback.
 *
 * Native defaults are persisted through I18nManager. Runtime content uses
 * an explicit direction scope, with Expo Router LocaleProvider controlling
 * navigation. Rows stay in source order and inherit direction exactly once.
 * Components that render *directional icons* (chevrons, arrows) should
 * read `isRTL` from `useAppTranslation()` and flip just the icon.
 */
import AsyncStorage from '@react-native-async-storage/async-storage';
import { getLocales } from 'expo-localization';
import { I18nManager } from 'react-native';

import {
  FALLBACK_LANGUAGE,
  SUPPORTED_LANGUAGES,
  isRtlLanguage,
  isSupportedLanguage,
  type SupportedLanguage,
} from './types';

export const LANGUAGE_STORAGE_KEY = 'app_language';

let memoryLanguage: SupportedLanguage | null = null;
/** True when the user has ever persisted an explicit choice. */
let hasPersistedChoice = false;

export function getCurrentLanguage(): SupportedLanguage {
  return memoryLanguage ?? FALLBACK_LANGUAGE;
}

export function hadPersistedLanguageChoice(): boolean {
  return hasPersistedChoice;
}

/** `ar-SA` / `ar_AE` / `AR` → `ar`. Anything unknown → `null`. */
export function normalizeToSupportedLanguage(
  tag: string | null | undefined,
): SupportedLanguage | null {
  if (!tag) {
    return null;
  }
  const base = tag.split(/[-_]/)[0]?.trim().toLowerCase();
  if (isSupportedLanguage(base)) {
    return base;
  }
  return null;
}

/** Device locale via expo-localization (SDK 57: `getLocales()`). */
export function detectDeviceLanguage(): SupportedLanguage {
  try {
    const locales = getLocales();
    for (const locale of locales) {
      const match =
        normalizeToSupportedLanguage(locale.languageTag) ??
        normalizeToSupportedLanguage(locale.languageCode);
      if (match) {
        return match;
      }
    }
  } catch {
    // Device locale unavailable (e.g. some web contexts) — fall through.
  }
  return FALLBACK_LANGUAGE;
}

export async function loadSavedLanguage(): Promise<SupportedLanguage | null> {
  try {
    const raw = await AsyncStorage.getItem(LANGUAGE_STORAGE_KEY);
    if (isSupportedLanguage(raw)) {
      hasPersistedChoice = true;
      return raw;
    }
  } catch {
    // Storage unreadable — treat as first launch.
  }
  return null;
}

export async function persistLanguage(
  language: SupportedLanguage,
): Promise<void> {
  memoryLanguage = language;
  hasPersistedChoice = true;
  try {
    await AsyncStorage.setItem(LANGUAGE_STORAGE_KEY, language);
  } catch {
    // Persist failure must not break language switching; the in-memory
    // value still applies for this session.
  }
}

/**
 * Applies the layout direction for a language. Must run before first render
 * (boot) and on every language change.
 *
 * Native: persist BOTH preferences on every change. `isRTL` is a startup
 * constant, so comparing against it can leave the previous forced preference
 * behind after switching back. Runtime content and navigation
 * use the controlled app scope and Expo Router LocaleProvider instead.
 * Web: `I18nManager` does nothing, so the document `dir`/`lang` attributes are
 * set instead; the browser mirrors rows and text alignment immediately.
 */
export function applyRtl(language: SupportedLanguage): void {
  const rtl = isRtlLanguage(language);
  if (typeof document !== 'undefined' && document.documentElement) {
    // Keep browser metadata aligned with the selected language. AppDirection
    // also supplies dir/lang to RN Web so its locale context updates.
    document.documentElement.dir = rtl ? 'rtl' : 'ltr';
    document.documentElement.lang = language;
  }
  try {
    if (typeof I18nManager.allowRTL === 'function') {
      I18nManager.allowRTL(rtl);
    }
    if (typeof I18nManager.forceRTL === 'function') {
      I18nManager.forceRTL(rtl);
    }
  } catch {
    // I18nManager unavailable — the document direction and the `isRTL` flag
    // still keep the UI correct.
  }
}

/**
 * Resolves the startup language. Call once, before `i18n.init()`.
 * `legacyDbLanguage` is the pre-existing SQLite `settings.language`
 * value, adopted only when no AsyncStorage choice exists yet.
 */
export async function resolveInitialLanguage(
  legacyDbLanguage?: string | null,
): Promise<SupportedLanguage> {
  const saved = await loadSavedLanguage();
  if (saved) {
    memoryLanguage = saved;
    applyRtl(saved);
    return saved;
  }
  const legacy = normalizeToSupportedLanguage(legacyDbLanguage);
  if (legacy) {
    memoryLanguage = legacy;
    hasPersistedChoice = false;
    applyRtl(legacy);
    return legacy;
  }
  const detected = detectDeviceLanguage();
  const supported = SUPPORTED_LANGUAGES.includes(detected)
    ? detected
    : FALLBACK_LANGUAGE;
  memoryLanguage = supported;
  applyRtl(supported);
  return supported;
}

/** Serialize persistence so rapid direction changes cannot finish out of order. */
let languageChanges: Promise<void> = Promise.resolve();
export function setAppLanguage(language: SupportedLanguage): Promise<void> {
  const change = languageChanges.then(async () => {
    await persistLanguage(language);
    applyRtl(language);
  });
  languageChanges = change.catch(() => {});
  return change;
}

export function getIsRtl(language: string): boolean {
  return isRtlLanguage(language);
}
