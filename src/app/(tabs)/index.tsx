import Ionicons from '@expo/vector-icons/Ionicons';
import { useFocusEffect, useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useCallback, useEffect, useState, type ReactNode } from 'react';
import {
  Alert,
  Platform,
  Pressable,
  ScrollView,
  Text,
  View,
} from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';

import { EmptyScreen } from '@/components/empty-screen';
import {
  itemDate,
  itemDateTime,
  RecordTimeline,
  type TimelineItem,
} from '@/components/record-timeline';
import { SearchPanel } from '@/components/search-panel';
import { ScreenHeader } from '@/components/screen-header';
import { useAppSettings, useAppTheme } from '@/context/settings';
import {
  deleteChecklistRun,
  getChecklistRuns,
  isChecklistComplete,
  type ChecklistRun,
} from '@/db/checklists';
import { deleteExpense, getExpenses, type Expense } from '@/db/expenses';
import { deleteFuelLog, getFuelLogs, type FuelLog } from '@/db/fuelLogs';
import {
  deleteMaintenance,
  getMaintenanceRecords,
  type MaintenanceRecord,
} from '@/db/maintenance';
import {
  completeReminder,
  deleteReminder,
  getActiveReminders,
  type Reminder,
} from '@/db/reminders';
import {
  getLastVehicleId,
  setLastVehicleId,
  type OdometerUnit,
} from '@/db/settings';
import {
  displayName,
  getVehicles,
  isEquipmentVehicleType,
  type Vehicle,
} from '@/db/vehicles';
import { getActiveLocaleTag } from '@/i18n/formatting';
import {
  useAppTranslation,
  type AppTranslation,
} from '@/i18n/useAppTranslation';
import {
  formatEfficiency,
  formatKm,
  formatMoney,
  ltrIsolate,
  odometerUnitSuffix,
} from '@/utils/format';
import {
  matchesTimelineItem,
  oneYearAgoISO,
  rangeBounds,
  toISODateLocal,
  type RangeKey,
} from '@/utils/record-filter';

const DAY_MS = 24 * 60 * 60 * 1000;

/** Distance (in the vehicle's own unit) at which a reminder counts as "soon". */
const SOON_DISTANCE: Record<OdometerUnit, number> = {
  km: 1000,
  mi: 600,
  hours: 50,
};

/** Health chip severity: ok = on track, soon = due shortly, overdue = past due. */
type Tone = 'ok' | 'soon' | 'overdue' | 'muted';

function toneColor(
  tone: Tone,
  palette: ReturnType<typeof useAppTheme>['palette'],
): string {
  switch (tone) {
    case 'ok':
      return palette.live;
    case 'soon':
      return palette.amber;
    case 'overdue':
      return palette.danger;
    case 'muted':
      return palette.foregroundMuted;
  }
}

/** Chronological L/100km per valid fill-up pair; empty when uncomputable. */
function efficiencySeries(logs: FuelLog[]): number[] {
  const sorted = [...logs].sort((a, b) =>
    a.date === b.date ? a.id - b.id : a.date.localeCompare(b.date),
  );
  const series: number[] = [];
  let prev: FuelLog | null = null;
  for (const log of sorted) {
    if (log.liters > 0) {
      if (
        log.odometer != null &&
        prev?.odometer != null &&
        log.odometer > prev.odometer
      ) {
        const km = log.odometer - prev.odometer;
        series.push(Math.round((log.liters * 100 * 10) / km) / 10);
      }
      prev = log;
    }
  }
  return series;
}

function lastEfficiency(series: number[]): number | null {
  return series.length > 0 ? series[series.length - 1] : null;
}

function averageEfficiency(series: number[]): number | null {
  if (series.length === 0) {
    return null;
  }
  return series.reduce((sum, value) => sum + value, 0) / series.length;
}

function addDaysISO(date: string, days: number): string {
  const d = new Date(`${date}T00:00:00`);
  d.setDate(d.getDate() + days);
  const month = String(d.getMonth() + 1).padStart(2, '0');
  const day = String(d.getDate()).padStart(2, '0');
  return `${d.getFullYear()}-${month}-${day}`;
}

type RefuelProjection = {
  date: string;
  odometer: number | null;
  fromOdometer: number | null;
  cycleDistance: number | null;
};

/**
 * Projects the next refueling from the fill-up history: average cycle in
 * days and average distance per fill. Returns null with fewer than 2 logs.
 */
function nextRefuel(logs: FuelLog[]): RefuelProjection | null {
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
      (new Date(sorted[i].date).getTime() -
        new Date(sorted[i - 1].date).getTime()) /
      DAY_MS;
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
  const cycleDistance = kmCount > 0 ? kmSum / kmCount : null;
  return {
    date: addDaysISO(last.date, Math.round(daySum / dayCount)),
    odometer:
      cycleDistance != null && last.odometer != null
        ? Math.round(last.odometer + cycleDistance)
        : null,
    fromOdometer: sorted[sorted.length - 2].odometer,
    cycleDistance,
  };
}

