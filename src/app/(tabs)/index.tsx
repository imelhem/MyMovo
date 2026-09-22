import Ionicons from '@expo/vector-icons/Ionicons';
import { useFocusEffect, useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useCallback, useEffect, useState } from 'react';
import { Alert, Platform, Pressable, ScrollView, Text, TextInput, View } from 'react-native';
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
import { getChecklistRuns, type ChecklistRun } from '@/db/checklists';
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

function itemHaystack(item: TimelineItem): string {
  const parts: (string | number | null | undefined)[] = [];
  if (item.kind === 'fuel') {
    const log = item.log;
    parts.push(
      log.station,
      log.fuelType,
      log.date,
      log.time,
      log.cost,
      log.odometer,
      log.liters,
      log.notes,
    );
  } else if (item.kind === 'expense') {
    const expense = item.expense;
    parts.push(
      expense.title,
      ...expense.categories,
      expense.description,
      expense.amount,
      expense.date,
      expense.time,
      expense.paymentMethod,
      expense.odometer,
      expense.notes,
    );
  } else {
    const record = item.record;
    parts.push(
      record.title,
      ...record.serviceTypes,
      record.description,
      record.totalCost,
      record.date,
      record.time,
      record.paymentMethod,
      record.odometer,
      record.notes,
    );
  }
  return parts
    .filter((p) => p != null && String(p).trim() !== '')
    .join(' ')
    .toLowerCase();
}

