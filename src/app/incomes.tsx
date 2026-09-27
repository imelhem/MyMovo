import Ionicons from '@expo/vector-icons/Ionicons';
import { useFocusEffect, useLocalSearchParams, useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useCallback, useState } from 'react';
import {
  ActivityIndicator,
  Alert,
  FlatList,
  Pressable,
  Text,
  View,
} from 'react-native';
import {
  SafeAreaView,
  useSafeAreaInsets,
} from 'react-native-safe-area-context';

import { ScreenHeader } from '@/components/screen-header';
import { SwipeableRow } from '@/components/swipeable-row';
import { useAppTheme, useSettingsSnapshot } from '@/context/settings';
import { getDrivers, type Driver } from '@/db/drivers';
import {
  deleteIncome,
  getIncomes,
  summarizeIncomes,
  type Income,
} from '@/db/incomes';
import {
  getLastVehicleId,
  setLastVehicleId,
  type OdometerUnit,
} from '@/db/settings';
import { getVehicles, type Vehicle } from '@/db/vehicles';
import { formatKm, formatMoney } from '@/utils/format';
import { useAppTranslation } from '@/i18n/useAppTranslation';

export default function IncomesScreen() {
  const router = useRouter();
  const db = useSQLiteContext();
  const { palette } = useAppTheme();
  const { t, isRTL } = useAppTranslation();
  useSettingsSnapshot();
  const insets = useSafeAreaInsets();
  const params = useLocalSearchParams<{ vehicleId?: string }>();

  const [vehicles, setVehicles] = useState<Vehicle[]>([]);
  const [selectedId, setSelectedId] = useState<number | null>(null);
  const [incomes, setIncomes] = useState<Income[]>([]);
  const [drivers, setDrivers] = useState<Driver[]>([]);
  const [unit, setUnit] = useState<OdometerUnit | undefined>(undefined);
  const [loading, setLoading] = useState(true);

  useFocusEffect(
    useCallback(() => {
      let active = true;
      async function load() {
        const list = await getVehicles(db);
        if (!active) return;
        setVehicles(list);
        const last = await getLastVehicleId(db);
        if (!active) return;
        const requested =
          params.vehicleId != null ? Number(params.vehicleId) : null;
        const resolved =
          requested != null && list.some((v) => v.id === requested)
            ? requested
            : last != null && list.some((v) => v.id === last)
              ? last
              : (list[0]?.id ?? null);
        setSelectedId(resolved);
        const vehicle = list.find((v) => v.id === resolved) ?? null;
        setUnit(vehicle?.odometerUnit);
        const [rows, driverList] = await Promise.all([
          resolved != null ? getIncomes(db, resolved) : Promise.resolve([]),
          getDrivers(db),
        ]);
        if (!active) return;
        setIncomes(rows);
        setDrivers(driverList);
        setLoading(false);
      }
      load();
      return () => {
        active = false;
      };
    }, [db, params.vehicleId]),
  );

  function handleSelectVehicle(id: number) {
    setSelectedId(id);
    void setLastVehicleId(db, id);
    setLoading(true);
    getIncomes(db, id).then((rows) => {
      setIncomes(rows);
      setLoading(false);
    });
  }

  function openForm(id?: number) {
    router.push(
      id != null
        ? { pathname: '/income-form', params: { id: String(id) } }
        : {
            pathname: '/income-form',
            params:
              selectedId != null
                ? { vehicleId: String(selectedId) }
                : undefined,
          },
    );
  }

  function handleDelete(income: Income) {
    Alert.alert(
      t('common.dialog.deleteRecordTitle'),
      t('common.dialog.deleteRecordMessage', {
        type: t('maintenance.income.title'),
      }),
      [
        { text: t('common.cancel'), style: 'cancel' },
        {
          text: t('common.delete'),
          style: 'destructive',
          onPress: async () => {
            await deleteIncome(db, income.id);
            setIncomes((prev) => prev.filter((item) => item.id !== income.id));
          },
        },
      ],
    );
  }

  const totals = summarizeIncomes(incomes);
  const driverName = (id: number | null) =>
    id == null ? null : (drivers.find((d) => d.id === id)?.name ?? null);

  return (
    <SafeAreaView edges={['top']} className="flex-1 bg-background">
      <View className="px-4">
        <ScreenHeader
          title={t('maintenance.income.title')}
          vehicles={vehicles}
          selectedId={selectedId}
          onSelectVehicle={handleSelectVehicle}
          leading={
            <Pressable
              accessibilityRole="button"
              accessibilityLabel={t('common.back')}
              onPress={() =>
                router.canGoBack() ? router.back() : router.replace('/')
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
          }
        />
      </View>

      {loading ? (
        <View className="flex-1 items-center justify-center">
          <ActivityIndicator color={palette.brand} size="large" />
        </View>
      ) : (
        <FlatList
          data={incomes}
          keyExtractor={(item) => String(item.id)}
          contentContainerStyle={{ padding: 16, paddingBottom: 24, gap: 12 }}
          ListEmptyComponent={
            <View className="items-center gap-2 px-8 py-24">
              <Ionicons name="cash" size={40} color={palette.foregroundMuted} />
              <Text className="font-sans-semibold text-lg text-foreground">
                {t('maintenance.income.emptyTitle')}
              </Text>
              <Text className="text-center font-sans text-sm text-foreground-muted">
                {t('maintenance.income.emptyHint')}
              </Text>
            </View>
          }
          renderItem={({ item }) => {
            const driver = driverName(item.driverId);
            return (
              <SwipeableRow onDelete={() => handleDelete(item)}>
                <Pressable
                  accessibilityRole="button"
                  onPress={() => openForm(item.id)}
                  className="flex-row items-center gap-3 rounded-2xl border border-border bg-card p-4 active:opacity-80"
                >
                  <View className="h-11 w-11 items-center justify-center rounded-full bg-live/15">
                    <Ionicons name="cash" size={20} color={palette.live} />
                  </View>
                  <View className="flex-1 gap-0.5">
                    <Text className="font-sans-semibold text-base text-foreground">
                      {item.description ?? item.source}
                    </Text>
                    <Text className="font-mono text-xs text-foreground-muted">
                      {[
                        item.source,
                        driver,
                        item.odometer != null
                          ? formatKm(item.odometer, unit)
                          : null,
                        item.date,
                      ]
                        .filter(Boolean)
                        .join(' · ')}
                    </Text>
                  </View>
                  <Text className="font-mono-semibold text-lg text-live">
                    {formatMoney(item.amount)}
                  </Text>
                </Pressable>
              </SwipeableRow>
            );
          }}
        />
      )}

      {/* Footer: income totals plus the primary add action */}
      <View
        className="border-t border-border bg-card px-4 pt-3"
        style={{ paddingBottom: Math.max(insets.bottom, 12) }}
      >
        <View className="flex-row gap-3">
          <View className="flex-1">
            <Text className="font-sans-medium text-xs uppercase tracking-wider text-foreground-muted">
              {t('maintenance.income.totalIncome')}
            </Text>
            <Text className="mt-0.5 font-mono-semibold text-lg text-live">
              {formatMoney(totals.total)}
            </Text>
          </View>
          <View className="flex-1">
            <Text className="font-sans-medium text-xs uppercase tracking-wider text-foreground-muted">
              {t('maintenance.income.perTrip')}
            </Text>
            <Text className="mt-0.5 font-mono-semibold text-lg text-teal">
              {totals.perTrip != null ? formatMoney(totals.perTrip) : '—'}
            </Text>
          </View>
        </View>
        <Pressable
          accessibilityRole="button"
          accessibilityLabel={t('maintenance.income.add')}
          onPress={() => openForm()}
          className="mt-3 flex-row items-center justify-center gap-2 rounded-2xl bg-brand py-3.5 active:opacity-90"
        >
          <Ionicons name="add" size={20} color={palette.onBrand} />
          <Text className="font-sans-semibold text-base text-on-brand">
            {t('maintenance.income.add')}
          </Text>
        </Pressable>
      </View>
    </SafeAreaView>
  );
}
