/**
 * Centralized translation hook — the single source of truth for
 * `currentLanguage` and `isRTL`. Do not duplicate language state in
 * components; always consume this hook.
 *
 * Accepts both `t('common:save')` and the spec style
 * `t('common.save')` (a leading `<namespace>.` prefix is rewritten).
 */
import { useCallback, useEffect, useMemo, useState } from 'react';
import { useTranslation } from 'react-i18next';
import type { TFunction, TOptions } from 'i18next';

import i18n, { getAppLanguage } from './index';
import { setAppLanguage } from './languageService';
import {
  FALLBACK_LANGUAGE,
  NAMESPACES,
  isRtlLanguage,
  isSupportedLanguage,
  type SupportedLanguage,
} from './types';

const NS_PREFIXES = [...NAMESPACES].map((ns) => `${ns}.`);

function resolveKey(key: string): string {
  for (const prefix of NS_PREFIXES) {
    if (key.startsWith(prefix)) {
      return `${prefix.slice(0, -1)}:${key.slice(prefix.length)}`;
    }
  }
  return key;
}

export type ChangeLanguage = (language: SupportedLanguage) => Promise<void>;

export function useAppTranslation() {
  const { t: baseT, i18n: instance } = useTranslation();
  const [currentLanguage, setCurrentLanguage] = useState<string>(() =>
    getAppLanguage(),
  );

  useEffect(() => {
    const onChange = (lng: string) => {
      const base = lng.split(/[-_]/)[0]?.toLowerCase() ?? FALLBACK_LANGUAGE;
      setCurrentLanguage(base);
    };
    instance.on('languageChanged', onChange);
    return () => {
      instance.off('languageChanged', onChange);
    };
  }, [instance]);

  const t = useCallback(
    (key: string, options?: TOptions) => {
      if (typeof key !== 'string') {
        return key;
      }
      return (baseT as TFunction)(resolveKey(key), options);
    },
    [baseT],
  ) as TFunction;

  const changeLanguage = useCallback<ChangeLanguage>(async (language) => {
    if (!isSupportedLanguage(language)) {
      return;
    }
    await setAppLanguage(language);
    if (i18n.language !== language) {
      await i18n.changeLanguage(language);
    }
  }, []);

  const value = useMemo(
    () => ({
      t,
      currentLanguage,
      isRTL: isRtlLanguage(currentLanguage),
      changeLanguage,
      language: currentLanguage as SupportedLanguage,
    }),
    [t, currentLanguage, changeLanguage],
  );

  return value;
}

export type AppTranslation = ReturnType<typeof useAppTranslation>;
