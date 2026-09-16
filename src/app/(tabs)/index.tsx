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
import { useAppSettings, useAppTheme } from '@/context/settings';
import { deleteExpense, getExpenses, type Expense } from '@/db/expenses';
import { deleteFuelLog, getFuelLogs, type FuelLog } from '@/db/fuelLogs';
import {
  deleteMaintenance,
  getMaintenanceRecords,
  type MaintenanceRecord,
} from '@/db/maintenance';
import { getActiveReminders, type Reminder } from '@/db/reminders';
import type { OdometerUnit } from '@/db/settings';
import { getVehicles, type Vehicle } from '@/db/vehicles';
import { getLastVehicleId, setLastVehicleId } from '@/db/settings';
import { formatKm, formatMoney, formatEfficiency } from '@/utils/format';

function computeEfficiency(logs: FuelLog[]): number | null {
  const sorted = [...logs].sort((a, b) =>
    a.date === b.date ? a.id - b.id : a.date.localeCompare(b.date),
  );
  let prev: FuelLog | null = null;
  let result: number | null = null;
  for (const log of sorted) {
    if (log.liters <= 0) {
      continue;
    }
    if (
      log.odometer != null &&
      prev != null &&
      prev.odometer != null &&
      log.odometer > prev.odometer
    ) {
      const km = log.odometer - prev.odometer;
      const eff = (log.liters * 100) / km;
      result = Math.round(eff * 10) / 10;
    }
    prev = log;
  }
  return result;
}

function nextService(
  reminders: Reminder[],
  odometer: number | null,
  unit?: OdometerUnit,
): { title: string; detail: string; overdue: boolean } | null {
  const active = reminders.filter((r) => r.status !== 'done');
  if (active.length === 0) {
    return null;
  }
  const today = new Date().toISOString().slice(0, 10);
  const scored = active
    .map((r) => {
      if (r.dueOdometer != null) {
        const left = (r.dueOdometer ?? 0) - (odometer ?? 0);
        return { r, score: Math.max(left, 0), overdue: left < 0, label: `${formatKm(r.dueOdometer, unit)}` };
      }
      if (r.dueDate) {
        const days = Math.round(
          (new Date(r.dueDate).getTime() - new Date(today).getTime()) /
            (24 * 60 * 60 * 1000),
        );
        return { r, score: Math.max(days, 0), overdue: days < 0, label: r.dueDate };
      }
      return { r, score: 1, overdue: false, label: '' };
    })
    .sort((a, b) => a.score - b.score);
  const next = scored[0];
  return {
    title: next.r.title,
    detail: next.r.dueOdometer != null
      ? `${formatKm(Math.abs((next.r.dueOdometer ?? 0) - (odometer ?? 0)), unit)} away`
      : `Due ${next.label}`,
    overdue: next.overdue,
  };
}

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