function matchesQuery(item: TimelineItem, query: string): boolean {
  const q = query.trim().toLowerCase();
  if (q === '') {
    return true;
  }
  return q.split(/\s+/).every((word) => itemHaystack(item).includes(word));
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
  const [checklistRuns, setChecklistRuns] = useState<ChecklistRun[]>([]);
  const [query, setQuery] = useState('');
  const [searchOpen, setSearchOpen] = useState(false);
  const [typeFilter, setTypeFilter] = useState<'all' | TimelineItem['kind']>('all');

  const vehicle = vehicles.find((v) => v.id === selectedId) ?? null;

  useEffect(() => {
    if (selectedId != null) {
      void setLastVehicleId(db, selectedId);
    }
  }, [db, selectedId]);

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
    const [logs, exp, rem, maint, runs] = await Promise.all([
      getFuelLogs(db, vehicleId),
      getExpenses(db, vehicleId),
      getActiveReminders(db, vehicleId),
      getMaintenanceRecords(db, vehicleId),
      getChecklistRuns(db, vehicleId),
    ]);
    setFuelLogs(logs);
    setExpenses(exp);
    setReminders(rem);
    setServiceRecords(maint);
    setChecklistRuns(runs.slice(0, 3));
  }, [db, selectedId]);

  useFocusEffect(
    useCallback(() => {
      reload();
      if (Platform.OS !== 'web') {
        import('@/services/notifications').then(
          ({ notifyNewlyDueReminders, syncReminderNotifications }) => {
            notifyNewlyDueReminders(db).catch(() => {});
            syncReminderNotifications(db).catch(() => {});
          },
        );
      }
    }, [db, reload]),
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
          onPress: async () => {
            if (item.kind === 'fuel') {
              setFuelLogs((prev) => prev.filter((l) => l.id !== item.log.id));
              await deleteFuelLog(db, item.log.id);
            } else if (item.kind === 'expense') {
              setExpenses((prev) => prev.filter((e) => e.id !== item.expense.id));
              await deleteExpense(db, item.expense.id);
            } else {
              setServiceRecords((prev) => prev.filter((r) => r.id !== item.record.id));
              await deleteMaintenance(db, item.record.id);
            }
            await reload();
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

  const allItems: TimelineItem[] = [
    ...fuelLogs.map((log) => ({ kind: 'fuel' as const, log })),
    ...expenses.map((expense) => ({ kind: 'expense' as const, expense })),
    ...serviceRecords.map((record) => ({ kind: 'service' as const, record })),
  ].sort((a, b) => itemDate(b).localeCompare(itemDate(a)));

  const searching = query.trim() !== '';
  const filtering = searching || typeFilter !== 'all';
  const typeFiltered =
    typeFilter === 'all' ? allItems : allItems.filter((item) => item.kind === typeFilter);
  const feed = searching
    ? typeFiltered.filter((item) => matchesQuery(item, query)).slice(0, 30)
    : typeFiltered.slice(0, 6);
  const typeCounts = {
    fuel: allItems.filter((item) => item.kind === 'fuel').length,
    expense: allItems.filter((item) => item.kind === 'expense').length,
    service: allItems.filter((item) => item.kind === 'service').length,
  };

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
          <View className="flex-row items-center gap-2 pb-2 pt-4">
            <Pressable
              accessibilityRole="button"
              accessibilityLabel={searchOpen ? 'Close search' : 'Search records'}
              onPress={() => {
                if (searchOpen) {
                  setSearchOpen(false);
                  setQuery('');
                  setTypeFilter('all');
                } else {
                  setSearchOpen(true);
                }
              }}
              hitSlop={8}
              className="h-10 w-10 items-center justify-center rounded-full bg-background-elevated active:opacity-70"
            >
              <Ionicons
                name={searchOpen ? 'close' : 'search'}
                size={20}
                color={searchOpen ? palette.brand : palette.foreground}
              />
            </Pressable>
            <Text className="font-sans-bold text-2xl text-foreground">
              Garage
            </Text>
          </View>

          {searchOpen ? (
            <View className="gap-2 pb-1">
              <View className="flex-row items-center gap-2 rounded-2xl border border-border bg-card px-4 py-1">
                <Ionicons name="search" size={18} color={palette.foregroundMuted} />
                <TextInput
                  value={query}
                  onChangeText={setQuery}
                  placeholder="Search records…"
                  placeholderTextColor={palette.foregroundMuted}
                  returnKeyType="search"
                  autoFocus
                  className="flex-1 py-2.5 font-sans text-base text-foreground"
                />
                {searching ? (
                  <Pressable
                    accessibilityRole="button"
                    accessibilityLabel="Clear search"
                    onPress={() => setQuery('')}
                    hitSlop={8}
                  >
                    <Ionicons name="close-circle" size={18} color={palette.foregroundMuted} />
                  </Pressable>
                ) : null}
              </View>
              <View className="flex-row flex-wrap items-center gap-2">
                {(
                  [
                    { key: 'all', label: `All (${allItems.length})` },
                    { key: 'fuel', label: `Fuel (${typeCounts.fuel})` },
                    { key: 'expense', label: `Expense (${typeCounts.expense})` },
                    { key: 'service', label: `Service (${typeCounts.service})` },
                  ] as { key: 'all' | TimelineItem['kind']; label: string }[]
                ).map((option) => {
                  const active = option.key === typeFilter;
                  return (
                    <Pressable
                      key={option.key}
                      accessibilityRole="radio"
                      accessibilityState={{ selected: active }}
                      onPress={() => setTypeFilter(option.key)}
                      className={`rounded-full border px-3 py-1.5 ${
                        active ? 'border-brand bg-brand' : 'border-border bg-card'
                      }`}
                    >
                      <Text
                        className={`text-xs ${
                          active
                            ? 'font-sans-semibold text-on-brand'
                            : 'font-sans text-foreground'
                        }`}
                      >
                        {option.label}
                      </Text>
                    </Pressable>
                  );
                })}
              </View>
              <Text className="font-sans text-xs text-foreground-muted">
                Showing {feed.length} of {typeFiltered.length} records
              </Text>
            </View>
          ) : null}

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

          <View className="mt-5 flex-row items-center justify-between">
            <Text className="font-sans-semibold text-lg text-foreground">
              Checklists
            </Text>
            <Pressable
              accessibilityRole="button"
              onPress={() => router.push('/checklists')}
              hitSlop={8}
            >
              <Text className="font-sans-medium text-sm text-brand">
                View all
              </Text>
            </Pressable>
          </View>

          {checklistRuns.length > 0 ? (
            <View className="mt-3 gap-2">
              {checklistRuns.map((run) => {
                const done = run.items.filter((i) => i.checked).length;
                return (
                  <Pressable
                    key={run.id}
                    accessibilityRole="button"
                    onPress={() => router.push('/checklists')}
                    className="flex-row items-center gap-3 rounded-2xl border border-border bg-card p-4 active:opacity-80"
                  >
                    <View className="h-11 w-11 items-center justify-center rounded-full bg-teal/15">
                      <Ionicons name="checkbox" size={20} color={palette.teal} />
                    </View>
                    <View className="flex-1 gap-0.5">
                      <Text
                        className="font-sans-semibold text-base text-foreground"
                        numberOfLines={1}
                      >
                        {run.templateName ?? 'Checklist'}
                      </Text>
                      <Text className="font-mono text-xs text-foreground-muted">
                        {run.date}
                        {run.time ? ` · ${run.time}` : ''} · {done}/{run.items.length} checked
                      </Text>
                    </View>
                    <Ionicons
                      name="chevron-forward"
                      size={20}
                      color={palette.foregroundMuted}
                    />
                  </Pressable>
                );
              })}
            </View>
          ) : (
            <Pressable
              accessibilityRole="button"
              onPress={() => router.push('/checklist-form')}
              className="mt-3 flex-row items-center gap-3 rounded-2xl border border-dashed border-border bg-card p-4 active:opacity-80"
            >
              <View className="h-11 w-11 items-center justify-center rounded-full bg-teal/15">
                <Ionicons name="checkbox-outline" size={20} color={palette.teal} />
              </View>
              <View className="flex-1 gap-0.5">
                <Text className="font-sans-semibold text-base text-foreground">
                  Start a checklist
                </Text>
                <Text className="font-sans text-sm text-foreground-muted">
                  Pre-trip, fuel stop and more
                </Text>
              </View>
            </Pressable>
          )}

          <View className="mt-5 flex-row items-center justify-between">
            <Text className="font-sans-semibold text-lg text-foreground">
              {filtering ? `Results (${feed.length})` : 'Recent activity'}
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
                {filtering ? 'No matches' : 'No activity yet'}
              </Text>
              <Text className="text-center font-sans text-sm text-foreground-muted">
                {filtering
                  ? 'Try a different search term or filter.'
                  : 'Log your first fill-up, expense or service.'}
              </Text>
            </View>
          )}
        </View>
      </ScrollView>
    </SafeAreaView>
  );
}