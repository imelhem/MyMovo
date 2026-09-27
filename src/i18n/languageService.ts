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
 * RTL is applied through React Native's `I18nManager` so flex layout,
 * text alignment and the native back-gesture direction mirror
 * automatically. We deliberately do NOT add manual `row-reverse` or
 * global `direction` styles — those would fight the native behavior.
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
 * The direction the layout engine is actually using right now.
 *
 * Native: Yoga reads `I18nManager`, which only picks up `forceRTL` after an
 * app reload. Web: react-native-web's `I18nManager` is a no-op stub, so the
 * only thing that mirrors `flexDirection: 'row'` is the inherited CSS
 * `direction` — i.e. the `dir` attribute on the document.
 */
function layoutDirectionIsRtl(): boolean {
  if (typeof document !== 'undefined' && document.documentElement) {
    return document.documentElement.dir === 'rtl';
  }
  try {
    return I18nManager.isRTL === true;
  } catch {
    return false;
  }
}

/**
 * Applies the layout direction for a language. Must run before first render
 * (boot) and on every language change.
 *
 * Native: `allowRTL(true)` keeps the app mirroring-capable for LTR languages
 * too, and `forceRTL` flips only for RTL languages — that part needs an app
 * reload to take effect, which is what `needsManualRowMirror` compensates for.
 * Web: `I18nManager` does nothing, so the document `dir`/`lang` attributes are
 * set instead; the browser mirrors rows and text alignment immediately.
 */
export function applyRtl(language: SupportedLanguage): void {
  const rtl = isRtlLanguage(language);
  if (typeof document !== 'undefined' && document.documentElement) {
    // React Native Web is direction-agnostic, so the document is the single
    // source of truth there: every `flexDirection: 'row'` and every text node
    // mirrors off it with no reload.
    document.documentElement.dir = rtl ? 'rtl' : 'ltr';
    document.documentElement.lang = language;
  }
  try {
    if (typeof I18nManager.allowRTL === 'function') {
      I18nManager.allowRTL(true);
    }
    if (
      typeof I18nManager.forceRTL === 'function' &&
      I18nManager.isRTL !== rtl
    ) {
      I18nManager.forceRTL(rtl);
    }
  } catch {
    // I18nManager unavailable — the document direction and the `isRTL` flag
    // still keep the UI correct.
  }
}

/**
 * Whether a row has to be flipped by hand because the layout engine has not
 * switched to RTL yet.
 *
 * On native, `I18nManager.forceRTL()` only takes effect after the app reloads,
 * so between switching to Arabic and that reload, `flexDirection: 'row'` still
 * lays out left-to-right even though the `isRTL` flag is already true.
 * Layouts that must react immediately (the tab bar) can flip their own row in
 * the meantime — once the direction is in place this returns false, so the
 * manual flip and the native/CSS direction never double up.
 *
 * It lives here so no component has to import `I18nManager` directly.
 */
export function needsManualRowMirror(isRTL: boolean): boolean {
  if (!isRTL) {
    return false;
  }
  return !layoutDirectionIsRtl();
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

/** Switches language at runtime: persist → native RTL → memory. */
export async function setAppLanguage(
  language: SupportedLanguage,
): Promise<void> {
  await persistLanguage(language);
  applyRtl(language);
}

export function getIsRtl(language: string): boolean {
  return isRtlLanguage(language);
}
