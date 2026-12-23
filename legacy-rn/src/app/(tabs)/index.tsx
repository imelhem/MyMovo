import { DashboardBanner } from '@/ads/dashboard-banner';
import { activitySpend } from '@/utils/activity-spend';
import { useFocusTask } from '@/hooks/useFocusTask';
import { LoadError } from '@/components/load-error';
import { useSession } from '@/context/session';
import { SafetyCheckPopup } from '@/components/safety-check-popup';
import MaterialCommunityIcons from '@expo/vector-icons/MaterialCommunityIcons';
import {
  loadAttention,
  attentionCounts,
  type AttentionItem,
} from '@/db/attention';
import {
  loadActivity,
  deleteActivity,
  activityEditRoute,
  activityViewRoute,
  ACTIVITY_KINDS,
} from '@/db/activity';
import Ionicons from '@expo/vector-icons/Ionicons';
import { useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useCallback, useState, type ReactNode } from 'react';
import {
  ActivityIndicator,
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
  RecordTimeline,
  type TimelineItem,
} from '@/components/record-timeline';
import { SearchPanel } from '@/components/search-panel';
import {
  MainTabsHeader,
  MainTabsHeaderIcon,
} from '@/components/main-tabs-header';
import { useAppSettings, useAppTheme } from '@/context/settings';
import {
  isChecklistComplete,
  setChecklistRunItemChecked,
  type ChecklistRun,
} from '@/db/checklists';
import { type FuelLog } from '@/db/fuelLogs';
import { syncScheduleReminders } from '@/db/maintenanceScheduleNotifications';
import { getLastVehicleId, setLastVehicleId } from '@/db/settings';
import { getVehicles, type Vehicle } from '@/db/vehicles';
import { getActiveLocaleTag } from '@/i18n/formatting';
import {
  useAppTranslation,
  type AppTranslation,
} from '@/i18n/useAppTranslation';
import { formatEfficiency, formatMoney } from '@/utils/format';
import {
  matchesTimelineItem,
  oneYearAgoISO,
  rangeBounds,
  toISODateLocal,
  type RangeKey,
} from '@/utils/record-filter';

import { dashboardEfficiency } from '@/utils/dashboard-efficiency';

const DAY_MS = 24 * 60 * 60 * 1000;

function daysBetweenToday(iso: string): number {
  return Math.round(
    (new Date(`${iso}T00:00:00`).getTime() -
      new Date(`${toISODateLocal(new Date())}T00:00:00`).getTime()) /
      DAY_MS,
  );
}

