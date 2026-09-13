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
import {
  paletteFor,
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
      if (active) {
        setSettings(value);
        setLoaded(true);
      }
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

  const scheme = resolveScheme(settings.theme, systemScheme);
  const palette = useMemo(() => paletteFor(scheme), [scheme]);
  const isDark = scheme === 'dark';

  const value = useMemo(
    () => ({ settings, scheme, palette, isDark, update }),
    [settings, scheme, palette, isDark, update],
  );

  return (
    <SettingsContext.Provider value={value}>
      <StatusBar style={isDark ? 'light' : 'dark'} />
      <View style={[{ flex: 1 }, vars(themeVars(scheme))]} className={loaded ? '' : ''}>
        {children}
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