function isReminderOverdue(
  reminder: Reminder,
  odometer: number | null,
): boolean {
  if (reminder.status === 'overdue') {
    return true;
  }
  if (reminder.status === 'done') {
    return false;
  }
  const today = toISODateLocal(new Date());
  if (reminder.dueDate != null && reminder.dueDate < today) {
    return true;
  }
  if (
    reminder.dueOdometer != null &&
    odometer != null &&
    odometer >= reminder.dueOdometer
  ) {
    return true;
  }
  return false;
}

/** Health severity for a reminder: past due, due within 30 days / near distance, else on track. */
function reminderTone(
  reminder: Reminder,
  odometer: number | null,
  unit?: OdometerUnit,
): Tone {
  if (isReminderOverdue(reminder, odometer)) {
    return 'overdue';
  }
  if (reminder.dueDate) {
    const days =
      (new Date(`${reminder.dueDate}T00:00:00`).getTime() -
        new Date(`${toISODateLocal(new Date())}T00:00:00`).getTime()) /
      DAY_MS;
    if (days <= 30) {
      return 'soon';
    }
  }
  if (reminder.dueOdometer != null && odometer != null) {
    if (reminder.dueOdometer - odometer <= SOON_DISTANCE[unit ?? 'km']) {
      return 'soon';
    }
  }
  return 'ok';
}

function toneIcon(tone: Tone): keyof typeof Ionicons.glyphMap {
  switch (tone) {
    case 'overdue':
      return 'alert-circle';
    case 'soon':
      return 'time';
    case 'ok':
      return 'checkmark-circle';
    case 'muted':
      return 'time';
  }
}

function daysBetweenToday(iso: string): number {
  return Math.round(
    (new Date(`${iso}T00:00:00`).getTime() -
      new Date(`${toISODateLocal(new Date())}T00:00:00`).getTime()) /
      DAY_MS,
  );
}

function deleteLabel(item: TimelineItem, t: AppTranslation['t']): string {
  switch (item.kind) {
    case 'fuel':
      return t('maintenance.recordTypes.fuel');
    case 'expense':
      return t('maintenance.recordTypes.expense');
    case 'service':
      return t('maintenance.recordTypes.service');
    case 'checklist':
      return t('maintenance.recordTypes.checklist');
  }
}

/** Localized short day label, e.g. "Sep 16". Falls back to the raw ISO date. */
function shortDayLabel(iso: string): string {
  try {
    return new Intl.DateTimeFormat(getActiveLocaleTag(), {
      month: 'short',
      day: 'numeric',
    }).format(new Date(`${iso}T00:00:00`));
  } catch {
    return iso;
  }
}

// ---------- Shared layout pieces ----------

function SectionHead({ title, action }: { title: string; action?: ReactNode }) {
  return (
    <View className="mb-3 flex-row items-center justify-between gap-3">
      <Text
        className="flex-1 font-sans-semibold text-lg text-foreground"
        numberOfLines={1}
      >
        {title}
      </Text>
      {action}
    </View>
  );
}

function ViewAllLink({
  label,
  onPress,
}: {
  label: string;
  onPress: () => void;
}) {
  return (
    <Pressable
      accessibilityRole="button"
      accessibilityLabel={label}
      onPress={onPress}
      hitSlop={8}
      className="active:opacity-70"
    >
      <Text className="font-sans-semibold text-sm text-brand">{label}</Text>
    </Pressable>
  );
}

/**
 * Circular gauge badge. Deliberately view-only (no SVG) so it renders
 * identically on web and native; the numeric label inside carries the value.
 */
function Ring({
  size,
  stroke,
  color,
  children,
}: {
  size: number;
  stroke: number;
  color: string;
  children?: ReactNode;
}) {
  return (
    <View
      className="items-center justify-center rounded-full"
      style={{
        width: size,
        height: size,
        borderWidth: stroke,
        borderColor: color,
      }}
    >
      {children}
    </View>
  );
}

type HealthChipProps = {
  tone: Tone;
  title: string;
  sub: string | null;
  onPress: () => void;
  onDelete?: () => void;
  deleteAccessibilityLabel?: string;
  footer?: ReactNode;
};

