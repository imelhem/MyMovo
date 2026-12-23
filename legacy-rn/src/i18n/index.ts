/**
 * i18next configuration.
 *
 * - `fallbackLng: 'en'` — English backs every missing ar/es/ru string, so
 *   users never see raw keys like `vehicle.nextService` in production.
 * - `parseMissingKeyHandler` humanizes the last key segment as a final
 *   safety net (e.g. `nextService` → `Next service`) when even English
 *   is missing the key.
 * - Pluralization uses i18next's built-in CLDR rules, which cover
 *   Arabic (zero/one/two/few/many/other), Russian (one/few/many) and
 *   Spanish (one/other).
 * - `nsSeparator: ':'` is standard; the app hook additionally accepts
 *   the dotted style from the spec (`t('common.save')`) by rewriting
 *   a leading `<namespace>.` prefix to `<namespace>:`.
 */
import i18next from 'i18next';
import { initReactI18next } from 'react-i18next';

import {
  getCurrentLanguage,
  resolveInitialLanguage,
} from './languageService';
import { resources } from './resources';
import {
  FALLBACK_LANGUAGE,
  NAMESPACES,
  SUPPORTED_LANGUAGES,
} from './types';

function humanizeKey(key: string): string {
  const last = key.split(/[:.]/).pop() ?? key;
  const words = last
    .replace(/([a-z0-9])([A-Z])/g, '$1 $2')
    .replace(/[_-]+/g, ' ')
    .trim();
  if (!words) {
    return key;
  }
  return words.charAt(0).toUpperCase() + words.slice(1);
}

let configured = false;
let initPromise: Promise<typeof i18next> | null = null;

export function isI18nReady(): boolean {
  return configured;
}

/**
 * Boots i18next exactly once. Resolves the startup language
 * (saved → legacy DB → device → English) before init so the first
 * paint is already localized. Safe to call multiple times.
 */
export function initI18n(legacyDbLanguage?: string | null): Promise<typeof i18next> {
  if (initPromise) {
    return initPromise;
  }
  initPromise = (async () => {
    const lng = await resolveInitialLanguage(legacyDbLanguage);
    if (!configured) {
      await i18next.use(initReactI18next).init({
        resources,
        lng,
        fallbackLng: FALLBACK_LANGUAGE,
        supportedLngs: [...SUPPORTED_LANGUAGES],
        ns: [...NAMESPACES],
        defaultNS: 'common',
        fallbackNS: 'common',
        interpolation: {
          escapeValue: false,
        },
        pluralSeparator: '_',
        contextSeparator: '_',
        // JSON v4 plural/nesting format.
        compatibilityJSON: 'v4',
        // Never persist missing keys anywhere in production.
        saveMissing: false,
        saveMissingPlurals: false,
        missingKeyNoValueFallbackToKey: true,
        parseMissingKeyHandler: (key: string) => {
          if (__DEV__) {
            console.warn(`[i18n] missing key: ${key}`);
          }
          return humanizeKey(key);
        },
        react: {
          useSuspense: false,
        },
        returnNull: false,
        returnEmptyString: false,
      });
      configured = true;
    } else if (i18next.language !== lng) {
      await i18next.changeLanguage(lng);
    }
    return i18next;
  })();
  return initPromise;
}

/** Current UI language (normalized, e.g. `ar`). */
export function getAppLanguage(): string {
  const tag = i18next.language ?? getCurrentLanguage();
  return tag.split(/[-_]/)[0]?.toLowerCase() ?? FALLBACK_LANGUAGE;
}

export default i18next;
