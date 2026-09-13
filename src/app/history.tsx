import Ionicons from '@expo/vector-icons/Ionicons';
import { useFocusEffect, useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useCallback, useState } from 'react';
import { Alert, Pressable, ScrollView, Text, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';

import { EmptyScreen } from '@/components/empty-screen';
import {
  itemDate,
  RecordTimeline,
  type TimelineItem,
} from '@/components/record-timeline';
import { VehicleDropdown } from '@/components/vehicle-dropdown';
import { deleteExpense, getExpenses, type Expense } from '@/db/expenses';
import { deleteFuelLog, getFuelLogs, type FuelLog } from '@/db/fuelLogs';
import {
  deleteMaintenance,
  getMaintenanceRecords,
  type MaintenanceRecord,
} from '@/db/maintenance';
import { getVehicles, type Vehicle } from '@/db/vehicles';
import { useAppTheme } from '@/context/settings';

function deleteLabel(item: TimelineItem): string {
  switch (item.kind) {
    case 'fuel':
      return 'fuel log';
    case 'expense':
      return 'expense';
    case 'service':
      return 'service record';
  }
}

export default function HistoryScreen() {
  const db = useSQLiteContext();
  const router = useRouter();
  const { palette } = useAppTheme();
  const [vehicles, setVehicles] = useState<Vehicle[]>([]);
  const [selectedId, setSelectedId] = useState<number | null>(null);
  const [fuelLogs, setFuelLogs] = useState<FuelLog[]>([]);
  const [expenses, setExpenses] = useState<Expense[]>([]);
  const [serviceRecords, setServiceRecords] = useState<MaintenanceRecord[]>([]);

  useFocusEffect(
    useCallback(() => {
      let active = true;
      async function load() {
        const list = await getVehicles(db);
        if (!active) return;
        setVehicles(list);
        setSelectedId((prev) =>
          prev != null && list.some((v) => v.id === prev)
            ? prev
            : (list[0]?.id ?? null),
        );
      }
      load();
      return () => {
        active = false;
      };
    }, [db]),
  );

  const reload = useCallback(async () => {
    const vehicleId = selectedId;
    if (vehicleId == null) return;
    const [logs, exp, maint] = await Promise.all([
      getFuelLogs(db, vehicleId),
      getExpenses(db, vehicleId),
      getMaintenanceRecords(db, vehicleId),
    ]);
    setFuelLogs(logs);
    setExpenses(exp);
    setServiceRecords(maint);
  }, [db, selectedId]);

  useFocusEffect(
    useCallback(() => {
      reload();
    }, [reload]),
  );

  function requestDelete(item: TimelineItem) {
    const label = deleteLabel(item);
    Alert.alert(
      'Delete record',
      `Delete this ${label}? This cannot be undone.`,
      [
        { text: 'Cancel', style: 'cancel' },
        {
          text: 'Delete',
          style: 'destructive',
          onPress: () => {
            if (item.kind === 'fuel') {
              deleteFuelLog(db, item.log.id);
            } else if (item.kind === 'expense') {
              deleteExpense(db, item.expense.id);
            } else {
              deleteMaintenance(db, item.record.id);
            }
            reload();
          },
        },
      ],
    );
  }

  if (vehicles.length === 0) {
    return (
      <SafeAreaView edges={['top']} className="flex-1 bg-background">
        <EmptyScreen
          title="History"
          description="Add a vehicle to see its records."
        />
      </SafeAreaView>
    );
  }

  const items: TimelineItem[] = [
    ...fuelLogs.map((log) => ({ kind: 'fuel' as const, log })),
    ...expenses.map((expense) => ({ kind: 'expense' as const, expense })),
    ...serviceRecords.map((record) => ({
      kind: 'service' as const,
      record,
    })),
  ].sort((a, b) => itemDate(b).localeCompare(itemDate(a)));

  function openEdit(item: TimelineItem) {
    if (item.kind === 'fuel') {
      router.push({
        pathname: '/fuel-log-form',
        params: { id: String(item.log.id) },
      });
    } else if (item.kind === 'expense') {
      router.push({
        pathname: '/expense-form',
        params: { id: String(item.expense.id) },
      });
    } else {
      router.push({
        pathname: '/maintenance-form',
        params: { id: String(item.record.id) },
      });
    }
  }

  return (
    <SafeAreaView edges={['top', 'bottom']} className="flex-1 bg-background">
      <View className="relative px-4 pb-6 pt-4">
        <View className="flex-row items-center justify-between">
          <Text className="font-sans-bold text-2xl text-foreground">History</Text>
          <Pressable
            accessibilityRole="button"
            accessibilityLabel="Close"
            onPress={() => router.back()}
            className="h-10 w-10 items-center justify-center rounded-full bg-background-elevated active:opacity-70"
          >
            <Ionicons name="close" size={22} color={palette.foreground} />
          </Pressable>
        </View>
      </View>

      <ScrollView contentContainerClassName="pb-16">
        <View className="relative px-4">
          <VehicleDropdown
            vehicles={vehicles}
            selectedId={selectedId}
            onSelect={setSelectedId}
          />
          {items.length > 0 ? (
            <View className="pt-2">
              <RecordTimeline
                items={items}
                unit={
                  vehicles.find((v) => v.id === selectedId)?.odometerUnit
                }
                onPress={openEdit}
                onDelete={requestDelete}
              />
            </View>
          ) : (
            <View className="items-center gap-2 px-8 py-14">
              <Ionicons name="receipt-outline" size={40} color={palette.foregroundMuted} />
              <Text className="font-sans-semibold text-lg text-foreground">
                No records yet
              </Text>
              <Text className="text-center font-sans text-sm text-foreground-muted">
                Your fuel logs, expenses, and service records will appear here.
              </Text>
            </View>
          )}
        </View>
      </ScrollView>
    </SafeAreaView>
  );
}