function HealthChip({
  tone,
  title,
  sub,
  onPress,
  onDelete,
  deleteAccessibilityLabel,
  footer,
}: HealthChipProps) {
  const { palette } = useAppTheme();
  const color = toneColor(tone, palette);
  return (
    <Pressable
      accessibilityRole="button"
      accessibilityLabel={title}
      onPress={onPress}
      style={{ width: 132, height: footer ? 172 : 132 }}
      className={`justify-between rounded-2xl border p-2.5 active:opacity-80 ${
        tone === 'overdue'
          ? 'border-danger/50 bg-card'
          : 'border-border bg-card'
      }`}
    >
      <View className="flex-row items-start justify-between">
        <View
          className="h-7 w-7 items-center justify-center rounded-lg"
          style={{ backgroundColor: `${color}1F` }}
        >
          <Ionicons name={toneIcon(tone)} size={14} color={color} />
        </View>
        {onDelete ? (
          <Pressable
            accessibilityRole="button"
            accessibilityLabel={deleteAccessibilityLabel}
            onPress={onDelete}
            hitSlop={8}
            className="h-6 w-6 items-center justify-center rounded-full bg-background-elevated active:opacity-70"
          >
            <Ionicons name="close" size={12} color={palette.foregroundMuted} />
          </Pressable>
        ) : null}
      </View>
      <View className="gap-0.5">
        <Text
          className="font-sans-semibold text-[13px] text-foreground"
          numberOfLines={2}
        >
          {title}
        </Text>
        {sub ? (
          <Text
            className="font-mono text-[10px]"
            style={{ color }}
            numberOfLines={1}
          >
            {sub}
          </Text>
        ) : null}
      </View>
      {footer}
    </Pressable>
  );
}

type StatCardProps = {
  label: string;
  value: string;
  valueColor: string;
  note: string;
  trend: {
    percent: number;
    up: boolean;
    color: string;
    context: string;
  } | null;
};

function StatCard({ label, value, valueColor, note, trend }: StatCardProps) {
  return (
    <View className="flex-1 rounded-2xl border border-border bg-card p-3.5">
      <Text
        className="font-sans-medium text-xs text-foreground-muted"
        numberOfLines={1}
      >
        {label}
      </Text>
      <Text
        className="mt-1.5 font-mono-semibold text-xl"
        style={{ color: valueColor }}
        numberOfLines={1}
      >
        {value}
      </Text>
      {trend ? (
        <View className="mt-2 flex-row items-center gap-1">
          <Ionicons
            name={trend.up ? 'arrow-up' : 'arrow-down'}
            size={12}
            color={trend.color}
          />
          <Text
            className="font-sans-semibold text-xs"
            style={{ color: trend.color }}
          >
            {Math.abs(Math.round(trend.percent))}%
          </Text>
          <Text
            className="flex-1 font-sans text-[11px] text-foreground-muted"
            numberOfLines={1}
          >
            {trend.context}
          </Text>
        </View>
      ) : (
        <Text
          className="mt-2 font-sans text-[11px] text-foreground-muted"
          numberOfLines={1}
        >
          {note}
        </Text>
      )}
    </View>
  );
}

