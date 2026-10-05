import '../global.css';

import {
  IBMPlexSansArabic_400Regular,
  IBMPlexSansArabic_500Medium,
  IBMPlexSansArabic_600SemiBold,
  IBMPlexSansArabic_700Bold,
} from '@expo-google-fonts/ibm-plex-sans-arabic';
import {
  IBMPlexMono_400Regular,
  IBMPlexMono_500Medium,
  IBMPlexMono_600SemiBold,
  IBMPlexMono_700Bold,
} from '@expo-google-fonts/ibm-plex-mono';
import { Stack, useRouter, useSegments } from 'expo-router';
import { SQLiteProvider } from 'expo-sqlite';
import { useFonts } from 'expo-font';
import { GestureHandlerRootView } from 'react-native-gesture-handler';
import { Platform, Pressable, Text, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';

import { SettingsProvider } from '@/context/settings';
import { SessionProvider, useSession } from '@/context/session';
import { DATABASE_NAME, initializeDatabase } from '@/db/database';
import { initI18n } from '@/i18n';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import { useCallback, useEffect, useState } from 'react';

/** True when the web database could not get its file handle. */
function isAccessHandleError(error: unknown): boolean {
  const message =
    error instanceof Error
      ? error.message
      : typeof error === 'object' && error != null
        ? String((error as { message?: unknown }).message ?? '')
        : String(error);
  return /createSyncAccessHandle|Access Handle/i.test(message);
}

function DatabaseErrorScreen({
  busy,
  onRetry,
}: {
  busy: boolean;
  onRetry: () => void;
}) {
  const { t } = useAppTranslation();
  return (
    <SafeAreaView edges={['top', 'bottom']} className="flex-1 bg-background">
      <View className="flex-1 items-center justify-center gap-3 px-8">
        <Text className="text-center font-sans-bold text-xl text-foreground">
          {t('database.title')}
        </Text>
        <Text className="text-center font-sans text-sm text-foreground-muted">
          {busy ? t('database.busy') : t('database.error')}
        </Text>
        <Pressable
          accessibilityRole="button"
          onPress={onRetry}
          className="mt-2 items-center rounded-2xl bg-brand px-6 py-3 active:opacity-90"
        >
          <Text className="font-sans-semibold text-base text-on-brand">
            {t('common.reload')}
          </Text>
        </Pressable>
      </View>
    </SafeAreaView>
  );
}

export default function RootLayout() {
  const [fontsLoaded] = useFonts({
    // Dual-script family (Latin + Arabic) so RTL gets real 500/600/700
    // weights instead of the OS fallback font.
    IBMPlexSansArabic_400Regular,
    IBMPlexSansArabic_500Medium,
    IBMPlexSansArabic_600SemiBold,
    IBMPlexSansArabic_700Bold,
    IBMPlexMono_400Regular,
    IBMPlexMono_500Medium,
    IBMPlexMono_600SemiBold,
    IBMPlexMono_700Bold,
  });

  const [i18nReady, setI18nReady] = useState(false);
  const [dbError, setDbError] = useState<{ busy: boolean } | null>(null);

  const handleDbError = useCallback((error: unknown) => {
    // `SQLiteProvider` invokes `onError` during its own render pass. Calling
    // setState here would update RootLayout while a different component is
    // rendering, which React rejects. Defer to a microtask so the state update
    // runs after the current render commits.
    const payload = { busy: isAccessHandleError(error) };
    queueMicrotask(() => setDbError(payload));
  }, []);

  useEffect(() => {
    let active = true;
    initI18n()
      .catch(() => {})
      .finally(() => {
        if (active) {
          setI18nReady(true);
        }
      });
    return () => {
      active = false;
    };
  }, []);
  useEffect(() => {
    if (Platform.OS === 'web') {
      return;
    }
    import('@/services/notifications').then(({ configureNotifications }) => {
      configureNotifications().catch(() => {});
    });
  }, []);

  if (!fontsLoaded || !i18nReady) {
    return null;
  }

  if (dbError) {
    return (
      <DatabaseErrorScreen
        busy={dbError.busy}
        onRetry={() => setDbError(null)}
      />
    );
  }

  return (
    <GestureHandlerRootView style={{ flex: 1 }}>
      <SQLiteProvider
        databaseName={DATABASE_NAME}
        onInit={initializeDatabase}
        onError={handleDbError}
      >
        <SettingsProvider>
          <SessionProvider>
            <AppGate />
          </SessionProvider>
        </SettingsProvider>
      </SQLiteProvider>
    </GestureHandlerRootView>
  );
}

function AppGate() {
  const { locked, ready } = useSession();
  const segments = useSegments();
  const router = useRouter();

  useEffect(() => {
    if (!ready) {
      return;
    }
    if (locked && segments[0] !== 'lock') {
      router.replace('/lock');
    }
  }, [locked, ready, segments, router]);

  if (!ready) {
    return null;
  }
  // Render-time guard, not a navigation side effect. Routing to /lock in an
  // effect left every screen registered and mounted for one frame, so a locked
  // screen could still mount and run its data-loading effect before the redirect
  // landed. Returning null here means a locked child never mounts at all.
  if (locked && segments[0] !== 'lock') {
    return null;
  }
  return (
    <Stack screenOptions={{ headerShown: false }}>
      <Stack.Screen name="(tabs)" />
      <Stack.Screen
        name="vehicle-form"
        options={{ presentation: 'modal', animation: 'slide_from_bottom' }}
      />
      <Stack.Screen name="vehicle/[id]" />
      <Stack.Screen name="history" />
      <Stack.Screen name="cars" />
      <Stack.Screen name="app-settings" />
      <Stack.Screen name="manage-data" />
      <Stack.Screen name="fleet-analytics" />
      <Stack.Screen name="backup" />
      <Stack.Screen name="list-editor" />
      <Stack.Screen name="users" />
      <Stack.Screen name="fleet" />
      <Stack.Screen name="fleet-report" />
      <Stack.Screen name="incomes" />
      <Stack.Screen name="lock" />
      <Stack.Screen name="expense-report" />
      <Stack.Screen name="log" />
      <Stack.Screen
        name="fuel-log-form"
        options={{ presentation: 'modal', animation: 'slide_from_bottom' }}
      />
      <Stack.Screen
        name="expense-form"
        options={{ presentation: 'modal', animation: 'slide_from_bottom' }}
      />
      <Stack.Screen
        name="maintenance-form"
        options={{ presentation: 'modal', animation: 'slide_from_bottom' }}
      />
      <Stack.Screen
        name="reminder-form"
        options={{ presentation: 'modal', animation: 'slide_from_bottom' }}
      />
      <Stack.Screen
        name="route-form"
        options={{ presentation: 'modal', animation: 'slide_from_bottom' }}
      />
      <Stack.Screen
        name="reading-form"
        options={{ presentation: 'modal', animation: 'slide_from_bottom' }}
      />
      <Stack.Screen
        name="income-form"
        options={{ presentation: 'modal', animation: 'slide_from_bottom' }}
      />
      <Stack.Screen
        name="checklist-form"
        options={{ presentation: 'modal', animation: 'slide_from_bottom' }}
      />
      <Stack.Screen name="checklists" />
      <Stack.Screen name="checklist-run" />
      <Stack.Screen name="log-view" />
    </Stack>
  );
}
