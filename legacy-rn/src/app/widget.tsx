import { useCallback, useState } from 'react';
import { Alert, ActivityIndicator, Pressable, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { useLocalSearchParams, useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { BrandText as Text } from '@/components/brand-text';
import { LoadError } from '@/components/load-error';
import { useSession } from '@/context/session';
import { useAppTheme } from '@/context/settings';
import { getVehicleById } from '@/db/vehicles';
import { setLastVehicleId } from '@/db/settings';
import { useFocusTask } from '@/hooks/useFocusTask';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import { addRecordRoutes } from '@/lib/add-record-navigation';
import { widgetReturnPath } from '@/lib/widget-navigation';

/** Widget actions only route after AppGate has authenticated the user. */
export default function WidgetEntry() {
  const params = useLocalSearchParams<{
    vehicleId?: string;
    action?: string;
  }>();
  const router = useRouter();
  const db = useSQLiteContext();
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const { can } = useSession();
  const [missing, setMissing] = useState(false);
  const open = useCallback(
    async (isCurrent: () => boolean) => {
      if (!widgetReturnPath(params.vehicleId, params.action)) {
        if (isCurrent()) setMissing(true);
        return;
      }
      const id = Number(params.vehicleId);
      const car = await getVehicleById(db, id);
      if (!isCurrent()) return;
      if (!car?.isActive) {
        setMissing(true);
        return;
      }
      await setLastVehicleId(db, id);
      if (!isCurrent()) return;
      const mayAdd = can('create');
      const destinations = {
        ...addRecordRoutes,
        reminders: '/maintenance/reminders',
      } as const;
      const action = params.action as keyof typeof destinations;
      const destination = destinations[action];
      if (destination && action !== 'reminders' && !mayAdd)
        Alert.alert(t('maintenance.users.readOnlyHint'));
      router.replace(
        destination && (mayAdd || action === 'reminders')
          ? { pathname: destination, params: { vehicleId: String(id) } }
          : {
              pathname: '/vehicle/[id]',
              params: { id: String(id), source: 'widget' },
            },
      );
    },
    [db, params.vehicleId, params.action, router, can, t],
  );
  const { loading, failed, retry } = useFocusTask(open);
  return (
    <SafeAreaView className="flex-1 bg-background">
      <View className="flex-1 items-center justify-center gap-4 px-6">
        {failed ? (
          <LoadError onRetry={retry} />
        ) : missing ? (
          <>
            <Text className="text-center font-sans text-foreground">
              {t('vehicles.widgetUnavailable')}
            </Text>
            <Pressable
              accessibilityRole="button"
              onPress={() => router.replace('/garage')}
              className="rounded-2xl bg-brand px-6 py-3"
            >
              <Text className="font-sans-semibold text-on-brand">
                {t('common.close')}
              </Text>
            </Pressable>
          </>
        ) : loading ? (
          <ActivityIndicator color={palette.brand} />
        ) : null}
      </View>
    </SafeAreaView>
  );
}
