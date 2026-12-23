import Ionicons from '@expo/vector-icons/Ionicons';
import { useFocusEffect, useLocalSearchParams, useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useCallback, useState } from 'react';
import {
  ActivityIndicator,
  Pressable,
  ScrollView,
  Text,
  View,
} from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { SafetyChecksPanel } from '@/components/safety-checks-panel';
import { VehicleDropdown } from '@/components/vehicle-dropdown';
import { useAppTheme } from '@/context/settings';
import { useSession } from '@/context/session';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import {
  syncSafetyChecks,
  completeSafetyCheck,
  type SafetyCheckPlan,
} from '@/db/safetyChecks';
import { getVehicles, type Vehicle } from '@/db/vehicles';
import { getLastVehicleId, setLastVehicleId } from '@/db/settings';

export default function SafetyChecksScreen() {
  const db = useSQLiteContext();
  const router = useRouter();
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const params = useLocalSearchParams<{ vehicleId?: string }>();
  const { can } = useSession();
  const [vehicles, setVehicles] = useState<Vehicle[]>([]);
  const [selectedId, setSelectedId] = useState<number | null>(null);
  const [plans, setPlans] = useState<SafetyCheckPlan[]>([]);
  const [loading, setLoading] = useState(true);
  const [failed, setFailed] = useState(false);
  useFocusEffect(
    useCallback(() => {
      let active = true;
      setLoading(true);
      setFailed(false);
      (async () => {
        try {
          const list = await getVehicles(db);
          const saved = await getLastVehicleId(db);
          const requested = params.vehicleId ? Number(params.vehicleId) : saved;
          const id =
            list.find((v) => v.id === requested)?.id ?? list[0]?.id ?? null;
          const next = id == null ? [] : await syncSafetyChecks(db, id);
          if (active) {
            setVehicles(list);
            setSelectedId(id);
            setPlans(next);
          }
        } catch {
          if (active) setFailed(true);
        } finally {
          if (active) setLoading(false);
        }
      })();
      return () => {
        active = false;
      };
    }, [db, params.vehicleId]),
  );
  return (
    <SafeAreaView className="flex-1 bg-background" edges={['top', 'bottom']}>
      <View className="flex-row items-center justify-between px-4 py-4">
        <Text className="font-sans-bold text-xl text-foreground">
          {t('maintenance.safety.title')}
        </Text>
        <Pressable
          accessibilityRole="button"
          accessibilityLabel={t('common.close')}
          onPress={() => router.back()}
          className="h-11 w-11 items-center justify-center rounded-full bg-card"
        >
          <Ionicons name="close" size={24} color={palette.foreground} />
        </Pressable>
      </View>
      {loading ? (
        <ActivityIndicator color={palette.brand} />
      ) : (
        <ScrollView
          contentContainerStyle={{ padding: 16, paddingBottom: 40, gap: 18 }}
        >
          <VehicleDropdown
            vehicles={vehicles}
            selectedId={selectedId}
            onSelect={(id) => {
              router.setParams({ vehicleId: String(id) });
              void setLastVehicleId(db, id);
            }}
          />
          {failed ? (
            <Text className="font-sans text-foreground-muted">
              {t('common.logValidation.issues.checkFailed')}
            </Text>
          ) : (
            <SafetyChecksPanel
              plans={plans}
              canEdit={can('create')}
              onChanged={async () => {
                if (selectedId != null)
                  setPlans(await syncSafetyChecks(db, selectedId));
              }}
              onLog={(id) => {
                void (async () => {
                  await completeSafetyCheck(db, id);
                  if (selectedId != null)
                    setPlans(await syncSafetyChecks(db, selectedId));
                })();
              }}
            />
          )}
          {!vehicles.length && (
            <Text className="font-sans text-foreground-muted">
              {t('maintenance.createVehicleFirst')}
            </Text>
          )}
        </ScrollView>
      )}
    </SafeAreaView>
  );
}
