import { useFocusEffect, useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useCallback, useEffect, useState } from 'react';
import { ActivityIndicator, FlatList, Text, View } from 'react-native';

import { FuelLogCard } from '@/components/fuel-log-card';
import { LogsScaffold } from '@/components/logs-scaffold';
import { SwipeableRow } from '@/components/swipeable-row';
import { useAppTheme } from '@/context/settings';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import { deleteFuelLog, getFuelLogs, type FuelLog } from '@/db/fuelLogs';
import { getVehicles, type Vehicle } from '@/db/vehicles';
import { getLastVehicleId, setLastVehicleId } from '@/db/settings';

export default function FuelLogsScreen() {
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const db = useSQLiteContext();
  const router = useRouter();
  const [vehicles, setVehicles] = useState<Vehicle[]>([]);
  const [selectedVehicleId, setSelectedVehicleId] = useState<number | null>(
    null,
  );
  const [logs, setLogs] = useState<FuelLog[]>([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    if (selectedVehicleId != null) {
      void setLastVehicleId(db, selectedVehicleId);
    }
  }, [db, selectedVehicleId]);

  function handleSelectVehicle(id: number) {
    setSelectedVehicleId(id);
    void setLastVehicleId(db, id);
  }

  useFocusEffect(
    useCallback(() => {
      let active = true;
      async function load() {
        const list = await getVehicles(db);
        if (!active) return;
        setVehicles(list);
        const primary = list[0] ?? null;
        const last = await getLastVehicleId(db);
        if (!active) return;
        setSelectedVehicleId(
          last != null && list.some((v) => v.id === last)
            ? last
            : (primary?.id ?? null),
        );
        setLoading(false);
      }
      load();
      return () => {
        active = false;
      };
    }, [db]),
  );

  useFocusEffect(
    useCallback(() => {
      let active = true;
      async function load() {
        const vehicleId = selectedVehicleId;
        if (vehicleId == null) {
          return;
        }
        const list = await getFuelLogs(db, vehicleId);
        if (active) {
          setLogs(list);
        }
      }
      load();
      return () => {
        active = false;
      };
    }, [db, selectedVehicleId]),
  );

  function openForm(id?: number) {
    router.push(
      id
        ? { pathname: '/fuel-log-form', params: { id: String(id) } }
        : {
            pathname: '/fuel-log-form',
            params:
              selectedVehicleId != null
                ? { vehicleId: String(selectedVehicleId) }
                : {},
          },
    );
  }

  async function handleDelete(log: FuelLog) {
    await deleteFuelLog(db, log.id);
    setLogs((prev) => prev.filter((item) => item.id !== log.id));
  }

  return (
    <LogsScaffold
      segment="fuel"
      onSegmentChange={() => router.replace('/logs/expenses')}
      onAdd={() => openForm()}
      vehicles={vehicles}
      selectedVehicleId={selectedVehicleId}
      onVehicleSelect={handleSelectVehicle}
    >
      {loading ? (
        <View className="flex-1 items-center justify-center">
          <ActivityIndicator color={palette.brand} size="large" />
        </View>
      ) : null}
      <FlatList
        data={logs}
        keyExtractor={(item) => String(item.id)}
        contentContainerStyle={{ padding: 16, paddingBottom: 120, gap: 12 }}
        ListEmptyComponent={
          loading ? null : (
            <View className="items-center gap-2 px-8 py-24">
              <Text className="font-sans-semibold text-lg text-foreground">
                {t('maintenance.emptyFuelTitle')}
              </Text>
              <Text className="text-center font-sans text-sm text-foreground-muted">
                {vehicles.length > 0
                  ? t('maintenance.emptyFuelHint')
                  : t('maintenance.addVehicleFirst')}
              </Text>
            </View>
          )
        }
        renderItem={({ item }) => (
          <SwipeableRow onDelete={() => handleDelete(item)}>
            <FuelLogCard
              log={item}
              unit={
                vehicles.find((v) => v.id === selectedVehicleId)?.odometerUnit
              }
              onPress={() => openForm(item.id)}
            />
          </SwipeableRow>
        )}
      />
    </LogsScaffold>
  );
}