function deleteLabel(item: TimelineItem, t: AppTranslation['t']): string {
  return t(`maintenance.recordTypes.${item.kind}`);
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
  const { t } = useAppTranslation();
  useAppSettings();
  const db = useSQLiteContext();
  const { can } = useSession();
  const router = useRouter();
  const [vehicles, setVehicles] = useState<Vehicle[]>([]);
  const [vehiclesLoaded, setVehiclesLoaded] = useState(false);
  const [selectedId, setSelectedId] = useState<number | null>(null);
  const [activityItems, setActivityItems] = useState<TimelineItem[]>([]);
  const [fuelLogs, setFuelLogs] = useState<FuelLog[]>([]);

  const [checklistRuns, setChecklistRuns] = useState<ChecklistRun[]>([]);
  const [attentionItems, setAttentionItems] = useState<AttentionItem[]>([]);
  const [query, setQuery] = useState('');
  const [searchOpen, setSearchOpen] = useState(false);
  const [typeFilter, setTypeFilter] = useState<'all' | TimelineItem['kind']>(
    'all',
  );
  const [range, setRange] = useState<RangeKey>('all');
  const [customStart, setCustomStart] = useState(oneYearAgoISO);
  const [customEnd, setCustomEnd] = useState(() => toISODateLocal(new Date()));

  const vehicle = vehicles.find((v) => v.id === selectedId) ?? null;

  async function toggleChecklistItem(
    runId: number,
    itemId: number,
    checked: boolean,
  ) {
    if (!can('edit')) return;
    await setChecklistRunItemChecked(db, itemId, checked);
    const updateRun = (run: ChecklistRun) =>
      run.id === runId
        ? {
            ...run,
            items: run.items.map((item) =>
              item.id === itemId ? { ...item, checked } : item,
            ),
          }
        : run;
    setChecklistRuns((current) => current.map(updateRun));
    setActivityItems((current) =>
      current.map((item) =>
        item.kind === 'checklist'
          ? { ...item, run: updateRun(item.run) }
          : item,
      ),
    );
  }

  async function handleSelectVehicle(id: number) {
    try {
      await setLastVehicleId(db, id);
      setSelectedId(id);
    } catch {
      Alert.alert(t('common.loadFailed'));
    }
  }

  const loadDashboard = useCallback(
    async (isCurrent: () => boolean) => {
      const [list, last] = await Promise.all([
        getVehicles(db),
        getLastVehicleId(db),
      ]);
      const id = list.some((v) => v.id === last)
        ? last
        : list.some((v) => v.id === selectedId)
          ? selectedId
          : (list[0]?.id ?? null);
      if (id != null) await syncScheduleReminders(db, id);
      const [activity, attention] =
        id == null
          ? [[], []]
          : await Promise.all([loadActivity(db, id), loadAttention(db, id)]);
      if (!isCurrent()) return;
      setVehicles(list);
      setSelectedId(id);
      setVehiclesLoaded(true);
      setActivityItems(activity);
      setFuelLogs(
        activity.flatMap((item) => (item.kind === 'fuel' ? [item.log] : [])),
      );
      setChecklistRuns(
        activity.flatMap((item) =>
          item.kind === 'checklist' ? [item.run] : [],
        ),
      );
      setAttentionItems(attention);
      if (Platform.OS !== 'web') {
        void import('@/services/notifications')
          .then(({ notifyNewlyDueReminders, syncReminderNotifications }) => {
            void notifyNewlyDueReminders(db).catch(() => {});
            void syncReminderNotifications(db).catch(() => {});
          })
          .catch(() => {});
      }
    },
    [db, selectedId],
  );
  const {
    loading,
    failed,
    retry,
    refresh: reload,
  } = useFocusTask(loadDashboard);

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
            await deleteActivity(db, item);
            await reload();
          },
        },
      ],
    );
  }

  function openView(item: TimelineItem) {
    router.push(activityViewRoute(item));
  }

  function openEdit(item: TimelineItem) {
    router.push(activityEditRoute(item));
  }

  if (failed) {
    return (
      <SafeAreaView className="flex-1 bg-background">
        <LoadError onRetry={retry} />
      </SafeAreaView>
    );
  }
  if (loading || !vehiclesLoaded) {
    return (
      <SafeAreaView
        edges={['top', 'bottom']}
        className="flex-1 items-center justify-center bg-background"
      >
        <ActivityIndicator color={palette.brand} />
      </SafeAreaView>
    );
  }
  if (vehicles.length === 0) {
    return (
      <SafeAreaView
        edges={['top', 'bottom']}
        className="flex-1 bg-background pb-24"
      >
        <EmptyScreen
          title={t('vehicles.firstVehicleTitle')}
          description={t('vehicles.firstVehicleHint')}
          action={
            <Pressable
              accessibilityRole="button"
              onPress={() => router.push('/vehicle-form')}
              className="min-h-12 flex-row items-center justify-center gap-2 rounded-2xl bg-brand px-6 py-3.5 active:opacity-90"
            >
              <Ionicons name="add" size={22} color={palette.onBrand} />
              <Text className="font-sans-semibold text-base text-on-brand">
                {t('vehicles.firstVehicleAction')}
              </Text>
            </Pressable>
          }
        />
      </SafeAreaView>
    );
  }

  const unit = vehicle?.odometerUnit;

  const now = new Date();
  const monthPrefix = `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}`;
  const prevMonthDate = new Date(now.getFullYear(), now.getMonth() - 1, 1);
  const prevMonthPrefix = `${prevMonthDate.getFullYear()}-${String(
    prevMonthDate.getMonth() + 1,
  ).padStart(2, '0')}`;
  const spendInMonth = (prefix: string) =>
    activitySpend(
      activityItems.filter((item) => itemDate(item).startsWith(prefix)),
    );
  const monthSpend = spendInMonth(monthPrefix);
  const prevMonthSpend = spendInMonth(prevMonthPrefix);

  const hybrid = vehicle?.fuelType?.startsWith('Hybrid') ?? false;
  const plugInHybrid = hybrid && vehicle?.isPluginHybrid === true;
  const efficiencySummary = dashboardEfficiency(
    hybrid
      ? fuelLogs.filter(
          (log) => log.chargingKwh == null && log.fuelType !== 'Electric',
        )
      : fuelLogs,
    unit,
  );
  const avgEfficiency = efficiencySummary.average;

  const pendingRuns = checklistRuns.filter((run) => !isChecklistComplete(run));
  const activeRun = pendingRuns[0] ?? null;
  const runDone = activeRun?.items.filter((i) => i.checked).length ?? 0;
  const runTotal = activeRun?.items.length ?? 0;
  const runProgress = runTotal > 0 ? runDone / runTotal : 0;

  const allItems = activityItems;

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
  const matchedItems = typeFiltered.filter(
    (item) => !searching || matchesTimelineItem(item, query),
  );
  const feed = searchOpen ? matchedItems : matchedItems.slice(0, 12);
  const efficiencySample = efficiencySummary.latest;
  const efficiency = efficiencySample?.value ?? null;
  const electricEfficiency = efficiencySample?.electric ?? false;
  const efficiencyWorse =
    efficiency != null &&
    avgEfficiency != null &&
    (electricEfficiency
      ? efficiency < avgEfficiency
      : efficiency > avgEfficiency);
  const spend = filtering ? activitySpend(matchedItems) : monthSpend;

  const activityGroups: {
    date: string;
    items: TimelineItem[];
    offset: number;
  }[] = [];
  for (const [offset, item] of feed.entries()) {
    const date = itemDate(item);
    const last = activityGroups[activityGroups.length - 1];
    if (last && last.date === date) {
      last.items.push(item);
    } else {
      activityGroups.push({ date, items: [item], offset });
    }
  }

  const attentionSummary = attentionCounts(attentionItems);
  const spendTrend =
    !filtering && prevMonthSpend > 0
      ? {
          percent: ((spend - prevMonthSpend) / prevMonthSpend) * 100,
          up: spend > prevMonthSpend,
          color: spend > prevMonthSpend ? palette.danger : palette.live,
          context: t('vehicles.dashboard.vsLastMonth'),
        }
      : null;
  // Lower liquid consumption is better; higher distance per kWh is better.
  const efficiencyTrend =
    !filtering &&
    efficiency != null &&
    avgEfficiency != null &&
    avgEfficiency > 0
      ? {
          percent: ((efficiency - avgEfficiency) / avgEfficiency) * 100,
          up: efficiency > avgEfficiency,
          color: efficiencyWorse ? palette.amber : palette.live,
          context: t('vehicles.dashboard.vsAvg'),
        }
      : null;

  return (
    <SafeAreaView edges={['bottom']} className="flex-1 bg-background">
      <SafetyCheckPopup vehicleId={selectedId} enabled={!searchOpen} />
      <MainTabsHeader
        vehicles={vehicles}
        selectedId={selectedId}
        onSelectVehicle={handleSelectVehicle}
        actions={
          <MainTabsHeaderIcon
            icon={searchOpen ? 'close' : 'search'}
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
            color={searchOpen ? palette.brand : palette.foreground}
          />
        }
      />
      <ScrollView contentContainerClassName="pb-32">
        <View className="px-4">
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
                ...ACTIVITY_KINDS.map((kind) => ({
                  key: kind,
                  label: `${t(`maintenance.recordTypes.${kind}`)} (${allItems.filter((item) => item.kind === kind).length})`,
                })),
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

          {!searchOpen && (
            <>
              {/* Smart schedules: what is coming, what is late, what got done */}
              <View>
                <SectionHead
                  title={t('maintenance.unified.dashboardTitle')}
                  action={
                    <ViewAllLink
                      label={t('vehicles.dashboard.viewAll')}
                      onPress={() => router.push('/maintenance/reminders')}
                    />
                  }
                />
                <Text className="mb-3 font-sans text-xs text-foreground-muted">
                  {t('maintenance.unified.scopeHint')}
                </Text>
                <View className="flex-row gap-3">
                  <StatCard
                    label={t('schedules.dashboard.dueSoon')}
                    value={String(attentionSummary.soon)}
                    valueColor={palette.amber}
                    note={t('schedules.status.due_soon')}
                    trend={null}
                  />
                  <StatCard
                    label={t('schedules.dashboard.overdue')}
                    value={String(attentionSummary.overdue)}
                    valueColor={palette.danger}
                    note={t('schedules.status.overdue')}
                    trend={null}
                  />
                  <StatCard
                    label={t('maintenance.unified.upcoming')}
                    value={String(attentionSummary.upcoming)}
                    valueColor={palette.live}
                    note={t('schedules.status.normal')}
                    trend={null}
                  />
                </View>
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
                    label={t(
                      hybrid
                        ? 'vehicles.dashboard.hybridFuel'
                        : 'vehicles.dashboard.efficiency',
                    )}
                    value={
                      efficiency != null
                        ? electricEfficiency
                          ? `${efficiency.toLocaleString(getActiveLocaleTag(), { maximumFractionDigits: 2 })} ${unit === 'mi' ? 'mi' : 'km'}/kWh`
                          : formatEfficiency(efficiency)
                        : '—'
                    }
                    valueColor={palette.teal}
                    note={t(
                      efficiency == null
                        ? 'vehicles.dashboard.efficiencyMissing'
                        : plugInHybrid
                          ? 'vehicles.dashboard.includesElectric'
                          : 'vehicles.dashboard.efficiencyEstimate',
                    )}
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
                    onPress={() =>
                      router.push({
                        pathname: '/checklist-run',
                        params: { runId: String(activeRun.id) },
                      })
                    }
                    className="rounded-2xl border border-border bg-card p-4 active:opacity-80"
                  >
                    <View className="flex-row items-center gap-3">
                      <Ring size={40} stroke={4} color={palette.brand}>
                        <Ionicons
                          name="checkbox"
                          size={15}
                          color={palette.brand}
                        />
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
                          style={{
                            width: `${Math.max(runProgress * 100, 2)}%`,
                          }}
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
            </>
          )}

          {!filtering ? <DashboardBanner /> : null}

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
                {activityGroups.map((group, groupIndex) => {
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
                        adPlacement={{
                          offset: group.offset,
                          total: feed.length,
                        }}
                        recapItems={allItems}
                        showMonthlyRecaps={
                          !searchOpen &&
                          !filtering &&
                          (groupIndex === 0 ||
                            activityGroups[groupIndex - 1].date.slice(0, 7) !==
                              group.date.slice(0, 7))
                        }
                        unit={unit}
                        onPress={openEdit}
                        onDelete={requestDelete}
                        onView={openView}
                        onChecklistToggle={
                          can('edit') ? toggleChecklistItem : undefined
                        }
                      />
                    </View>
                  );
                })}
              </View>
            ) : (
              <View className="items-center gap-2 rounded-2xl border border-border bg-card px-8 py-12">
                {searchOpen ? (
                  <View className="mb-3 items-center gap-2">
                    <View className="rounded-2xl bg-amber/10 p-4">
                      <MaterialCommunityIcons
                        name="boom-gate"
                        size={72}
                        color={palette.amber}
                      />
                    </View>
                    <View className="h-8 w-16 items-center rounded-b-xl bg-background-elevated">
                      <View className="h-3 w-1 bg-foreground-muted/40" />
                      <View className="mt-2 h-3 w-1 bg-foreground-muted/40" />
                    </View>
                  </View>
                ) : (
                  <Ionicons
                    name="receipt-outline"
                    size={36}
                    color={palette.foregroundMuted}
                  />
                )}
                <Text className="font-sans-semibold text-lg text-foreground">
                  {searchOpen
                    ? t('common.search.noMatches')
                    : t('vehicles.dashboard.noActivity')}
                </Text>
                <Text className="text-center font-sans text-sm text-foreground-muted">
                  {searchOpen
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
