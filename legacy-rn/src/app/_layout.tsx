import { PurchasesProvider } from '@/purchases/provider';
import '../global.css';
import { AdsProvider } from '@/ads/provider';

import {
  FiraSans_400Regular,
  FiraSans_500Medium,
  FiraSans_600SemiBold,
  FiraSans_700Bold,
} from '@expo-google-fonts/fira-sans';
import {
  FiraCode_400Regular,
  FiraCode_500Medium,
  FiraCode_600SemiBold,
  FiraCode_700Bold,
} from '@expo-google-fonts/fira-code';
import {
  Stack,
  useRouter,
  useSegments,
  useGlobalSearchParams,
} from 'expo-router';
import { SQLiteProvider, useSQLiteContext } from 'expo-sqlite';
import { useFonts } from 'expo-font';
import { GestureHandlerRootView } from 'react-native-gesture-handler';
import { Platform, Pressable, Text, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';

import { SettingsProvider } from '@/context/settings';
import { SessionProvider, useSession } from '@/context/session';
import { DATABASE_NAME } from '@/db/database';
import { initializeDatabaseForStartup } from '@/db/startup';
import { initI18n } from '@/i18n';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import { AppDirection } from '@/components/app-direction';
import { useRefuelingNotifications } from '@/hooks/useRefuelingNotifications';
import { useOnboarding } from '@/hooks/useOnboarding';
import { widgetReturnPath } from '@/lib/widget-navigation';
import { getVehicles } from '@/db/vehicles';
import { useCallback, useEffect, useState } from 'react';

/** True when the web database (OPFS) could not get its file handle. */
function isAccessHandleError(error: unknown): boolean {
  if (Platform.OS !== 'web') {
    return false;
  }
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
        <Text
          className="text-center font-sans text-sm leading-6 text-foreground-muted"
          style={{ textAlign: 'center' }}
        >
          {busy
            ? t('database.busy')
            : Platform.OS === 'web'
              ? t('database.error')
              : t('database.nativeError')}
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
    // Fira family for data/analytics dashboards - precise, technical feel
    FiraSans_400Regular,
    FiraSans_500Medium,
    FiraSans_600SemiBold,
    FiraSans_700Bold,
    FiraCode_400Regular,
    FiraCode_500Medium,
    FiraCode_600SemiBold,
    FiraCode_700Bold,
  });

  const [i18nReady, setI18nReady] = useState(false);
  const [dbError, setDbError] = useState<{ busy: boolean } | null>(null);

  const handleDbError = useCallback((error: unknown) => {
    console.error('Database startup failed:', error);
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
        onInit={initializeDatabaseForStartup}
        onError={handleDbError}
      >
        <SettingsProvider>
          <SessionProvider>
            <AppDirection>
              <PurchasesProvider>
                <AdsProvider>
                  <AppGate />
                </AdsProvider>
              </PurchasesProvider>
            </AppDirection>
          </SessionProvider>
        </SettingsProvider>
      </SQLiteProvider>
    </GestureHandlerRootView>
  );
}

function AppGate() {
  useRefuelingNotifications();
  const { locked, ready } = useSession();
  const { completed } = useOnboarding();
  const segments = useSegments();
  const widgetParams = useGlobalSearchParams<{
    vehicleId?: string;
    action?: string;
  }>();
  const widgetReturnTo =
    String(segments[0]) === 'widget'
      ? widgetReturnPath(widgetParams.vehicleId, widgetParams.action)
      : null;
  const router = useRouter();
  const db = useSQLiteContext();
  const [vehicleCount, setVehicleCount] = useState<number | null>(null);

  useEffect(() => {
    let active = true;
    getVehicles(db)
      .then((vehicles) => {
        if (active) setVehicleCount(vehicles.length);
      })
      .catch(() => {
        if (active) setVehicleCount(0);
      });
    return () => {
      active = false;
    };
  }, [db]);

  const onboardingReady = completed !== null && vehicleCount !== null;
  const hasVehicles = (vehicleCount ?? 0) > 0;
  const showOnboarding = !completed && !hasVehicles;

  useEffect(() => {
    if (!ready || !onboardingReady) {
      return;
    }
    if (locked && segments[0] !== 'lock') {
      router.replace({
        pathname: '/lock',
        params: widgetReturnTo ? { widgetReturnTo } : {},
      });
      return;
    }
    if (showOnboarding && segments[0] !== 'onboarding') {
      router.replace('/onboarding/welcome');
    }
  }, [
    locked,
    ready,
    onboardingReady,
    showOnboarding,
    segments,
    router,
    widgetReturnTo,
  ]);

  if (!ready || !onboardingReady) {
    return null;
  }
  // Render-time guard, not a navigation side effect. Routing to /lock in an
  // effect left every screen registered and mounted for one frame, so a locked
  // screen could still mount and run its data-loading effect before the redirect
  // landed. Returning null here means a locked child never mounts at all.
  if (locked && segments[0] !== 'lock') {
    return null;
  }
  // While onboarding is incomplete and there are no cars, render only the
  // onboarding stack so the main app never mounts before the user finishes
  // the first-run flow (or explicitly skips adding a car).
  if (showOnboarding && segments[0] !== 'onboarding') {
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
      <Stack.Screen name="garage" />
      <Stack.Screen name="app-settings" />
      <Stack.Screen name="manage-data" />
      <Stack.Screen name="about" />
      <Stack.Screen name="privacy" />
      <Stack.Screen name="backup" />
      <Stack.Screen name="pro" />
      <Stack.Screen name="list-editor" />
      <Stack.Screen name="users" />
      <Stack.Screen name="incomes" />
      <Stack.Screen name="lock" />
      <Stack.Screen name="widget" />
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
      <Stack.Screen name="insurance" />
      <Stack.Screen
        name="insurance-form"
        options={{ presentation: 'modal', animation: 'slide_from_bottom' }}
      />
      <Stack.Screen name="maintenance-schedules" />
      <Stack.Screen
        name="safety-checks"
        options={{ presentation: 'modal', animation: 'slide_from_bottom' }}
      />
      <Stack.Screen
        name="maintenance-schedule-form"
        options={{ presentation: 'modal', animation: 'slide_from_bottom' }}
      />
      <Stack.Screen name="onboarding/welcome" />
      <Stack.Screen name="onboarding/features/fuel" />
      <Stack.Screen name="onboarding/features/expenses" />
      <Stack.Screen name="onboarding/features/maintenance" />
      <Stack.Screen name="onboarding/features/checklists" />
      <Stack.Screen name="onboarding/features/reports" />
      <Stack.Screen name="onboarding/features/fleet" />
      <Stack.Screen name="onboarding/language" />
      <Stack.Screen name="onboarding/vehicle" />
    </Stack>
  );
}
