import Ionicons from '@expo/vector-icons/Ionicons';
import { useFocusEffect, useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useCallback, useState } from 'react';
import {
  ActivityIndicator,
  Pressable,
  ScrollView,
  Text,
  View,
} from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';

import { BarChart, type BarChartPoint } from '@/components/charts/bar-chart';
import { DonutChart, type DonutSlice } from '@/components/charts/donut-chart';
import { useAppTheme, useSettingsSnapshot } from '@/context/settings';
import {
  getFleetMonthlyTotals,
  getFleetSummary,
  type FleetMonthPoint,
  type FleetSummary,
} from '@/db/fleet';
import { formatKm, formatMoney } from '@/utils/format';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import { chartColors } from '@/lib/theme';

type RangeKey = 'month' | 'quarter' | 'year' | 'all';

const RANGES: { key: RangeKey; labelKey: string; months: number | null }[] = [
  { key: 'month', labelKey: 'maintenance.fleet.rangeMonth', months: 1 },
  { key: 'quarter', labelKey: 'maintenance.fleet.rangeQuarter', months: 3 },
  { key: 'year', labelKey: 'maintenance.fleet.rangeYear', months: 12 },
  { key: 'all', labelKey: 'maintenance.fleet.rangeAll', months: null },
];

function rangeStart(months: number | null): string | null {
  if (months == null) {
    return null;
  }
  if (months === 1) {
    const now = new Date();
    return `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}-01`;
  }
  const now = new Date();
  const start = new Date(now.getFullYear(), now.getMonth() - (months - 1), 1);
  return `${start.getFullYear()}-${String(start.getMonth() + 1).padStart(2, '0')}-01`;
}

