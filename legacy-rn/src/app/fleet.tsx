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

import { useAppTheme, useSettingsSnapshot } from '@/context/settings';
import { getFleetSummary, type FleetSummary } from '@/db/fleet';
import { formatKm, formatMoney } from '@/utils/format';
import { useAppTranslation } from '@/i18n/useAppTranslation';

function monthStartISO(): string {
  const now = new Date();
  return `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}-01`;
}

/** Stable empty collection, so the memo dependency never changes identity. */
const EMPTY_ROWS: FleetSummary['rows'] = [];

export default function FleetScreen() {
  const router = useRouter();
  const db = useSQLiteContext();
  const { palette } = useAppTheme();
  const { t, isRTL } = useAppTranslation();
  useSettingsSnapshot();
  const [summary, setSummary] = useState<FleetSummary | null>(null);
  const [loading, setLoading] = useState(true);

  useFocusEffect(
    useCallback(() => {
      let active = true;
      async function load() {
        const next = await getFleetSummary(db, monthStartISO());
        if (active) {
          setSummary(next);
          setLoading(false);
        }
      }
      load();
      return () => {
        active = false;
      };
    }, [db]),
  );

  /**
   * Nullable reads are resolved in the component body, not inside the JSX. The
   * React Compiler hoists JSX-level optional chains into its memo block and
   * rewrites `summary?.rows` into `summary.rows`, which throws on the first
   * render while `summary` is still null.
   */
  const totals = summary?.totals ?? null;
  const summaryRows = summary?.rows ?? EMPTY_ROWS;

  return (
    <SafeAreaView edges={['top', 'bottom']} className="flex-1 bg-background">
      <View className="flex-row items-center justify-between px-4 pb-2 pt-4">
        <View className="flex-1">
          <Text className="font-sans-bold text-2xl text-foreground">
            {t('maintenance.fleet.title')}
          </Text>
          <Text className="font-sans text-xs text-foreground-muted">
            {t('maintenance.fleet.subtitle')}
          </Text>
        </View>
        <View className="flex-row items-center gap-2">
          <Pressable
            accessibilityRole="button"
            accessibilityLabel={t('common.back')}
            onPress={() =>
              router.canGoBack() ? router.back() : router.replace('/settings')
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
          <Pressable
            accessibilityRole="button"
            accessibilityLabel={t('maintenance.fleet.report')}
            onPress={() =>
              router.push({ pathname: '/reports', params: { tab: 'general' } })
            }
            className="rounded-full border border-border bg-background-elevated px-3 py-2 active:opacity-80"
          >
            <Text className="font-sans-semibold text-sm text-foreground">
              {t('maintenance.fleet.report')}
            </Text>
          </Pressable>
        </View>
      </View>

      {loading || !summary || !totals ? (
        <View className="flex-1 items-center justify-center">
          <ActivityIndicator color={palette.brand} size="large" />
        </View>
      ) : (
        <ScrollView contentContainerClassName="gap-4 px-4 pb-16 pt-1">
          <View className="flex-row gap-3">
            <View className="flex-1 rounded-2xl border border-border bg-card p-4">
              <Text className="font-sans-medium text-xs uppercase tracking-wider text-foreground-muted">
                {t('maintenance.fleet.monthNet')}
              </Text>
              <Text
                className={`mt-1 font-mono-semibold text-lg ${
                  totals.net >= 0 ? 'text-live' : 'text-danger'
                }`}
              >
                {formatMoney(totals.net)}
              </Text>
              <Text className="font-sans text-xs text-foreground-muted">
                {t('maintenance.fleet.incomeVsSpend')}
              </Text>
            </View>
            <View className="flex-1 rounded-2xl border border-border bg-card p-4">
              <Text className="font-sans-medium text-xs uppercase tracking-wider text-foreground-muted">
                {t('maintenance.fleet.openReminders')}
              </Text>
              <Text className="mt-1 font-mono-semibold text-lg text-amber">
                {totals.openReminders}
              </Text>
              <Text className="font-sans text-xs text-foreground-muted">
                {t('maintenance.fleet.vehicles', { count: totals.vehicles })}
              </Text>
            </View>
          </View>

          {summaryRows.length === 0 ? (
            <View className="items-center gap-2 px-8 py-24">
              <Ionicons name="bus" size={40} color={palette.foregroundMuted} />
              <Text className="font-sans-semibold text-lg text-foreground">
                {t('maintenance.fleet.emptyTitle')}
              </Text>
              <Text className="text-center font-sans text-sm text-foreground-muted">
                {t('maintenance.fleet.emptyHint')}
              </Text>
            </View>
          ) : (
            summaryRows.map((row) => {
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
                  className="gap-3 rounded-3xl border border-border bg-card p-4 active:opacity-80"
                >
                  <View className="flex-row items-center gap-3">
                    <View className="h-10 w-10 items-center justify-center rounded-full bg-brand/15">
                      <Ionicons
                        name={
                          row.odometerUnit === 'hours'
                            ? 'time'
                            : row.vehicleType === 'Boat'
                              ? 'boat'
                              : row.vehicleType === 'Airplane'
                                ? 'airplane'
                                : 'car-sport'
                        }
                        size={18}
                        color={palette.brand}
                      />
                    </View>
                    <View className="flex-1">
                      <Text className="font-sans-semibold text-base text-foreground">
                        {row.name ?? `${row.make} ${row.model}`}
                      </Text>
                      <Text className="font-sans text-xs text-foreground-muted">
                        {[
                          (row.driverNames.length > 0
                            ? row.driverNames.join(' · ')
                            : row.driverName) ??
                            t('maintenance.fleet.unassigned'),
                          formatKm(row.odometer, row.odometerUnit),
                        ].join(' · ')}
                      </Text>
                    </View>
                    <Text
                      className={`font-mono-semibold text-lg ${
                        net >= 0 ? 'text-live' : 'text-danger'
                      }`}
                    >
                      {formatMoney(net)}
                    </Text>
                  </View>
                  <View className="flex-row gap-3">
                    <View className="flex-1 rounded-xl bg-background p-2">
                      <Text className="font-sans text-[11px] text-foreground-muted">
                        {t('maintenance.fleet.income')}
                      </Text>
                      <Text className="font-mono text-sm text-live">
                        {formatMoney(row.periodIncome)}
                      </Text>
                    </View>
                    <View className="flex-1 rounded-xl bg-background p-2">
                      <Text className="font-sans text-[11px] text-foreground-muted">
                        {t('maintenance.fleet.spend')}
                      </Text>
                      <Text className="font-mono text-sm text-amber">
                        {formatMoney(row.periodSpend)}
                      </Text>
                    </View>
                    <View className="flex-1 rounded-xl bg-background p-2">
                      <Text className="font-sans text-[11px] text-foreground-muted">
                        {t('maintenance.fleet.costPerUnit')}
                      </Text>
                      <Text className="font-mono text-sm text-foreground-muted">
                        {row.costPerUnit > 0
                          ? formatMoney(row.costPerUnit)
                          : '—'}
                      </Text>
                    </View>
                  </View>
                  <View className="flex-row flex-wrap gap-2">
                    {row.openReminders > 0 ? (
                      <View className="flex-row items-center gap-1 rounded-full bg-brand/15 px-2 py-0.5">
                        <Ionicons
                          name="notifications"
                          size={12}
                          color={palette.brand}
                        />
                        <Text className="font-sans text-xs text-brand">
                          {t('maintenance.fleet.remindersDue', {
                            count: row.openReminders,
                          })}
                        </Text>
                      </View>
                    ) : null}
                    {row.lastServiceDate ? (
                      <View className="rounded-full bg-background-elevated px-2 py-0.5">
                        <Text className="font-sans text-xs text-foreground-muted">
                          {t('maintenance.fleet.lastService', {
                            date: row.lastServiceDate,
                          })}
                        </Text>
                      </View>
                    ) : null}
                  </View>
                </Pressable>
              );
            })
          )}

          {summary.driverRollup.length > 0 ? (
            <View className="gap-3 rounded-3xl border border-border bg-card p-4">
              <Text className="font-sans-semibold text-base text-foreground">
                {t('maintenance.fleet.driverRollup')}
              </Text>
              {summary.driverRollup.map((entry) => (
                <View
                  key={entry.driverId}
                  className="flex-row items-center justify-between rounded-xl bg-background px-3 py-2"
                >
                  <Text className="font-sans text-sm text-foreground">
                    {entry.name}
                  </Text>
                  <View className="flex-row items-center gap-3">
                    <Text className="font-mono text-xs text-foreground-muted">
                      {t('maintenance.fleet.vehicles', {
                        count: entry.vehicles,
                      })}
                    </Text>
                    <Text className="font-mono text-xs text-live">
                      {formatMoney(entry.periodIncome)}
                    </Text>
                    <Text className="font-mono text-xs text-amber">
                      {formatMoney(entry.periodSpend)}
                    </Text>
                  </View>
                </View>
              ))}
            </View>
          ) : null}
        </ScrollView>
      )}
    </SafeAreaView>
  );
}
