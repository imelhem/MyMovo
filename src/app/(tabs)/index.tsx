import Ionicons from '@expo/vector-icons/Ionicons';
import { useFocusEffect, useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useCallback, useEffect, useState } from 'react';
import { Alert, Platform, Pressable, ScrollView, Text, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';

import { EmptyScreen } from '@/components/empty-screen';
import {
  itemDate,
  itemDateTime,
  RecordTimeline,
  type TimelineItem,
} from '@/components/record-timeline';
import { SearchPanel } from '@/components/search-panel';
import { VehicleDropdown } from '@/components/vehicle-dropdown';
import { useAppSettings, useAppTheme } from '@/context/settings';
import { deleteExpense, getExpenses, type Expense } from '@/db/expenses';
import { deleteFuelLog, getFuelLogs, type FuelLog } from '@/db/fuelLogs';
import {
  deleteChecklistRun,
  getChecklistRuns,
  isChecklistComplete,
  type ChecklistRun,
} from '@/db/checklists';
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

function addDaysISO(date: string, days: number): string {
  const d = new Date(`${date}T00:00:00`);
  d.setDate(d.getDate() + days);
  const month = String(d.getMonth() + 1).padStart(2, '0');
  const day = String(d.getDate()).padStart(2, '0');
  return `${d.getFullYear()}-${month}-${day}`;
}

/**
 * Projects the next refueling from the fill-up history: average cycle in
 * days and average distance per fill. Returns null with fewer than 2 logs.
 */
function nextRefuel(logs: FuelLog[]): { date: string; odometer: number | null } | null {
  const sorted = [...logs].sort((a, b) =>
    a.date === b.date ? a.id - b.id : a.date.localeCompare(b.date),
  );
  if (sorted.length < 2) {
    return null;
  }
  let daySum = 0;
  let dayCount = 0;
  let kmSum = 0;
  let kmCount = 0;
  for (let i = 1; i < sorted.length; i++) {
    const days =
      (new Date(sorted[i].date).getTime() - new Date(sorted[i - 1].date).getTime()) /
      (24 * 60 * 60 * 1000);
    if (days > 0) {
      daySum += days;
      dayCount += 1;
    }
    const a = sorted[i].odometer;
    const b = sorted[i - 1].odometer;
    if (a != null && b != null && a > b) {
      kmSum += a - b;
      kmCount += 1;
    }
  }
  if (dayCount === 0) {
    return null;
  }
  const last = sorted[sorted.length - 1];
  return {
    date: addDaysISO(last.date, Math.round(daySum / dayCount)),
    odometer:
      kmCount > 0 && last.odometer != null
        ? Math.round(last.odometer + kmSum / kmCount)
        : null,
  };
}

type RangeKey =
  | 'all'
  | 'currentMonth'
  | 'prevMonth'
  | 'last3'
  | 'last6'
  | 'lastYear'
  | 'currentYear'
  | 'custom';

function toISODateLocal(d: Date): string {
  const month = String(d.getMonth() + 1).padStart(2, '0');
  const day = String(d.getDate()).padStart(2, '0');
  return `${d.getFullYear()}-${month}-${day}`;
}

function oneYearAgoISO(): string {
  const d = new Date();
  d.setFullYear(d.getFullYear() - 1);
  return toISODateLocal(d);
}

function shiftMonths(year: number, month: number, offset: number): { year: number; month: number } {
  const d = new Date(year, month + offset, 1);
  return { year: d.getFullYear(), month: d.getMonth() };
}

/**
 * Inclusive [from, to] ISO bounds for a search time range, or null for
 * "all time" (or an incomplete custom range).
 */
function rangeBounds(
  range: RangeKey,
  customStart: string,
  customEnd: string,
): { from: string; to: string } | null {
  const today = new Date();
  const todayISO = toISODateLocal(today);
  switch (range) {
    case 'all':
      return null;
    case 'currentMonth':
      return {
        from: `${today.getFullYear()}-${String(today.getMonth() + 1).padStart(2, '0')}-01`,
        to: todayISO,
      };
    case 'prevMonth': {
      const { year, month } = shiftMonths(today.getFullYear(), today.getMonth(), -1);
      const prefix = `${year}-${String(month + 1).padStart(2, '0')}`;
      const lastDay = new Date(year, month + 1, 0).getDate();
      return { from: `${prefix}-01`, to: `${prefix}-${String(lastDay).padStart(2, '0')}` };
    }
    case 'last3':
    case 'last6': {
      const d = new Date(today);
      d.setDate(d.getDate() - (range === 'last3' ? 90 : 180));
      return { from: toISODateLocal(d), to: todayISO };
    }
    case 'lastYear': {
      const year = today.getFullYear() - 1;
      return { from: `${year}-01-01`, to: `${year}-12-31` };
    }
    case 'currentYear':
      return { from: `${today.getFullYear()}-01-01`, to: todayISO };
    case 'custom': {
      const valid =
        /^\d{4}-\d{2}-\d{2}$/.test(customStart) &&
        /^\d{4}-\d{2}-\d{2}$/.test(customEnd) &&
        customStart <= customEnd;
      return valid ? { from: customStart, to: customEnd } : null;
    }
  }
}

function deleteLabel(item: TimelineItem): string {  switch (item.kind) {
    case 'fuel':
      return 'fuel log';
    case 'expense':
      return 'expense';
    case 'service':
      return 'service record';
    case 'checklist':
      return 'checklist';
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
  } else if (item.kind === 'service') {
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
  } else {
    const run = item.run;
    parts.push(
      run.templateName,
      run.date,
      run.time,
      run.notes,
      ...run.items.map((i) => i.label),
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
  const [range, setRange] = useState<RangeKey>('all');
  const [customStart, setCustomStart] = useState(oneYearAgoISO);
  const [customEnd, setCustomEnd] = useState(() => toISODateLocal(new Date()));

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
        setSelectedId(
          last != null && list.some((v) => v.id === last)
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
    setChecklistRuns(runs);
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
            } else if (item.kind === 'service') {
              setServiceRecords((prev) => prev.filter((r) => r.id !== item.record.id));
              await deleteMaintenance(db, item.record.id);
            } else {
              setChecklistRuns((prev) => prev.filter((r) => r.id !== item.run.id));
              await deleteChecklistRun(db, item.run.id);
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

  const now = new Date();
  const monthPrefix = `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}`;
  const monthSpend =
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

  const refuel = nextRefuel(fuelLogs);

  const pendingRuns = checklistRuns.filter((run) => !isChecklistComplete(run));
  const completedRuns = checklistRuns.filter((run) => isChecklistComplete(run));

  const allItems: TimelineItem[] = [
    ...fuelLogs.map((log) => ({ kind: 'fuel' as const, log })),
    ...expenses.map((expense) => ({ kind: 'expense' as const, expense })),
    ...serviceRecords.map((record) => ({ kind: 'service' as const, record })),
    ...completedRuns.map((run) => ({ kind: 'checklist' as const, run })),
  ].sort((a, b) => itemDateTime(b).localeCompare(itemDateTime(a)));

  const searching = query.trim() !== '';
  const filtering = searching || typeFilter !== 'all' || range !== 'all';
  const bounds = rangeBounds(range, customStart.trim(), customEnd.trim());
  const rangedItems =
    bounds == null
      ? allItems
      : allItems.filter(
          (item) => itemDate(item) >= bounds.from && itemDate(item) <= bounds.to,
        );
  const typeFiltered =
    typeFilter === 'all' ? rangedItems : rangedItems.filter((item) => item.kind === typeFilter);
  const feed = searching
    ? typeFiltered.filter((item) => matchesQuery(item, query)).slice(0, 30)
    : typeFiltered.slice(0, 6);
  const feedFuelLogs = feed.flatMap((item) =>
    item.kind === 'fuel' ? [item.log] : [],
  );
  const feedExpenses = feed.flatMap((item) =>
    item.kind === 'expense' ? [item.expense] : [],
  );
  const efficiency = filtering
    ? computeEfficiency(feedFuelLogs)
    : computeEfficiency(fuelLogs);
  const spend = filtering
    ? feedFuelLogs.reduce((sum, l) => sum + l.cost, 0) +
      feedExpenses.reduce((sum, e) => sum + e.amount, 0)
    : monthSpend;
  const typeCounts = {
    fuel: allItems.filter((item) => item.kind === 'fuel').length,
    expense: allItems.filter((item) => item.kind === 'expense').length,
    service: allItems.filter((item) => item.kind === 'service').length,
  };

  function openView(item: TimelineItem) {
    const id =
      item.kind === 'fuel'
        ? item.log.id
        : item.kind === 'expense'
          ? item.expense.id
          : item.kind === 'service'
            ? item.record.id
            : item.run.id;
    router.push({ pathname: '/log-view', params: { kind: item.kind, id: String(id) } });
  }

  function openEdit(item: TimelineItem) {    if (item.kind === 'fuel') {
      router.push({
        pathname: '/fuel-log-form',
        params: { id: String(item.log.id) },
      });
    } else if (item.kind === 'expense') {
      router.push({
        pathname: '/expense-form',
        params: { id: String(item.expense.id) },
      });
    } else if (item.kind === 'service') {
      router.push({
        pathname: '/maintenance-form',
        params: { id: String(item.record.id) },
      });
    } else {
      router.push('/checklists');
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
                    setRange('all');
                    setCustomStart(oneYearAgoISO());
                    setCustomEnd(toISODateLocal(new Date()));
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
            <Text className="flex-1 font-sans-bold text-2xl text-foreground">
              Garage
            </Text>
            <VehicleDropdown
              vehicles={vehicles}
              selectedId={selectedId}
              onSelect={handleSelectVehicle}
              compact
            />
          </View>

          {searchOpen ? (
            <SearchPanel
              query={query}
              onQuery={setQuery}
              typeOptions={[
                { key: 'all', label: `All (${allItems.length})` },
                { key: 'fuel', label: `Fuel (${typeCounts.fuel})` },
                { key: 'expense', label: `Expense (${typeCounts.expense})` },
                { key: 'service', label: `Service (${typeCounts.service})` },
              ]}
              typeFilter={typeFilter}
              onTypeFilter={(key) => setTypeFilter(key as typeof typeFilter)}
              range={range}
              onRange={setRange}
              customStart={customStart}
              onCustomStart={setCustomStart}
              customEnd={customEnd}
              onCustomEnd={setCustomEnd}
              totalText={`Showing ${feed.length} of ${typeFiltered.length} records`}
            />
          ) : null}

          <View className="gap-3">
            {(refuel || reminders.length > 0) && (
              <View className="mt-1 flex-row items-center justify-between">
                <Text className="font-sans-semibold text-lg text-foreground">
                  Reminders
                </Text>
                <Pressable
                  accessibilityRole="button"
                  onPress={() => router.push('/maintenance/reminders')}
                  hitSlop={8}
                >
                  <Text className="font-sans-medium text-sm text-brand">
                    View all
                  </Text>
                </Pressable>
              </View>
            )}
            {refuel || reminders.length > 0 ? (
              <ScrollView
                horizontal
                showsHorizontalScrollIndicator={false}
                contentContainerStyle={{ gap: 12 }}
              >
                {refuel ? (
                  <Pressable
                    accessibilityRole="button"
                    accessibilityLabel="Log fuel now"
                    onPress={() =>
                      router.push({
                        pathname: '/log',
                        params: {
                          segment: 'fuel',
                          vehicleId: selectedId != null ? String(selectedId) : undefined,
                        },
                      })
                    }
                    style={{ width: 150, height: 150 }}
                    className="justify-between rounded-2xl border border-teal/40 bg-teal/10 p-3 active:opacity-80"
                  >
                    <View className="h-10 w-10 items-center justify-center rounded-full bg-teal/15">
                      <Ionicons name="water" size={18} color={palette.teal} />
                    </View>
                    <Text
                      className="font-sans-semibold text-sm text-foreground"
                      numberOfLines={2}
                    >
                      Next refueling
                    </Text>
                    <Text className="font-mono text-[11px] text-foreground-muted" numberOfLines={2}>
                      {refuel.date}
                      {refuel.odometer != null
                        ? ` · ${formatKm(refuel.odometer, vehicle?.odometerUnit)}`
                        : ''}
                    </Text>
                  </Pressable>
                ) : null}
                {reminders.slice(0, 6).map((reminder) => {
                  const due =
                    reminder.dueDate != null
                      ? reminder.dueDate + (reminder.time ? ` ${reminder.time}` : '')
                      : reminder.dueOdometer != null
                        ? formatKm(reminder.dueOdometer, vehicle?.odometerUnit)
                        : '';
                  return (
                    <Pressable
                      key={reminder.id}
                      accessibilityRole="button"
                      onPress={() =>
                        router.push({
                          pathname: '/reminder-form',
                          params: { id: String(reminder.id) },
                        })
                      }
                      style={{ width: 150, height: 150 }}
                      className="justify-between rounded-2xl border border-border bg-card p-3 active:opacity-80"
                    >
                      <View className="h-10 w-10 items-center justify-center rounded-full bg-amber/15">
                        <Ionicons name="notifications" size={18} color={palette.brand} />
                      </View>
                      <Text
                        className="font-sans-semibold text-sm text-foreground"
                        numberOfLines={2}
                      >
                        {reminder.title}
                      </Text>
                      {due !== '' ? (
                        <Text className="font-mono text-[11px] text-foreground-muted" numberOfLines={1}>
                          {due}
                        </Text>
                      ) : null}
                    </Pressable>
                  );
                })}
              </ScrollView>
            ) : null}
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
                {filtering ? 'filtered' : 'this month'}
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
                {filtering ? 'filtered' : 'last tank'}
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
              Checklists{pendingRuns.length > 0 ? ` (${pendingRuns.length})` : ''}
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

          {pendingRuns.length > 0 ? (
            <View className="mt-3 gap-2">
              {pendingRuns.slice(0, 3).map((run) => {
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
              onView={openView}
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