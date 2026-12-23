import { useFocusTask } from '@/hooks/useFocusTask';
import { LoadError } from '@/components/load-error';
import Ionicons from '@expo/vector-icons/Ionicons';
import { useLocalSearchParams, useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useCallback, useState } from 'react';
import {
  ActivityIndicator,
  Alert,
  FlatList,
  Pressable,
  Text,
  View,
} from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';

import { Fab } from '@/components/fab';
import { SwipeableRow } from '@/components/swipeable-row';
import { useAppTheme, useSettingsSnapshot } from '@/context/settings';
import { useResetStackOnEntry } from '@/hooks/useResetStackOnEntry';
import {
  deleteMaintenance,
  getMaintenanceRecords,
  type MaintenanceRecord,
} from '@/db/maintenance';
import { formatKm, formatMoney, formatTypeName } from '@/utils/format';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import { getLastVehicleId, setLastVehicleId } from '@/db/settings';
import { HeaderIconButton } from '@/components/header-icon-button';
import { ScreenHeader } from '@/components/screen-header';
import { getVehicleById, getVehicles, type Vehicle } from '@/db/vehicles';

export default function MaintenanceScreen() {
  const { from } = useLocalSearchParams<{ from?: string }>();
  // Opened from the "Service history" row in Settings.
  useResetStackOnEntry(from === 'settings');
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  useSettingsSnapshot();
  const db = useSQLiteContext();
  const router = useRouter();
  const [vehicles, setVehicles] = useState<Vehicle[]>([]);
  const [selectedId, setSelectedId] = useState<number | null>(null);
  const [vehicle, setVehicle] = useState<Vehicle | null>(null);
  const [records, setRecords] = useState<MaintenanceRecord[]>([]);

  const loadHistory = useCallback(
    async (isCurrent: () => boolean) => {
      const [list, lastId] = await Promise.all([
        getVehicles(db),
        getLastVehicleId(db),
      ]);
      const id = list.some((v) => v.id === lastId)
        ? lastId
        : list.some((v) => v.id === selectedId)
          ? selectedId
          : (list[0]?.id ?? null);
      const v = id == null ? null : await getVehicleById(db, id);
      const next = v ? await getMaintenanceRecords(db, v.id) : [];
      if (!isCurrent()) return;
      setVehicles(list);
      setSelectedId(id);
      setVehicle(v);
      setRecords(next);
    },
    [db, selectedId],
  );
  const { loading, failed, retry } = useFocusTask(loadHistory);

  function openForm(id?: number) {
    router.push(
      id
        ? { pathname: '/maintenance-form', params: { id: String(id) } }
        : '/maintenance-form',
    );
  }

  async function handleDelete(record: MaintenanceRecord) {
    await deleteMaintenance(db, record.id);
    setRecords((prev) => prev.filter((item) => item.id !== record.id));
  }

  return (
    <SafeAreaView edges={['top', 'bottom']} className="flex-1 bg-background">
      <View className="px-4">
        <ScreenHeader
          title={t('maintenance.title')}
          backTo="/settings"
          vehicles={vehicles}
          selectedId={selectedId}
          onSelectVehicle={async (id) => {
            try {
              await setLastVehicleId(db, id);
              setSelectedId(id);
            } catch {
              Alert.alert(t('common.loadFailed'));
            }
          }}
          actions={
            <HeaderIconButton
              icon="people"
              size={20}
              accessibilityLabel={t('maintenance.drivers.title')}
              onPress={() => router.push('/maintenance/drivers')}
            />
          }
        />
      </View>

      {failed ? (
        <LoadError onRetry={retry} />
      ) : loading ? (
        <View className="flex-1 items-center justify-center">
          <ActivityIndicator color={palette.brand} size="large" />
        </View>
      ) : (
        <FlatList
          data={records}
          keyExtractor={(item) => String(item.id)}
          contentContainerStyle={{ padding: 16, paddingBottom: 120, gap: 12 }}
          ListEmptyComponent={
            <View className="items-center gap-2 px-8 py-24">
              <Ionicons
                name="construct"
                size={40}
                color={palette.foregroundMuted}
              />
              <Text className="font-sans-semibold text-lg text-foreground">
                {t('maintenance.emptyMaintenanceTitle')}
              </Text>
              <Text className="text-center font-sans text-sm text-foreground-muted">
                {vehicle
                  ? t('maintenance.emptyMaintenanceHint')
                  : t('maintenance.addVehicleFirst')}
              </Text>
            </View>
          }
          renderItem={({ item }) => (
            <SwipeableRow onDelete={() => handleDelete(item)}>
              <Pressable
                accessibilityRole="button"
                onPress={() => openForm(item.id)}
                className="rounded-2xl border border-border bg-card p-4 active:opacity-80"
              >
                <View className="flex-row items-center justify-between">
                  <Text className="font-sans-semibold text-base text-foreground">
                    {formatTypeName(item.serviceTypes) || item.serviceType}
                  </Text>
                  <Text className="font-mono text-sm text-foreground-muted">
                    {item.date}
                  </Text>
                </View>
                {item.description ? (
                  <Text className="mt-1 font-sans text-sm text-foreground-muted">
                    {item.description}
                  </Text>
                ) : null}
                <View className="mt-2 flex-row items-center gap-4">
                  <Text className="font-mono-semibold text-sm text-amber">
                    {formatMoney(item.totalCost)}
                  </Text>
                  {item.type !== 'other' ? (
                    <View className="flex-row items-center gap-1 rounded-full bg-background-elevated px-2 py-0.5">
                      <Ionicons
                        name={
                          item.type === 'preventive'
                            ? 'shield-checkmark-outline'
                            : 'build-outline'
                        }
                        size={12}
                        color={palette.foregroundMuted}
                      />
                      <Text className="font-sans text-xs text-foreground-muted">
                        {t(`maintenance.serviceForm.kind.${item.type}`)}
                      </Text>
                    </View>
                  ) : null}
                  {item.odometer != null ? (
                    <View className="flex-row items-center gap-1">
                      <Ionicons
                        name="speedometer"
                        size={14}
                        color={palette.foregroundMuted}
                      />
                      <Text className="font-mono text-sm text-foreground-muted">
                        {formatKm(item.odometer, vehicle?.odometerUnit)}
                      </Text>
                    </View>
                  ) : null}
                </View>
              </Pressable>
            </SwipeableRow>
          )}
        />
      )}

      <Fab onPress={() => openForm()} />
    </SafeAreaView>
  );
}