export default function GarageScreen() {
  const { palette } = useAppTheme();
  const { t, isRTL } = useAppTranslation();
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
  const [typeFilter, setTypeFilter] = useState<'all' | TimelineItem['kind']>(
    'all',
  );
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
    const label = deleteLabel(item, t);
    Alert.alert(
      t('common.dialog.deleteRecordTitle'),
      t('common.dialog.deleteRecordMessage', { type: label }),
      [
        { text: t('common.cancel'), style: 'cancel' },
        {
          text: t('common.delete'),
          style: 'destructive',
          onPress: async () => {
            if (item.kind === 'fuel') {
              setFuelLogs((prev) => prev.filter((l) => l.id !== item.log.id));
              await deleteFuelLog(db, item.log.id);
            } else if (item.kind === 'expense') {
              setExpenses((prev) =>
                prev.filter((e) => e.id !== item.expense.id),
              );
              await deleteExpense(db, item.expense.id);
            } else if (item.kind === 'service') {
              setServiceRecords((prev) =>
                prev.filter((r) => r.id !== item.record.id),
              );
              await deleteMaintenance(db, item.record.id);
            } else {
              setChecklistRuns((prev) =>
                prev.filter((r) => r.id !== item.run.id),
              );
              await deleteChecklistRun(db, item.run.id);
            }
            await reload();
          },
        },
      ],
    );
  }

  function requestDeleteReminder(reminder: Reminder) {
    Alert.alert(
      t('common.dialog.deleteReminderTitle'),
      t('common.dialog.deleteReminderMessage', { title: reminder.title }),
      [
        { text: t('common.cancel'), style: 'cancel' },
        {
          text: t('common.delete'),
          style: 'destructive',
          onPress: async () => {
            await deleteReminder(db, reminder.id);
            await reload();
          },
        },
      ],
    );
  }

  function openView(item: TimelineItem) {
    const id =
      item.kind === 'fuel'
        ? item.log.id
        : item.kind === 'expense'
          ? item.expense.id
          : item.kind === 'service'
            ? item.record.id
            : item.run.id;
    router.push({
      pathname: '/log-view',
      params: { kind: item.kind, id: String(id) },
    });
  }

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
    } else if (item.kind === 'service') {
      router.push({
        pathname: '/maintenance-form',
        params: { id: String(item.record.id) },
      });
    } else {
      router.push('/checklists');
    }
  }

  if (vehicles.length === 0) {
    return (
      <SafeAreaView edges={['top']} className="flex-1 bg-background">
        <EmptyScreen
          title={t('vehicles.garage')}
          description={t('vehicles.emptyGarageTitle')}
        />
        <Pressable
          accessibilityRole="button"
          onPress={() => router.push('/vehicle-form')}
          className="mx-4 mb-6 items-center rounded-2xl bg-brand py-3.5 active:opacity-90"
        >
          <Text className="font-sans-semibold text-base text-on-brand">
            {t('vehicles.addCar')}
          </Text>
        </Pressable>
      </SafeAreaView>
    );
  }

  const unit = vehicle?.odometerUnit;
  const odometer = vehicle?.odometer ?? null;
  const hourMeterVehicle =
    unit === 'hours' || isEquipmentVehicleType(vehicle?.vehicleType);

  const now = new Date();
  const monthPrefix = `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}`;
  const prevMonthDate = new Date(now.getFullYear(), now.getMonth() - 1, 1);
  const prevMonthPrefix = `${prevMonthDate.getFullYear()}-${String(
    prevMonthDate.getMonth() + 1,
  ).padStart(2, '0')}`;
  const spendInMonth = (prefix: string) =>
    fuelLogs
      .filter((l) => l.date.startsWith(prefix))
      .reduce((sum, l) => sum + l.cost, 0) +
    expenses
      .filter((e) => e.date.startsWith(prefix))
      .reduce((sum, e) => sum + e.amount, 0);
  const monthSpend = spendInMonth(monthPrefix);
  const prevMonthSpend = spendInMonth(prevMonthPrefix);

  const efficiencyValues = efficiencySeries(fuelLogs);
  const avgEfficiency = averageEfficiency(efficiencyValues);

  const refuel = nextRefuel(fuelLogs);
  const refuelProgress =
    refuel?.cycleDistance != null &&
    refuel.cycleDistance > 0 &&
    refuel.fromOdometer != null
      ? Math.max(
          0,
          Math.min(
            1,
            ((odometer ?? refuel.fromOdometer) - refuel.fromOdometer) /
              refuel.cycleDistance,
          ),
        )
      : null;
  const refuelRemaining =
    refuel?.odometer != null && odometer != null
      ? Math.max(0, refuel.odometer - odometer)
      : null;
  const refuelDays = refuel != null ? daysBetweenToday(refuel.date) : null;

  const pendingRuns = checklistRuns.filter((run) => !isChecklistComplete(run));
  const activeRun = pendingRuns[0] ?? null;
  const runDone = activeRun?.items.filter((i) => i.checked).length ?? 0;
  const runTotal = activeRun?.items.length ?? 0;
  const runProgress = runTotal > 0 ? runDone / runTotal : 0;

  const allItems: TimelineItem[] = [
    ...fuelLogs.map((log) => ({ kind: 'fuel' as const, log })),
    ...expenses.map((expense) => ({ kind: 'expense' as const, expense })),
    ...serviceRecords.map((record) => ({ kind: 'service' as const, record })),
    ...checklistRuns
      .filter((run) => isChecklistComplete(run))
      .map((run) => ({ kind: 'checklist' as const, run })),
  ].sort((a, b) => itemDateTime(b).localeCompare(itemDateTime(a)));

  const searching = query.trim() !== '';
  const filtering = searching || typeFilter !== 'all' || range !== 'all';
  const bounds = rangeBounds(range, customStart.trim(), customEnd.trim());
  const rangedItems =
    bounds == null
      ? allItems
      : allItems.filter(
          (item) =>
            itemDate(item) >= bounds.from && itemDate(item) <= bounds.to,
        );
  const typeFiltered =
    typeFilter === 'all'
      ? rangedItems
      : rangedItems.filter((item) => item.kind === typeFilter);
  const feed = searching
    ? typeFiltered
        .filter((item) => matchesTimelineItem(item, query))
        .slice(0, 30)
    : typeFiltered.slice(0, 6);
  const feedFuelLogs = feed.flatMap((item) =>
    item.kind === 'fuel' ? [item.log] : [],
  );
  const feedExpenses = feed.flatMap((item) =>
    item.kind === 'expense' ? [item.expense] : [],
  );
  const efficiency = filtering
    ? lastEfficiency(efficiencySeries(feedFuelLogs))
    : lastEfficiency(efficiencyValues);
  const spend = filtering
    ? feedFuelLogs.reduce((sum, l) => sum + l.cost, 0) +
      feedExpenses.reduce((sum, e) => sum + e.amount, 0)
    : monthSpend;
  const typeCounts = {
    fuel: allItems.filter((item) => item.kind === 'fuel').length,
    expense: allItems.filter((item) => item.kind === 'expense').length,
    service: allItems.filter((item) => item.kind === 'service').length,
  };

  const activityGroups: { date: string; items: TimelineItem[] }[] = [];
  for (const item of feed) {
    const date = itemDate(item);
    const last = activityGroups[activityGroups.length - 1];
    if (last && last.date === date) {
      last.items.push(item);
    } else {
      activityGroups.push({ date, items: [item] });
    }
  }

  const overdueCount = reminders.filter((r) =>
    isReminderOverdue(r, odometer),
  ).length;
  const soonCount = reminders.filter(
    (r) =>
      !isReminderOverdue(r, odometer) &&
      reminderTone(r, odometer, unit) === 'soon',
  ).length;
  const healthStatus: { tone: Tone; label: string } =
    overdueCount > 0
      ? {
          tone: 'overdue',
          label: t('vehicles.dashboard.overdueCount', { count: overdueCount }),
        }
      : soonCount > 0
        ? {
            tone: 'soon',
            label: t('vehicles.dashboard.dueSoon', { count: soonCount }),
          }
        : { tone: 'ok', label: t('vehicles.dashboard.allNormal') };
  const statusColor = toneColor(healthStatus.tone, palette);

  const spendTrend =
    !filtering && prevMonthSpend > 0
      ? {
          percent: ((spend - prevMonthSpend) / prevMonthSpend) * 100,
          up: spend > prevMonthSpend,
          color: spend > prevMonthSpend ? palette.danger : palette.live,
          context: t('vehicles.dashboard.vsLastMonth'),
        }
      : null;
  // Efficiency is stored as L/100km, so below average is the better result.
  const efficiencyTrend =
    !filtering &&
    efficiency != null &&
    avgEfficiency != null &&
    avgEfficiency > 0
      ? {
          percent: ((efficiency - avgEfficiency) / avgEfficiency) * 100,
          up: efficiency > avgEfficiency,
          color: efficiency > avgEfficiency ? palette.amber : palette.live,
          context: t('vehicles.dashboard.vsAvg'),
        }
      : null;

  const odometerValue = (odometer ?? 0).toLocaleString(getActiveLocaleTag(), {
    maximumFractionDigits: 1,
  });

  return (
    <SafeAreaView edges={['top']} className="flex-1 bg-background">
      <ScrollView contentContainerClassName="pb-16">
        <View className="px-4">
          <ScreenHeader
            title={t('common.appName')}
            vehicles={vehicles}
            selectedId={selectedId}
            onSelectVehicle={handleSelectVehicle}
            actions={
              <>
                <Pressable
                  accessibilityRole="button"
                  accessibilityLabel={
                    searchOpen
                      ? t('common.search.closeSearch')
                      : t('common.search.searchRecords')
                  }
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
                {/* Income shortcut: dashboard tab only. */}
                <Pressable
                  accessibilityRole="button"
                  accessibilityLabel={t('maintenance.income.title')}
                  onPress={() =>
                    router.push({
                      pathname: '/incomes',
                      params:
                        selectedId != null
                          ? { vehicleId: String(selectedId) }
                          : undefined,
                    })
                  }
                  hitSlop={8}
                  className="h-10 w-10 items-center justify-center rounded-full bg-background-elevated active:opacity-70"
                >
                  <Ionicons name="cash" size={20} color={palette.foreground} />
                </Pressable>
              </>
            }
          />

          {searchOpen ? (
            <SearchPanel
              query={query}
              onQuery={setQuery}
              typeOptions={[
                {
                  key: 'all',
                  label: t('maintenance.reports.filterAll', {
                    count: allItems.length,
                  }),
                },
                {
                  key: 'fuel',
                  label: t('maintenance.reports.filterFuel', {
                    count: typeCounts.fuel,
                  }),
                },
                {
                  key: 'expense',
                  label: t('maintenance.reports.filterExpense', {
                    count: typeCounts.expense,
                  }),
                },
                {
                  key: 'service',
                  label: t('maintenance.reports.filterService', {
                    count: typeCounts.service,
                  }),
                },
              ]}
              typeFilter={typeFilter}
              onTypeFilter={(key) => setTypeFilter(key as typeof typeFilter)}
              range={range}
              onRange={setRange}
              customStart={customStart}
              onCustomStart={setCustomStart}
              customEnd={customEnd}
              onCustomEnd={setCustomEnd}
              totalText={t('maintenance.reports.showing', {
                shown: feed.length,
                total: typeFiltered.length,
              })}
            />
          ) : null}

          {/* Hero: vehicle identity, odometer and the fuel/usage projection */}
          <View className="rounded-3xl border border-border bg-card p-4">
            <View className="flex-row items-start justify-between gap-3">
              <Text
                className="flex-1 font-sans-medium text-sm text-foreground-muted"
                numberOfLines={1}
              >
                {vehicle
                  ? `${displayName(vehicle)}${vehicle.year != null ? ` · ${vehicle.year}` : ''}`
                  : t('vehicles.vehicleFallback')}
              </Text>
              <View
                className="flex-row items-center gap-1.5 rounded-full px-2.5 py-1"
                style={{ backgroundColor: `${statusColor}1F` }}
              >
                <View
                  className="h-1.5 w-1.5 rounded-full"
                  style={{ backgroundColor: statusColor }}
                />
                <Text
                  className="font-sans-semibold text-[11px]"
                  style={{ color: statusColor }}
                  numberOfLines={1}
                >
                  {healthStatus.label}
                </Text>
              </View>
            </View>

            <Text className="mt-4 font-sans-semibold text-[11px] uppercase tracking-wider text-foreground-muted">
              {t('vehicles.dashboard.odometer')}
            </Text>
            <Text className="mt-1 font-mono-bold text-4xl text-foreground">
              {odometerValue}
              <Text className="font-sans-medium text-sm text-foreground-muted">
                {` ${odometerUnitSuffix(unit)}`}
              </Text>
            </Text>

            <View className="mt-4 flex-row items-center gap-3 rounded-2xl bg-background-elevated p-3.5">
              {refuelProgress != null ? (
                <Ring size={46} stroke={4} color={palette.amber}>
                  <Text
                    className="font-mono-bold text-[10px]"
                    style={{ color: palette.amber }}
                  >
                    {`${Math.round((1 - refuelProgress) * 100)}%`}
                  </Text>
                </Ring>
              ) : (
                <View
                  className="h-[46px] w-[46px] items-center justify-center rounded-full"
                  style={{ backgroundColor: `${palette.amber}1F` }}
                >
                  <Ionicons
                    name={hourMeterVehicle ? 'time' : 'water'}
                    size={18}
                    color={palette.amber}
                  />
                </View>
              )}
              <View className="flex-1">
                <Text
                  className="font-sans-semibold text-[15px] text-foreground"
                  numberOfLines={2}
                >
                  {refuel == null
                    ? t('vehicles.dashboard.firstFillUp')
                    : refuelRemaining != null
                      ? `${formatKm(refuelRemaining, unit)} ${t('vehicles.dashboard.toNextFill')}`
                      : refuelDays != null && refuelDays > 0
                        ? t('vehicles.dashboard.inDays', { count: refuelDays })
                        : t('vehicles.dashboard.firstFillUp')}
                </Text>
                <Text
                  className="mt-0.5 font-sans text-[11px] text-foreground-muted"
                  numberOfLines={1}
                >
                  {refuel != null
                    ? ltrIsolate(
                        `${t('vehicles.dashboard.refuelBy', { date: refuel.date })}${
                          refuel.odometer != null
                            ? ` · ${formatKm(refuel.odometer, unit)}`
                            : ''
                        }`,
                      )
                    : t('maintenance.reports.logFirstRecord')}
                </Text>
              </View>
              <Pressable
                accessibilityRole="button"
                accessibilityLabel={
                  hourMeterVehicle
                    ? t('common.meter.logHours')
                    : t('vehicles.dashboard.logFuel')
                }
                onPress={() =>
                  router.push({
                    pathname: hourMeterVehicle
                      ? '/reading-form'
                      : '/fuel-log-form',
                    params: {
                      vehicleId:
                        selectedId != null ? String(selectedId) : undefined,
                    },
                  })
                }
                className="rounded-xl bg-brand px-3 py-2.5 active:opacity-90"
              >
                <Text
                  className="font-sans-semibold text-xs text-on-brand"
                  numberOfLines={1}
                >
                  {hourMeterVehicle
                    ? t('common.meter.logHours')
                    : t('vehicles.dashboard.logFuel')}
                </Text>
              </Pressable>
            </View>
          </View>

          {/* Vehicle health: hour meter and active reminders as status chips */}
          <View className="mt-6">
            <SectionHead
              title={t('vehicles.dashboard.vehicleHealth')}
              action={
                <ViewAllLink
                  label={t('vehicles.dashboard.viewAll')}
                  onPress={() => router.push('/maintenance/reminders')}
                />
              }
            />
            <ScrollView
              horizontal
              showsHorizontalScrollIndicator={false}
              contentContainerStyle={{
                gap: 10,
                // Trailing gutter so the last chip is not flush to the edge;
                // it has to sit on the trailing side in both directions.
                paddingRight: isRTL ? 0 : 4,
                paddingLeft: isRTL ? 4 : 0,
              }}
            >
              {hourMeterVehicle ? (
                <HealthChip
                  tone="muted"
                  title={t('common.meter.logHours')}
                  sub={formatKm(odometer ?? 0, 'hours')}
                  onPress={() =>
                    router.push({
                      pathname: '/reading-form',
                      params: {
                        vehicleId:
                          selectedId != null ? String(selectedId) : undefined,
                      },
                    })
                  }
                />
              ) : null}
              {reminders.slice(0, 6).map((reminder) => {
                const tone = reminderTone(reminder, odometer, unit);
                const due =
                  reminder.dueDate != null
                    ? reminder.dueDate +
                      (reminder.time ? ` ${reminder.time}` : '')
                    : reminder.dueOdometer != null
                      ? formatKm(reminder.dueOdometer, unit)
                      : null;
                return (
                  <HealthChip
                    key={reminder.id}
                    tone={tone}
                    title={reminder.title}
                    sub={
                      due == null
                        ? null
                        : tone === 'overdue'
                          ? t('vehicles.dashboard.overdue', { due })
                          : due
                    }
                    onPress={() =>
                      router.push({
                        pathname:
                          reminder.kind === 'expense'
                            ? '/expense-form'
                            : '/maintenance-form',
                        params: {
                          vehicleId: String(reminder.vehicleId),
                          reminderId: String(reminder.id),
                        },
                      })
                    }
                    onDelete={() => requestDeleteReminder(reminder)}
                    deleteAccessibilityLabel={t(
                      'common.dialog.deleteReminderTitle',
                    )}
                    footer={
                      tone === 'overdue' ? (
                        <Pressable
                          accessibilityRole="button"
                          accessibilityLabel={t(
                            'maintenance.reports.markDoneTitle',
                            {
                              title: reminder.title,
                            },
                          )}
                          onPress={async () => {
                            await completeReminder(db, reminder.id, {
                              odometer,
                            });
                            await reload();
                          }}
                          className="flex-row items-center justify-center gap-1 rounded-full bg-brand py-2 active:opacity-90"
                        >
                          <Ionicons
                            name="checkmark"
                            size={13}
                            color={palette.onBrand}
                          />
                          <Text
                            className="font-sans-semibold text-[11px] text-on-brand"
                            numberOfLines={1}
                          >
                            {t('vehicles.dashboard.markAsDone')}
                          </Text>
                        </Pressable>
                      ) : null
                    }
                  />
                );
              })}
            </ScrollView>
          </View>

          {/* This month: spend and efficiency with trends, plus the reports entry */}
          <View className="mt-6">
            <SectionHead
              title={t('maintenance.reports.thisMonth')}
              action={
                <Pressable
                  accessibilityRole="button"
                  accessibilityLabel={t('common.tabs.reports')}
                  onPress={() => router.push('/reports')}
                  className="flex-row items-center gap-1.5 rounded-full border border-border bg-card px-3 py-2 active:opacity-80"
                >
                  <Ionicons
                    name="bar-chart"
                    size={14}
                    color={palette.foregroundMuted}
                  />
                  <Text className="font-sans-semibold text-xs text-foreground-muted">
                    {t('common.tabs.reports')}
                  </Text>
                </Pressable>
              }
            />
            <View className="flex-row gap-3">
              <StatCard
                label={t('vehicles.dashboard.spend')}
                value={formatMoney(spend)}
                valueColor={palette.amber}
                note={
                  filtering
                    ? t('vehicles.dashboard.filtered')
                    : t('vehicles.dashboard.thisMonth')
                }
                trend={spendTrend}
              />
              <StatCard
                label={t('vehicles.dashboard.efficiency')}
                value={efficiency != null ? formatEfficiency(efficiency) : '—'}
                valueColor={palette.teal}
                note={
                  filtering
                    ? t('vehicles.dashboard.filtered')
                    : t('vehicles.dashboard.lastTank')
                }
                trend={efficiencyTrend}
              />
            </View>
          </View>

          {/* Checklist: progress of the newest unfinished run */}
          <View className="mt-6">
            <SectionHead
              title={
                pendingRuns.length > 0
                  ? t('vehicles.dashboard.checklists', {
                      count: pendingRuns.length,
                    })
                  : t('maintenance.checklists.title')
              }
              action={
                <ViewAllLink
                  label={t('vehicles.dashboard.viewAll')}
                  onPress={() => router.push('/checklists')}
                />
              }
            />
            {activeRun != null ? (
              <Pressable
                accessibilityRole="button"
                onPress={() => router.push('/checklists')}
                className="rounded-2xl border border-border bg-card p-4 active:opacity-80"
              >
                <View className="flex-row items-center gap-3">
                  <Ring size={40} stroke={4} color={palette.brand}>
                    <Ionicons name="checkbox" size={15} color={palette.brand} />
                  </Ring>
                  <View className="flex-1 gap-0.5">
                    <Text
                      className="font-sans-semibold text-[15px] text-foreground"
                      numberOfLines={1}
                    >
                      {activeRun.templateName ??
                        t('maintenance.timeline.checklist')}
                    </Text>
                    <Text
                      className="font-sans text-xs text-foreground-muted"
                      numberOfLines={1}
                    >
                      {t('maintenance.checklists.runProgress', {
                        done: runDone,
                        total: runTotal,
                      })}
                    </Text>
                  </View>
                  <Text
                    className="font-sans-bold text-sm"
                    style={{ color: palette.brand }}
                  >
                    {`${Math.round(runProgress * 100)}%`}
                  </Text>
                </View>
                {runTotal <= 12 ? (
                  <View className="mt-3 flex-row gap-1.5">
                    {activeRun.items.map((item) => (
                      <View
                        key={item.id}
                        className="h-1.5 flex-1 rounded-full"
                        style={{
                          backgroundColor: item.checked
                            ? palette.brand
                            : palette.backgroundElevated,
                        }}
                      />
                    ))}
                  </View>
                ) : (
                  <View className="mt-3 h-1.5 overflow-hidden rounded-full bg-background-elevated">
                    <View
                      className="h-full rounded-full bg-brand"
                      style={{ width: `${Math.max(runProgress * 100, 2)}%` }}
                    />
                  </View>
                )}
              </Pressable>
            ) : (
              <Pressable
                accessibilityRole="button"
                onPress={() => router.push('/checklist-form')}
                className="flex-row items-center gap-3 rounded-2xl border border-dashed border-border bg-card p-4 active:opacity-80"
              >
                <View className="h-11 w-11 items-center justify-center rounded-full bg-brand/15">
                  <Ionicons
                    name="checkbox-outline"
                    size={20}
                    color={palette.brand}
                  />
                </View>
                <View className="flex-1 gap-0.5">
                  <Text className="font-sans-semibold text-base text-foreground">
                    {t('vehicles.dashboard.startChecklist')}
                  </Text>
                  <Text className="font-sans text-sm text-foreground-muted">
                    {t('vehicles.dashboard.checklistHint')}
                  </Text>
                </View>
              </Pressable>
            )}
          </View>

          {/* Recent activity: records grouped by day */}
          <View className="mt-6">
            <SectionHead
              title={
                filtering
                  ? t('vehicles.dashboard.results', { count: feed.length })
                  : t('vehicles.dashboard.recentActivity')
              }
              action={
                <ViewAllLink
                  label={t('vehicles.dashboard.viewAll')}
                  onPress={() => router.push('/history')}
                />
              }
            />
            {feed.length > 0 ? (
              <View className="gap-4">
                {activityGroups.map((group) => {
                  const offset = daysBetweenToday(group.date);
                  const dayLabel =
                    offset === 0
                      ? t('vehicles.dashboard.today')
                      : offset === -1
                        ? t('vehicles.dashboard.yesterday')
                        : shortDayLabel(group.date);
                  return (
                    <View key={group.date} className="gap-1">
                      <Text className="font-sans-semibold text-[11px] text-foreground-muted">
                        {dayLabel}
                      </Text>
                      <RecordTimeline
                        items={group.items}
                        unit={unit}
                        onPress={openEdit}
                        onDelete={requestDelete}
                        onView={openView}
                      />
                    </View>
                  );
                })}
              </View>
            ) : (
              <View className="items-center gap-2 rounded-2xl border border-border bg-card px-8 py-12">
                <Ionicons
                  name="receipt-outline"
                  size={36}
                  color={palette.foregroundMuted}
                />
                <Text className="font-sans-semibold text-lg text-foreground">
                  {filtering
                    ? t('common.search.noMatches')
                    : t('vehicles.dashboard.noActivity')}
                </Text>
                <Text className="text-center font-sans text-sm text-foreground-muted">
                  {filtering
                    ? t('maintenance.reports.tryDifferentSearch')
                    : t('maintenance.reports.logFirstRecord')}
                </Text>
              </View>
            )}
          </View>
        </View>
      </ScrollView>
    </SafeAreaView>
  );
}