export default function FleetReportScreen() {
  const router = useRouter();
  const db = useSQLiteContext();
  const { palette } = useAppTheme();
  const { t, isRTL } = useAppTranslation();
  useSettingsSnapshot();
  const [summary, setSummary] = useState<FleetSummary | null>(null);
  const [monthly, setMonthly] = useState<FleetMonthPoint[]>([]);
  const [range, setRange] = useState<RangeKey>('month');
  const [loading, setLoading] = useState(true);

  useFocusEffect(
    useCallback(() => {
      let active = true;
      async function load() {
        const [next, points] = await Promise.all([
          getFleetSummary(db, rangeStart(1)),
          getFleetMonthlyTotals(db, 6),
        ]);
        if (active) {
          setSummary(next);
          setMonthly(points);
          setLoading(false);
        }
      }
      load();
      return () => {
        active = false;
      };
    }, [db]),
  );

  const loadRange = useCallback(
    async (key: RangeKey) => {
      setRange(key);
      const months =
        RANGES.find((option) => option.key === key)?.months ?? null;
      const next = await getFleetSummary(db, rangeStart(months));
      setSummary(next);
    },
    [db],
  );

  const rows = summary?.rows ?? [];
  const donutColors = chartColors(palette);
  const spend = rows.reduce((sum, row) => sum + row.periodSpend, 0);
  const income = rows.reduce((sum, row) => sum + row.periodIncome, 0);
  const spendPoints: BarChartPoint[] = monthly.map((point) => ({
    label: point.label,
    value: point.spend,
  }));
  const spendByVehicle: DonutSlice[] = rows
    .filter((row) => row.periodSpend > 0)
    .sort((a, b) => b.periodSpend - a.periodSpend)
    .slice(0, 6)
    .map((row, index) => ({
      label: row.name ?? `${row.make} ${row.model}`,
      value: row.periodSpend,
      color: donutColors[index % donutColors.length],
    }));
  const ranked = [...rows]
    .sort(
      (a, b) =>
        b.periodIncome - b.periodSpend - (a.periodIncome - a.periodSpend),
    )
    .filter((row) => row.periodIncome > 0 || row.periodSpend > 0);

  return (
    <SafeAreaView edges={['top']} className="flex-1 bg-background">
      <View className="flex-row items-center justify-between px-4 pb-2 pt-4">
        <Text className="flex-1 font-sans-bold text-2xl text-foreground">
          {t('maintenance.fleet.reportTitle')}
        </Text>
        <Pressable
          accessibilityRole="button"
          accessibilityLabel={t('common.back')}
          onPress={() =>
            router.canGoBack() ? router.back() : router.replace('/fleet')
          }
          hitSlop={8}
          className="h-10 w-10 items-center justify-center rounded-full bg-background-elevated active:opacity-70"
        >
          <Ionicons
            name={isRTL ? 'chevron-forward' : 'chevron-back'}
            size={22}
            color={palette.foreground}
          />
        </Pressable>
      </View>

      {loading || !summary ? (
        <View className="flex-1 items-center justify-center">
          <ActivityIndicator color={palette.brand} size="large" />
        </View>
      ) : (
        <ScrollView contentContainerClassName="gap-4 px-4 pb-16 pt-1">
          <View className="flex-row flex-wrap gap-2">
            {RANGES.map((option) => {
              const active = option.key === range;
              return (
                <Pressable
                  key={option.key}
                  accessibilityRole="radio"
                  accessibilityState={{ selected: active }}
                  onPress={() => void loadRange(option.key)}
                  className={`rounded-full border px-3 py-1.5 ${
                    active ? 'border-brand bg-brand' : 'border-border bg-card'
                  }`}
                >
                  <Text
                    className={`text-sm ${
                      active
                        ? 'font-sans-semibold text-on-brand'
                        : 'font-sans text-foreground'
                    }`}
                  >
                    {t(option.labelKey)}
                  </Text>
                </Pressable>
              );
            })}
          </View>

          <View className="flex-row gap-3">
            <View className="flex-1 rounded-2xl border border-border bg-card p-4">
              <Text className="font-sans text-xs uppercase tracking-wider text-foreground-muted">
                {t('maintenance.fleet.fleetSpend')}
              </Text>
              <Text className="mt-1 font-mono-semibold text-lg text-amber">
                {formatMoney(spend)}
              </Text>
            </View>
            <View className="flex-1 rounded-2xl border border-border bg-card p-4">
              <Text className="font-sans text-xs uppercase tracking-wider text-foreground-muted">
                {t('maintenance.fleet.fleetIncome')}
              </Text>
              <Text className="mt-1 font-mono-semibold text-lg text-live">
                {formatMoney(income)}
              </Text>
            </View>
            <View className="flex-1 rounded-2xl border border-border bg-card p-4">
              <Text className="font-sans text-xs uppercase tracking-wider text-foreground-muted">
                {t('maintenance.fleet.fleetNet')}
              </Text>
              <Text
                className={`mt-1 font-mono-semibold text-lg ${
                  income - spend >= 0 ? 'text-live' : 'text-danger'
                }`}
              >
                {formatMoney(income - spend)}
              </Text>
            </View>
          </View>

          <View className="gap-4 rounded-3xl border border-border bg-card p-4">
            <Text className="font-sans-semibold text-base text-foreground">
              {t('maintenance.fleet.perVehicle')}
            </Text>
            {rows.length === 0 ? (
              <Text className="py-6 text-center font-sans text-sm text-foreground-muted">
                {t('maintenance.fleet.emptyTitle')}
              </Text>
            ) : (
              rows.map((row) => {
                const net = row.periodIncome - row.periodSpend;
                return (
                  <Pressable
                    key={row.vehicleId}
                    accessibilityRole="button"
                    onPress={() =>
                      router.push({
                        pathname: '/vehicle/[id]',
                        params: { id: String(row.vehicleId) },
                      })
                    }
                    className="gap-2 rounded-2xl bg-background p-3 active:opacity-80"
                  >
                    <View className="flex-row items-center justify-between">
                      <Text className="flex-1 font-sans-semibold text-sm text-foreground">
                        {row.name ?? `${row.make} ${row.model}`}
                      </Text>
                      <Text
                        className={`font-mono-semibold text-sm ${
                          net >= 0 ? 'text-live' : 'text-danger'
                        }`}
                      >
                        {formatMoney(net)}
                      </Text>
                    </View>
                    <View className="flex-row items-center justify-between">
                      <Text className="font-sans text-xs text-foreground-muted">
                        {row.driverName ?? t('maintenance.fleet.unassigned')} ·{' '}
                        {formatKm(row.odometer, row.odometerUnit)}
                      </Text>
                      <Text className="font-mono text-xs text-foreground-muted">
                        {t('maintenance.fleet.breakdown', {
                          fuel: formatMoney(row.periodFuel),
                          service: formatMoney(row.periodService),
                          expense: formatMoney(row.periodExpense),
                        })}
                      </Text>
                    </View>
                  </Pressable>
                );
              })
            )}
          </View>

          {spendByVehicle.length > 0 ? (
            <View className="gap-4 rounded-3xl border border-border bg-card p-4">
              <Text className="font-sans-semibold text-base text-foreground">
                {t('maintenance.fleet.spendSplit')}
              </Text>
              <DonutChart data={spendByVehicle} />
            </View>
          ) : null}

          {ranked.length > 0 ? (
            <View className="gap-3 rounded-3xl border border-border bg-card p-4">
              <Text className="font-sans-semibold text-base text-foreground">
                {t('maintenance.fleet.ranking')}
              </Text>
              {ranked.map((row, index) => (
                <View
                  key={row.vehicleId}
                  className="flex-row items-center gap-3 rounded-xl bg-background px-3 py-2"
                >
                  <Text className="font-mono-semibold text-sm text-foreground-muted">
                    {index + 1}
                  </Text>
                  <Text className="flex-1 font-sans text-sm text-foreground">
                    {row.name ?? `${row.make} ${row.model}`}
                  </Text>
                  <Text className="font-mono text-xs text-foreground-muted">
                    {t('maintenance.fleet.costPerUnitShort', {
                      value:
                        row.costPerUnit > 0
                          ? formatMoney(row.costPerUnit)
                          : '—',
                    })}
                  </Text>
                </View>
              ))}
            </View>
          ) : null}

          <View className="gap-4 rounded-3xl border border-border bg-card p-4">
            <Text className="font-sans-semibold text-base text-foreground">
              {t('maintenance.fleet.monthlySpend')}
            </Text>
            <BarChart data={spendPoints} />
          </View>
        </ScrollView>
      )}
    </SafeAreaView>
  );
}
