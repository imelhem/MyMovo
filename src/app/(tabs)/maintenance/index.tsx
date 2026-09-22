import Ionicons from '@expo/vector-icons/Ionicons';
import { useFocusEffect, useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useCallback, useState } from 'react';
import {
  ActivityIndicator,
  FlatList,
  Pressable,
  Text,
  View,
} from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';

import { Fab } from '@/components/fab';
import { SwipeableRow } from '@/components/swipeable-row';
import { useAppTheme, useSettingsSnapshot } from '@/context/settings';
import {
  deleteMaintenance,
  getMaintenanceRecords,
  type MaintenanceRecord,
} from '@/db/maintenance';
import { formatKm, formatMoney, formatTypeName } from '@/utils/format';
import { getPrimaryVehicle, type Vehicle } from '@/db/vehicles';

export default function MaintenanceScreen() {
  const { palette } = useAppTheme();
  useSettingsSnapshot();
  const db = useSQLiteContext();
  const router = useRouter();
  const [vehicle, setVehicle] = useState<Vehicle | null>(null);
  const [records, setRecords] = useState<MaintenanceRecord[]>([]);
  const [loading, setLoading] = useState(true);

  useFocusEffect(
    useCallback(() => {
      let active = true;
      async function load() {
        const primary = await getPrimaryVehicle(db);
        if (!active) return;
        setVehicle(primary);
        setRecords(primary ? await getMaintenanceRecords(db, primary.id) : []);
        setLoading(false);
      }
      load();
      return () => {
        active = false;
      };
    }, [db]),
  );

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
    <SafeAreaView edges={['top']} className="flex-1 bg-background">
      <View className="flex-row items-center justify-between px-4 pb-2 pt-4">
        <Text className="font-sans-bold text-2xl text-foreground">
          Maintenance
        </Text>
        <View className="flex-row gap-1 rounded-xl bg-background-elevated p-1">
          {[
            { key: 'records', label: 'Records' },
            { key: 'reminders', label: 'Reminders' },
          ].map((tab) => {
            const active = tab.key === 'records';
            return (
              <Pressable
                key={tab.key}
                accessibilityRole="button"
                onPress={() => router.push('/maintenance/reminders')}
                className={`rounded-lg px-3 py-1.5 ${
                  active ? 'bg-brand' : ''
                }`}
              >
                <Text
                  className={`text-sm ${
                    active
                      ? 'font-sans-semibold text-on-brand'
                      : 'font-sans text-foreground-muted'
                  }`}
                >
                  {tab.label}
                </Text>
              </Pressable>
            );
          })}
        </View>
      </View>

      {loading ? (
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
              <Ionicons name="construct" size={40} color={palette.foregroundMuted} />
              <Text className="font-sans-semibold text-lg text-foreground">
                No maintenance records
              </Text>
              <Text className="text-center font-sans text-sm text-foreground-muted">
                {vehicle
                  ? 'Tap + to record your first service.'
                  : 'Add a vehicle in Garage first.'}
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
                  {item.odometer != null ? (
                    <View className="flex-row items-center gap-1">
                      <Ionicons name="speedometer" size={14} color={palette.foregroundMuted} />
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