export default function GarageScreen() {
  const { palette } = useAppTheme();
  useAppSettings();
  const db = useSQLiteContext();
  const router = useRouter();
  const [vehicles, setVehicles] = useState<Vehicle[]>([]);
  const [selectedId, setSelectedId] = useState<number | null>(null);
  const [fuelLogs, setFuelLogs] = useState<FuelLog[]>([]);
  const [expenses, setExpenses] = useState<Expense[]>([]);
  const [serviceRecords, setServiceRecords] = useState<MaintenanceRecord[]>([]);
  const [reminders, setReminders] = useState<Reminder[]>([]);

  const vehicle = vehicles.find((v) => v.id === selectedId) ?? null;

  function handleSelectVehicle(id: number) {
    setSelectedId(id);
    void setLastVehicleId(db, id);
  }

  useFocusEffect(
    useCallback(() => {
      let active = true;
      async function load() {
        const list = await getVehicles(db);
        if (!active) return;
        setVehicles(list);
        const last = await getLastVehicleId(db);
        if (!active) return;
        setSelectedId((prev) =>
          prev != null && list.some((v) => v.id === prev)
            ? prev
            : last != null && list.some((v) => v.id === last)
              ? last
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
    const [logs, exp, rem, maint] = await Promise.all([
      getFuelLogs(db, vehicleId),
      getExpenses(db, vehicleId),
      getActiveReminders(db, vehicleId),
      getMaintenanceRecords(db, vehicleId),
    ]);
    setFuelLogs(logs);
    setExpenses(exp);
    setReminders(rem);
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
          title="Garage"
          description="Add your first car in Vehico."
        />
        <Pressable
          onPress={() => router.push('/vehicle-form')}
          className="mx-4 mb-6 items-center rounded-2xl bg-brand py-3.5 active:opacity-90"
        >
          <Text className="font-sans-semibold text-base text-on-brand">
            Add car
          </Text>
        </Pressable>
      </SafeAreaView>
    );
  }

  const efficiency = computeEfficiency(fuelLogs);
  const now = new Date();
  const monthPrefix = `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}`;
  const spend =
    fuelLogs
      .filter((l) => l.date.startsWith(monthPrefix))
      .reduce((sum, l) => sum + l.cost, 0) +
    expenses
      .filter((e) => e.date.startsWith(monthPrefix))
      .reduce((sum, e) => sum + e.amount, 0);

  const service = nextService(
    reminders,
    vehicle?.odometer ?? null,
    vehicle?.odometerUnit,
  );

  const feed: TimelineItem[] = [
    ...fuelLogs.map((log) => ({ kind: 'fuel' as const, log })),
    ...expenses.map((expense) => ({ kind: 'expense' as const, expense })),
    ...serviceRecords.map((record) => ({ kind: 'service' as const, record })),
  ]
    .sort((a, b) => itemDate(b).localeCompare(itemDate(a)))
    .slice(0, 6);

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
    <SafeAreaView edges={['top']} className="flex-1 bg-background">
      <ScrollView contentContainerClassName="pb-16">
        <View className="relative px-4">
          <View className="pb-2 pt-4">
            <Text className="font-sans-bold text-2xl text-foreground">
              Garage
            </Text>
          </View>

          <View className="gap-3">
            <VehicleDropdown
              vehicles={vehicles}
              selectedId={selectedId}
              onSelect={handleSelectVehicle}
            />
            <Pressable
              accessibilityRole="button"
              onPress={() =>
                router.push({
                  pathname: '/vehicle/[id]',
                  params: { id: String(vehicle!.id) },
                })
              }
              className="rounded-3xl border border-border bg-card p-5 active:opacity-90"
            >
              <View className="flex-row items-center justify-between">
                <Text className="font-sans-medium text-sm uppercase tracking-wider text-foreground-muted">
                  Odometer
                </Text>
                <Ionicons name="speedometer" size={20} color={palette.brand} />
              </View>
              <Text className="mt-2 font-mono-bold text-4xl text-foreground">
                {formatKm(vehicle?.odometer ?? 0, vehicle?.odometerUnit)}
              </Text>
              <Text className="mt-1 font-sans text-sm text-foreground-muted">
                Last known reading
              </Text>
            </Pressable>
          </View>

          <View className="mt-4 flex-row gap-3">
            <View className="flex-1 rounded-2xl border border-border bg-card p-4">
              <Text className="font-sans-medium text-xs uppercase tracking-wider text-foreground-muted">
                Spend
              </Text>
              <Text className="mt-1 font-mono-semibold text-lg text-amber">
                {formatMoney(spend)}
              </Text>
              <Text className="font-sans text-xs text-foreground-muted">
                this month
              </Text>
            </View>
            <View className="flex-1 rounded-2xl border border-border bg-card p-4">
              <Text className="font-sans-medium text-xs uppercase tracking-wider text-foreground-muted">
                Efficiency
              </Text>
              <Text className="mt-1 font-mono-semibold text-lg text-teal">
                {efficiency != null ? formatEfficiency(efficiency) : '—'}
              </Text>
              <Text className="font-sans text-xs text-foreground-muted">
                last tank
              </Text>
            </View>
            <View className="flex-1 rounded-2xl border border-border bg-card p-4">
              <Text className="font-sans-medium text-xs uppercase tracking-wider text-foreground-muted">
                Next service
              </Text>
              <Text
                className={`mt-1 font-sans-semibold text-sm ${
                  service?.overdue ? 'text-danger' : 'text-foreground'
                }`}
                numberOfLines={1}
              >
                {service ? service.title : 'All caught up'}
              </Text>
              <Text
                className="font-mono text-xs text-foreground-muted"
                numberOfLines={1}
              >
                {service ? service.detail : '—'}
              </Text>
            </View>
          </View>

          <View className="mt-4 flex-row gap-3">
            <Pressable
              accessibilityRole="button"
              onPress={() =>
                router.push({
                  pathname: '/log',
                  params: {
                    segment: 'fuel',
                    vehicleId: selectedId != null ? String(selectedId) : undefined,
                  },
                })
              }
              className="flex-1 flex-row items-center justify-center gap-2 rounded-2xl bg-brand py-3.5 active:opacity-90"
            >
              <Ionicons name="water" size={18} color="#12161A" />
              <Text className="font-sans-semibold text-base text-on-brand">
                Log fuel
              </Text>
            </Pressable>
            <Pressable
              accessibilityRole="button"
              onPress={() =>
                router.push({
                  pathname: '/log',
                  params: {
                    segment: 'expense',
                    vehicleId: selectedId != null ? String(selectedId) : undefined,
                  },
                })
              }
              className="flex-1 flex-row items-center justify-center gap-2 rounded-2xl border border-border bg-card py-3.5 active:opacity-90"
            >
              <Ionicons name="receipt" size={18} color={palette.brand} />
              <Text className="font-sans-semibold text-base text-foreground">
                Log expense
              </Text>
            </Pressable>
          </View>

          <View className="mt-5 flex-row items-center justify-between">
            <Text className="font-sans-semibold text-lg text-foreground">
              Recent activity
            </Text>
            <Pressable
              accessibilityRole="button"
              onPress={() => router.push('/history')}
              hitSlop={8}
            >
              <Text className="font-sans-medium text-sm text-brand">
                View all
              </Text>
            </Pressable>
          </View>

          {feed.length > 0 ? (
            <RecordTimeline
              items={feed}
              unit={vehicle?.odometerUnit}
              onPress={openEdit}
              onDelete={requestDelete}
            />
          ) : (
            <View className="items-center gap-2 px-8 py-14">
              <Ionicons name="receipt-outline" size={40} color={palette.foregroundMuted} />
              <Text className="font-sans-semibold text-lg text-foreground">
                No activity yet
              </Text>
              <Text className="text-center font-sans text-sm text-foreground-muted">
                Log your first fill-up, expense or service.
              </Text>
            </View>
          )}
        </View>
      </ScrollView>
    </SafeAreaView>
  );
}