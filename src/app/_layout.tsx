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
import { Platform } from 'react-native';

import { SettingsProvider } from '@/context/settings';
import { SessionProvider, useSession } from '@/context/session';
import { DATABASE_NAME, initializeDatabase } from '@/db/database';
import { initI18n } from '@/i18n';
import { useEffect, useState } from 'react';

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

  return (
    <GestureHandlerRootView style={{ flex: 1 }}>
      <SQLiteProvider databaseName={DATABASE_NAME} onInit={initializeDatabase}>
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
      <Stack.Screen name="log-view" />
    </Stack>
  );
}