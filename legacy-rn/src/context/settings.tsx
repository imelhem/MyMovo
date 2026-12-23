import { useSQLiteContext } from 'expo-sqlite';
import { StatusBar } from 'expo-status-bar';
import {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useMemo,
  useState,
  useSyncExternalStore,
  type ReactNode,
} from 'react';
import { useColorScheme, View } from 'react-native';
import { vars } from 'nativewind';

import {
  DEFAULT_SETTINGS,
  getSettingsSnapshot,
  loadSettings,
  saveSettings,
  subscribeSettings,
  type AppSettings,
} from '@/db/settings';
import i18n from '@/i18n';
import {
  getCurrentLanguage,
  hadPersistedLanguageChoice,
  setAppLanguage,
} from '@/i18n/languageService';
import { isSupportedLanguage } from '@/i18n/types';
import {
  paletteFor,
  publishDocumentThemeVars,
  resolveScheme,
  themeVars,
  type ColorScheme,
  type Palette,
} from '@/lib/theme';

type SettingsContextValue = {
  settings: AppSettings;
  scheme: ColorScheme;
  palette: Palette;
  isDark: boolean;
  update: (patch: Partial<AppSettings>) => Promise<void>;
  reload: () => Promise<void>;
};

const SettingsContext = createContext<SettingsContextValue | null>(null);

export function SettingsProvider({ children }: { children: ReactNode }) {
  const db = useSQLiteContext();
  const systemScheme: ColorScheme =
    useColorScheme() === 'dark' ? 'dark' : 'light';
  const [settings, setSettings] = useState<AppSettings>(DEFAULT_SETTINGS);
  const [loaded, setLoaded] = useState(false);

  useEffect(() => {
    let active = true;
    loadSettings(db).then((value) => {
      if (!active) {
        return;
      }
      // Language lives in i18n/AsyncStorage now. On first run after this
      // feature ships, adopt a legacy SQLite `language` value when the
      // user never made an explicit choice; afterwards the DB row is
      // only a mirror of the i18n source of truth.
      const bootLanguage = getCurrentLanguage();
      if (
        !hadPersistedLanguageChoice() &&
        isSupportedLanguage(value.language) &&
        value.language !== bootLanguage
      ) {
        setAppLanguage(value.language)
          .catch(() => {})
          .finally(() => {
            i18n.changeLanguage(value.language).catch(() => {});
          });
      } else if (value.language !== bootLanguage) {
        saveSettings(db, { language: bootLanguage }).catch(() => {});
        value = { ...value, language: bootLanguage };
      }
      setSettings(value);
      setLoaded(true);
    });
    return () => {
      active = false;
    };
  }, [db]);

  const update = useCallback(
    async (patch: Partial<AppSettings>) => {
      const next = await saveSettings(db, patch);
      setSettings(next);
    },
    [db],
  );

  const reload = useCallback(async () => {
    const restored = await loadSettings(db);
    const language = isSupportedLanguage(restored.language)
      ? restored.language
      : getCurrentLanguage();
    await setAppLanguage(language);
    await i18n.changeLanguage(language);
    setSettings({ ...restored, language });
  }, [db]);

  const scheme = resolveScheme(settings.theme, systemScheme);
  const palette = useMemo(() => paletteFor(scheme), [scheme]);
  const isDark = scheme === 'dark';

  // Modals render in a portal, outside the themed view below, so the palette
  // also goes to the document root on web.
  useEffect(() => {
    publishDocumentThemeVars(scheme);
  }, [scheme]);

  const value = useMemo(
    () => ({ settings, scheme, palette, isDark, update, reload }),
    [settings, scheme, palette, isDark, update, reload],
  );

  return (
    <SettingsContext.Provider value={value}>
      <StatusBar style={isDark ? 'light' : 'dark'} />
      <View style={[{ flex: 1 }, vars(themeVars(scheme))]}>
        {/* Nothing renders before the persisted settings load, so no screen can
            format money, units or dates against the default snapshot. */}
        {loaded ? children : null}
      </View>
    </SettingsContext.Provider>
  );
}

export function useAppSettings(): SettingsContextValue {
  const ctx = useContext(SettingsContext);
  if (!ctx) {
    throw new Error('useAppSettings must be used inside SettingsProvider');
  }
  return ctx;
}

export function useAppTheme(): {
  scheme: ColorScheme;
  palette: Palette;
  isDark: boolean;
} {
  const { scheme, palette, isDark } = useAppSettings();
  return { scheme, palette, isDark };
}

export function useSettingsSnapshot(): AppSettings {
  return useSyncExternalStore(subscribeSettings, getSettingsSnapshot);
}
