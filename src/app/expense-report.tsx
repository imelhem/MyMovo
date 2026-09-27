import Ionicons from '@expo/vector-icons/Ionicons';
import { useFocusEffect, useLocalSearchParams, useRouter } from 'expo-router';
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

import { useAppTheme, useSettingsSnapshot } from '@/context/settings';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import { getExpensesByCategory, type Expense } from '@/db/expenses';
import { displayName, getVehicles, type Vehicle } from '@/db/vehicles';
import { formatMoney, formatTypeName } from '@/utils/format';

type RangeKey = 'week' | 'month' | 'year' | 'all';

const RANGES: { key: RangeKey; labelKey: string; days: number | null }[] = [
  { key: 'week', labelKey: 'maintenance.reports.range7', days: 7 },
  { key: 'month', labelKey: 'maintenance.reports.range30', days: 30 },
  { key: 'year', labelKey: 'maintenance.reports.range12m', days: 365 },
  { key: 'all', labelKey: 'maintenance.reports.rangeAll', days: null },
];

function fromDateFor(range: RangeKey): string | null {
  const days = RANGES.find((r) => r.key === range)?.days;
  if (days == null) {
    return null;
  }
  const d = new Date();
  d.setDate(d.getDate() - days);
  return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(
    d.getDate(),
  ).padStart(2, '0')}`;
}

export default function ExpenseReportScreen() {
  const router = useRouter();
  const db = useSQLiteContext();
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  useSettingsSnapshot();
  const params = useLocalSearchParams<{ category?: string }>();
  const category = params.category ?? '';

  const [range, setRange] = useState<RangeKey>('month');
  const [vehicles, setVehicles] = useState<Vehicle[]>([]);
  const [expenses, setExpenses] = useState<Expense[]>([]);
  const [loading, setLoading] = useState(true);

  useFocusEffect(
    useCallback(() => {
      let active = true;
      async function load() {
        const list = await getVehicles(db);
        const rows = await getExpensesByCategory(
          db,
          category,
          fromDateFor(range),
        );
        if (!active) return;
        setVehicles(list);
        setExpenses(rows);
        setLoading(false);
      }
      load();
      return () => {
        active = false;
      };
    }, [db, category, range]),
  );

  const vehicleName = (vehicleId: number): string => {
    const vehicle = vehicles.find((v) => v.id === vehicleId);
    return vehicle ? displayName(vehicle) : t('vehicles.vehicleFallback');
  };

  const total = expenses.reduce((sum, e) => sum + e.amount, 0);

  return (
    <SafeAreaView edges={['top', 'bottom']} className="flex-1 bg-background">
      <View className="flex-row items-center justify-between px-4 pb-2 pt-4">
        <Text className="font-sans-bold text-2xl text-foreground">
          {category || t('maintenance.expenseReport.report')}
        </Text>
        <Pressable
          accessibilityRole="button"
          accessibilityLabel={t('common.close')}
          onPress={() => router.back()}
          className="h-10 w-10 items-center justify-center rounded-full bg-background-elevated active:opacity-70"
        >
          <Ionicons name="close" size={22} color={palette.foreground} />
        </Pressable>
      </View>

      <View className="px-4 pb-3">
        <View className="flex-row rounded-full bg-background-elevated p-1">
          {RANGES.map((option) => {
            const active = option.key === range;
            return (
              <Pressable
                key={option.key}
                accessibilityRole="radio"
                accessibilityState={{ selected: active }}
                onPress={() => setRange(option.key)}
                className={`flex-1 items-center justify-center rounded-full py-2 ${
                  active ? 'bg-brand' : ''
                }`}
              >
                <Text
                  className={`text-xs ${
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
      </View>

      <View className="mx-4 mb-3 rounded-2xl border border-border bg-card p-4">
        <Text className="font-sans-medium text-xs uppercase tracking-wider text-foreground-muted">
          {t('maintenance.reports.totalExpenses', { count: expenses.length })}
        </Text>
        <Text className="mt-1 font-mono-bold text-3xl text-amber">
          {formatMoney(total)}
        </Text>
      </View>

      {loading ? (
        <View className="flex-1 items-center justify-center">
          <ActivityIndicator color={palette.brand} size="large" />
        </View>
      ) : (
        <FlatList
          data={expenses}
          keyExtractor={(item) => String(item.id)}
          contentContainerStyle={{ padding: 16, paddingTop: 0, gap: 12 }}
          ListEmptyComponent={
            <View className="items-center gap-2 px-8 py-24">
              <Ionicons name="card-outline" size={40} color={palette.foregroundMuted} />
              <Text className="text-center font-sans text-sm text-foreground-muted">
                {t('maintenance.reports.noCategoryExpenses', { category })}
              </Text>
            </View>
          }
          renderItem={({ item }) => (
            <View className="flex-row items-center gap-3 rounded-2xl border border-border bg-card p-4">
              <View className="flex-1 gap-0.5">
                <Text className="font-sans-semibold text-base text-foreground">
                  {formatTypeName(item.categories) || item.category}
                </Text>
                <Text className="font-sans text-xs text-foreground-muted">
                  {item.title || item.categories.join(' · ')}
                </Text>
                <Text className="font-mono text-xs text-foreground-muted">
                  {item.date}
                  {item.time ? ` · ${item.time}` : ''} · {vehicleName(item.vehicleId)}
                </Text>
                {item.paymentMethod ? (
                  <Text className="font-sans text-xs text-foreground-muted">
                    {item.paymentMethod}
                  </Text>
                ) : null}
              </View>
              <Text className="font-mono-semibold text-base text-foreground">
                {formatMoney(item.amount)}
              </Text>
            </View>
          )}
        />
      )}
    </SafeAreaView>
  );
}