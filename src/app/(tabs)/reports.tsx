import Ionicons from '@expo/vector-icons/Ionicons';
import { useFocusEffect } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useCallback, useEffect, useState } from 'react';
import { Pressable, ScrollView, Text, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';

import { BarChart, type BarChartPoint } from '@/components/charts/bar-chart';
import {
  LineChart,
  type LineChartPoint,
} from '@/components/charts/line-chart';
import { DonutChart, type DonutSlice } from '@/components/charts/donut-chart';
import { SearchPanel } from '@/components/search-panel';
import { VehicleDropdown } from '@/components/vehicle-dropdown';
import { useAppTheme, useSettingsSnapshot } from '@/context/settings';
import { getExpenses, type Expense } from '@/db/expenses';
import { getFuelLogs, type FuelLog } from '@/db/fuelLogs';
import { getVehicles, type Vehicle } from '@/db/vehicles';
import { getLastVehicleId, setLastVehicleId } from '@/db/settings';
import {
  matchesTimelineItem,
  oneYearAgoISO,
  rangeBounds,
  toISODateLocal,
  type RangeKey,
} from '@/utils/record-filter';
import type { TimelineItem } from '@/components/record-timeline';
import { itemDate } from '@/components/record-timeline';
import { formatEfficiency, formatMoney } from '@/utils/format';

const MONTHS = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

const DONUT_COLORS = [
  '#F2A93B',
  '#55D0C2',
  '#E2574C',
  '#4C9AF2',
  '#A78BFA',
  '#5BC86B',
  '#8A939C',
];

export default function ReportsScreen() {
  useSettingsSnapshot();
  const { palette } = useAppTheme();
  const db = useSQLiteContext();
  const [vehicles, setVehicles] = useState<Vehicle[]>([]);
  const [selectedId, setSelectedId] = useState<number | null>(null);
  const [fuelLogs, setFuelLogs] = useState<FuelLog[]>([]);
  const [expenses, setExpenses] = useState<Expense[]>([]);
  const [query, setQuery] = useState('');
  const [searchOpen, setSearchOpen] = useState(false);
  const [typeFilter, setTypeFilter] = useState<'all' | 'fuel' | 'expense'>('all');
  const [range, setRange] = useState<RangeKey>('all');
  const [customStart, setCustomStart] = useState(oneYearAgoISO);
  const [customEnd, setCustomEnd] = useState(() => toISODateLocal(new Date()));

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

  useFocusEffect(
    useCallback(() => {
      let active = true;
      async function load() {
        const vehicleId = selectedId;
        if (vehicleId == null) return;
        const [logs, exp] = await Promise.all([
          getFuelLogs(db, vehicleId),
          getExpenses(db, vehicleId),
        ]);
        if (!active) return;
        setFuelLogs(logs);
        setExpenses(exp);
      }
      load();
      return () => {
        active = false;
      };
    }, [db, selectedId]),
  );

  const allItems: TimelineItem[] = [
    ...fuelLogs.map((log) => ({ kind: 'fuel' as const, log })),
    ...expenses.map((expense) => ({ kind: 'expense' as const, expense })),
  ];
  const bounds = rangeBounds(range, customStart.trim(), customEnd.trim());
  const rangedItems =
    bounds == null
      ? allItems
      : allItems.filter(
          (item) => itemDate(item) >= bounds.from && itemDate(item) <= bounds.to,
        );
  const typeFiltered =
    typeFilter === 'all'
      ? rangedItems
      : rangedItems.filter((item) => item.kind === typeFilter);
  const searched = typeFiltered.filter((item) => matchesTimelineItem(item, query));
  const visibleLogs = searched.flatMap((item) =>
    item.kind === 'fuel' ? [item.log] : [],
  );
  const visibleExpenses = searched.flatMap((item) =>
    item.kind === 'expense' ? [item.expense] : [],
  );
  const filtering =
    query.trim() !== '' || typeFilter !== 'all' || range !== 'all';

  const now = new Date();
  const monthly: BarChartPoint[] = [];
  for (let i = 5; i >= 0; i--) {
    const d = new Date(now.getFullYear(), now.getMonth() - i, 1);
    const prefix = `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}`;
    const total =
      visibleLogs
        .filter((l) => l.date.startsWith(prefix))
        .reduce((s, l) => s + l.cost, 0) +
      visibleExpenses
        .filter((e) => e.date.startsWith(prefix))
        .reduce((s, e) => s + e.amount, 0);
    monthly.push({ label: MONTHS[d.getMonth()], value: total });
  }

  const monthPrefix = `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}`;
  const thisMonth =
    visibleLogs
      .filter((l) => l.date.startsWith(monthPrefix))
      .reduce((s, l) => s + l.cost, 0) +
    visibleExpenses
      .filter((e) => e.date.startsWith(monthPrefix))
      .reduce((s, e) => s + e.amount, 0);

  const sorted = [...visibleLogs].sort((a, b) =>
    a.date === b.date ? a.id - b.id : a.date.localeCompare(b.date),
  );
  const effPoints: LineChartPoint[] = [];
  let prev: FuelLog | null = null;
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
      effPoints.push({
        x: effPoints.length,
        y: Math.round((log.liters * 100 * 10) / km) / 10,
      });
    }
    prev = log;
  }
  const avgEfficiency =
    effPoints.length > 0
      ? effPoints.reduce((s, p) => s + p.y, 0) / effPoints.length
      : null;

  const byCategory = new Map<string, number>();
  for (const e of visibleExpenses) {
    byCategory.set(e.category, (byCategory.get(e.category) ?? 0) + e.amount);
  }
  const donut: DonutSlice[] = [...byCategory.entries()]
    .sort((a, b) => b[1] - a[1])
    .slice(0, 6)
    .map(([label, value], i) => ({
      label,
      value,
      color: DONUT_COLORS[i % DONUT_COLORS.length],
    }));

  return (
    <SafeAreaView edges={['top']} className="flex-1 bg-background">
      <View className="flex-row items-center gap-2 px-4 pb-2 pt-4">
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
        <Text className="flex-1 font-sans-bold text-2xl text-foreground">Reports</Text>
        <VehicleDropdown
          vehicles={vehicles}
          selectedId={selectedId}
          onSelect={handleSelectVehicle}
          compact
        />
      </View>
      {searchOpen ? (
        <View className="px-4 pb-2">
          <SearchPanel
            query={query}
            onQuery={setQuery}
            typeOptions={[
              { key: 'all', label: `All (${allItems.length})` },
              {
                key: 'fuel',
                label: `Fuel (${allItems.filter((i) => i.kind === 'fuel').length})`,
              },
              {
                key: 'expense',
                label: `Expense (${allItems.filter((i) => i.kind === 'expense').length})`,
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
            totalText={`Showing ${searched.length} of ${allItems.length} records${filtering ? ' (filtered)' : ''}`}
          />
        </View>
      ) : null}
      <ScrollView contentContainerClassName="gap-4 px-4 pb-16 pt-1">
        <View className="flex-row gap-3">
          <View className="flex-1 rounded-2xl border border-border bg-card p-4">
            <Text className="font-sans-medium text-xs uppercase tracking-wider text-foreground-muted">
              This month
            </Text>
            <Text className="mt-1 font-mono-semibold text-lg text-amber">
              {formatMoney(thisMonth)}
            </Text>
            <Text className="font-sans text-xs text-foreground-muted">
              total spend
            </Text>
          </View>
          <View className="flex-1 rounded-2xl border border-border bg-card p-4">
            <Text className="font-sans-medium text-xs uppercase tracking-wider text-foreground-muted">
              Avg efficiency
            </Text>
            <Text className="mt-1 font-mono-semibold text-lg text-teal">
              {avgEfficiency != null ? formatEfficiency(avgEfficiency) : '—'}
            </Text>
            <Text className="font-sans text-xs text-foreground-muted">
              across tanks
            </Text>
          </View>
        </View>

        <View className="gap-4 rounded-3xl border border-border bg-card p-4">
          <Text className="font-sans-semibold text-base text-foreground">
            Monthly spend
          </Text>
          <BarChart data={monthly} />
        </View>

        <View className="gap-4 rounded-3xl border border-border bg-card p-4">
          <Text className="font-sans-semibold text-base text-foreground">
            Efficiency trend
          </Text>
          {effPoints.length >= 2 ? (
            <LineChart points={effPoints} />
          ) : (
            <Text className="py-8 text-center font-sans text-sm text-foreground-muted">
              Log at least two fill-ups with odometer readings to see your trend.
            </Text>
          )}
        </View>

        <View className="gap-4 rounded-3xl border border-border bg-card p-4">
          <Text className="font-sans-semibold text-base text-foreground">
            Expenses by category
          </Text>
          {donut.length > 0 ? (
            <DonutChart data={donut} />
          ) : (
            <Text className="py-8 text-center font-sans text-sm text-foreground-muted">
              No expenses recorded yet.
            </Text>
          )}
        </View>
      </ScrollView>
    </SafeAreaView>
  );
}