import { BrandText as Text } from '@/components/brand-text';
import { resolveGarageSelection } from '@/lib/garage-selection';
import { setLastVehicleId } from '@/db/settings';
import { useSession } from '@/context/session';
import { useVehicleDeletion } from '@/hooks/useVehicleDeletion';
import Ionicons from '@expo/vector-icons/Ionicons';
import { useFocusEffect, useLocalSearchParams, useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useCallback, useRef, useState } from 'react';
import { ActivityIndicator, Pressable, ScrollView, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';

import { KpiCard } from '@/components/kpi-card';
import { ScreenHeader } from '@/components/screen-header';
import { useAppTheme, useSettingsSnapshot } from '@/context/settings';
import { getVehicles, type Vehicle } from '@/db/vehicles';
import { getFleetSummary, type FleetRow, type FleetSummary } from '@/db/fleet';
import { formatKm, formatMoney } from '@/utils/format';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import { useScaledFontSize } from '@/hooks/useDynamicType';
import { appVersionLabel } from '@/utils/app-version';

function monthStartISO(): string {
  const now = new Date();
  return `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}-01`;
}

/** Stable empty collections, so memo dependencies never change identity. */
const EMPTY_ROWS: FleetSummary['rows'] = [];

function unitLabel(unit: string | null | undefined): string {
  switch (unit) {
    case 'mi':
      return 'mi';
    case 'hours':
      return 'hr';
    default:
      return 'km';
  }
}

type VehicleRowProps = {
  vehicle: Vehicle;
  row: FleetRow;
  onDelete: (vehicle: Vehicle) => void;
  onSelect: (vehicle: Vehicle) => void;
};

function VehicleRow({ vehicle, row, onDelete, onSelect }: VehicleRowProps) {
  const router = useRouter();
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const { can } = useSession();
  const net = row.periodIncome - row.periodSpend;
  const unit = unitLabel(row.odometerUnit);

  // Dynamic Type scaled font sizes
  const vehicleNameSize = useScaledFontSize(16, { max: 20 }); // base -> lg max
  const vehicleDetailSize = useScaledFontSize(11, { max: 13 }); // xs -> sm max
  const netSize = useScaledFontSize(18, { max: 22 }); // lg -> xl max
  const metricLabelSize = useScaledFontSize(11, { max: 13 }); // xs -> sm max
  const metricValueSize = useScaledFontSize(13, { max: 16 }); // sm -> base max
  const badgeSize = useScaledFontSize(10, { max: 12 }); // smaller than xs
  const reminderSize = useScaledFontSize(10, { max: 12 }); // smaller than xs

  return (
    <View className="gap-3 rounded-3xl border border-border bg-card p-4">
      <Pressable
        accessibilityRole="button"
        onPress={() => onSelect(vehicle)}
        className="active:opacity-80"
      >
        <View className="flex-row items-center gap-3">
          <View className="flex-1">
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
                <Text
                  style={{ fontSize: vehicleNameSize }}
                  className="font-sans-semibold text-foreground"
                >
                  {row.name ?? `${row.make} ${row.model}`}
                </Text>
                <Text
                  style={{ fontSize: vehicleDetailSize }}
                  className="font-sans text-foreground-muted"
                >
                  {[
                    (row.driverNames.length > 0
                      ? row.driverNames.join(' · ')
                      : row.driverName) ?? t('maintenance.fleet.unassigned'),
                    formatKm(row.odometer, row.odometerUnit),
                  ].join(' · ')}
                </Text>
              </View>
            </View>
          </View>
          <View className="flex-1">
            <Text
              style={{ fontSize: netSize }}
              className="text-right font-mono-semibold text-foreground"
            >
              {formatMoney(net)}
            </Text>
          </View>
        </View>

        <View className="mt-3 flex-row gap-3">
          <View className="flex-1 rounded-xl bg-background p-2">
            <Text
              style={{ fontSize: metricLabelSize }}
              className="font-sans text-foreground-muted"
            >
              {t('maintenance.fleet.income')}
            </Text>
            <Text
              style={{ fontSize: metricValueSize }}
              className="font-mono text-live"
            >
              {formatMoney(row.periodIncome)}
            </Text>
          </View>
          <View className="flex-1 rounded-xl bg-background p-2">
            <Text
              style={{ fontSize: metricLabelSize }}
              className="font-sans text-foreground-muted"
            >
              {t('maintenance.fleet.spend')}
            </Text>
            <Text
              style={{ fontSize: metricValueSize }}
              className="font-mono text-amber"
            >
              {formatMoney(row.periodSpend)}
            </Text>
          </View>
          <View className="flex-1 rounded-xl bg-background p-2">
            <Text
              style={{ fontSize: metricLabelSize }}
              className="font-sans text-foreground-muted"
            >
              {t('maintenance.fleet.costPerUnit', { unit })}
            </Text>
            <Text
              style={{ fontSize: metricValueSize }}
              className="font-mono text-foreground-muted"
            >
              {row.costPerUnit > 0 ? formatMoney(row.costPerUnit) : '—'}
            </Text>
          </View>
        </View>

        <View className="mt-3 flex-row flex-wrap gap-2">
          {row.openReminders > 0 ? (
            <View className="flex-row items-center gap-1 rounded-full bg-brand/15 px-2 py-0.5">
              <Ionicons name="notifications" size={12} color={palette.brand} />
              <Text
                style={{ fontSize: reminderSize }}
                className="font-sans text-brand"
              >
                {t('maintenance.fleet.remindersDue', {
                  count: row.openReminders,
                })}
              </Text>
            </View>
          ) : null}
          {row.lastServiceDate ? (
            <View className="rounded-full bg-background-elevated px-2 py-0.5">
              <Text
                style={{ fontSize: badgeSize }}
                className="font-sans text-foreground-muted"
              >
                {t('maintenance.fleet.lastService', {
                  date: row.lastServiceDate,
                })}
              </Text>
            </View>
          ) : null}
        </View>
      </Pressable>

      <View className="flex-row gap-2 border-t border-border pt-3">
        {[
          {
            key: 'view',
            icon: 'eye-outline' as const,
            label: t('vehicles.garageActions.view'),
            allowed: true,
            action: () =>
              router.push({
                pathname: '/vehicle/[id]',
                params: { id: String(vehicle.id) },
              }),
          },
          {
            key: 'select',
            icon: 'checkmark-circle-outline' as const,
            label: t('common.listSelect.select'),
            allowed: true,
            action: () => onSelect(vehicle),
          },
          {
            key: 'edit',
            icon: 'create-outline' as const,
            label: t('common.edit'),
            allowed: can('edit'),
            action: () =>
              router.push({
                pathname: '/vehicle-form',
                params: { id: String(vehicle.id) },
              }),
          },
          {
            key: 'delete',
            icon: 'trash-outline' as const,
            label: t('common.delete'),
            allowed: can('delete'),
            action: () => onDelete(vehicle),
          },
        ]
          .filter((action) => action.allowed)
          .map((action) => (
            <Pressable
              key={action.key}
              accessibilityRole="button"
              accessibilityLabel={`${action.label}: ${row.name ?? vehicle.make}`}
              onPress={action.action}
              className="min-h-12 flex-1 items-center justify-center gap-1 rounded-xl bg-background-elevated py-2"
            >
              <Ionicons
                name={action.icon}
                size={21}
                color={action.key === 'delete' ? palette.danger : palette.brand}
              />
              <Text
                className={`font-sans-semibold text-xs ${action.key === 'delete' ? 'text-danger' : 'text-foreground'}`}
              >
                {action.label}
              </Text>
            </Pressable>
          ))}
      </View>
    </View>
  );
}

export default function GarageScreen() {
  const router = useRouter();
  const { pickerId } = useLocalSearchParams<{ pickerId?: string }>();
  const selecting = useRef(false);
  const db = useSQLiteContext();

  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  useSettingsSnapshot();
  async function selectVehicle(vehicle: Vehicle) {
    if (selecting.current) return;
    selecting.current = true;
    try {
      await setLastVehicleId(db, vehicle.id);
      if (resolveGarageSelection(pickerId, vehicle)) router.back();
      else router.navigate('/');
    } finally {
      selecting.current = false;
    }
  }

  const [vehicles, setVehicles] = useState<Vehicle[]>([]);
  const [summary, setSummary] = useState<FleetSummary | null>(null);
  const [loading, setLoading] = useState(true);
  const [loadFailed, setLoadFailed] = useState(false);
  const [retry, setRetry] = useState(0);

  const { requestDelete, deletionDialog } = useVehicleDeletion(async () => {
    const [list, next] = await Promise.all([
      getVehicles(db),
      getFleetSummary(db, monthStartISO()),
    ]);
    setVehicles(list);
    setSummary(next);
  });

  useFocusEffect(
    useCallback(() => {
      let active = true;
      async function load() {
        setLoading(true);
        setLoadFailed(false);
        try {
          const [list, next] = await Promise.all([
            getVehicles(db),
            getFleetSummary(db, monthStartISO()),
          ]);
          if (active) {
            setVehicles(list);
            setSummary(next);
          }
        } catch (error) {
          console.error('Garage data load failed:', error);
          if (active) setLoadFailed(true);
        } finally {
          if (active) setLoading(false);
        }
      }
      void load();
      return () => {
        active = false;
      };
      // A retry deliberately restarts this focus effect and cancels its old read.
      // eslint-disable-next-line react-hooks/exhaustive-deps
    }, [db, retry]),
  );

  /**
   * Nullable reads are resolved HERE, in the component body, not inside the
   * JSX. The React Compiler hoists JSX-level optional chains into its memo
   * block and rewrites `summary?.rows` into `summary.rows`, which throws on
   * the first render when `summary` is still null. Resolving to a stable
   * module-level empty array first keeps the memo dependency non-nullable.
   */
  const totals = summary?.totals ?? null;
  const summaryRows = summary?.rows ?? EMPTY_ROWS;

  return (
    <SafeAreaView edges={['top', 'bottom']} className="flex-1 bg-background">
      {deletionDialog}
      <View className="px-4">
        {/* The shared header, so the back button sits on the leading edge
            here too, exactly as it does on every other screen. */}
        <ScreenHeader
          title={t('vehicles.detail.garage')}
          subtitle={t('maintenance.fleet.subtitle')}
          backTo="/settings"
          actions={
            <Pressable
              accessibilityRole="button"
              accessibilityLabel={t('maintenance.fleet.report')}
              onPress={() =>
                router.push({
                  pathname: '/reports',
                  params: { tab: 'general' },
                })
              }
              hitSlop={8}
              className="rounded-full border border-border bg-background-elevated px-3 py-2 active:opacity-80"
            >
              <Text className="font-sans-semibold text-sm text-foreground">
                {t('maintenance.fleet.report')}
              </Text>
            </Pressable>
          }
        />
      </View>

      {loadFailed ? (
        <View className="flex-1 items-center justify-center gap-4 px-8">
          <Text className="text-center font-sans text-foreground-muted">
            {t('vehicles.garageLoadFailed')}
          </Text>
          <Pressable
            accessibilityRole="button"
            onPress={() => setRetry((value) => value + 1)}
            className="rounded-2xl bg-brand px-6 py-3"
          >
            <Text className="font-sans-semibold text-on-brand">
              {t('common.retry')}
            </Text>
          </Pressable>
        </View>
      ) : loading || !totals ? (
        <View className="flex-1 items-center justify-center">
          <ActivityIndicator color={palette.brand} size="large" />
        </View>
      ) : (
        <ScrollView contentContainerClassName="gap-4 px-4 pb-24 pt-1">
          {/* Fleet summary cards - bullet charts (performance vs target) */}
          <View className="flex-row gap-3">
            <KpiCard
              icon="trending-up"
              label={t('maintenance.fleet.monthNet')}
              value={totals.net}
              target={0}
              ranges={[
                -Math.abs(totals.periodIncome || 1000) * 0.5,
                0,
                Math.max(Math.abs(totals.periodIncome || 1000) * 2, 1000),
              ]}
              rangeLabels={[
                t('maintenance.fleet.ranges.net.loss'),
                t('maintenance.fleet.ranges.net.breakEven'),
                t('maintenance.fleet.ranges.net.profit'),
              ]}
              targetLabel={t('maintenance.fleet.ranges.net.breakEven')}
              formatValue={(value) => formatMoney(value)}
            />
            <KpiCard
              icon="notifications"
              label={t('maintenance.fleet.openReminders')}
              value={totals.openReminders}
              target={0}
              ranges={[0, 2, 10]}
              rangeLabels={[
                t('maintenance.fleet.ranges.reminders.clear'),
                t('maintenance.fleet.ranges.reminders.dueSoon'),
                t('maintenance.fleet.ranges.reminders.overdue'),
              ]}
              targetLabel={t('maintenance.fleet.ranges.reminders.clear')}
              lowerIsBetter
            />
          </View>

          {/* Vehicle list */}
          {vehicles.length === 0 ? (
            <View className="items-center gap-2 px-8 py-24">
              <Ionicons name="bus" size={40} color={palette.foregroundMuted} />
              <Text className="font-sans-semibold text-lg text-foreground">
                {t('maintenance.fleet.emptyTitle')}
              </Text>
              <Text className="text-center font-sans text-sm text-foreground-muted">
                {t('maintenance.fleet.emptyHint')}
              </Text>
              <Pressable
                accessibilityRole="button"
                onPress={() => router.push('/vehicle-form')}
                className="mt-6 items-center rounded-2xl bg-brand px-6 py-3.5 active:opacity-90"
              >
                <Text className="font-sans-semibold text-base text-on-brand">
                  {t('vehicles.addCar')}
                </Text>
              </Pressable>
            </View>
          ) : (
            <>
              {summaryRows.map((row) => {
                const vehicle = vehicles.find((v) => v.id === row.vehicleId);
                if (!vehicle) {
                  return null;
                }
                return (
                  <VehicleRow
                    key={row.vehicleId}
                    vehicle={vehicle}
                    row={row}
                    onDelete={requestDelete}
                    onSelect={(vehicle) => void selectVehicle(vehicle)}
                  />
                );
              })}
              {/* Add vehicle button */}
              <Pressable
                accessibilityRole="button"
                onPress={() => router.push('/vehicle-form')}
                className="mt-4 flex-row items-center justify-center gap-2 rounded-2xl bg-brand py-4 active:opacity-90"
              >
                <Ionicons name="add" size={20} color="#12161A" />
                <Text className="font-sans-semibold text-base text-on-brand">
                  {t('vehicles.addCar')}
                </Text>
              </Pressable>
            </>
          )}
        </ScrollView>
      )}

      {/* Footer */}
      <View className="mt-10 px-4 pb-16">
        <View className="h-px w-full bg-border" />
        <View className="mt-6 flex-row items-center justify-center gap-4 px-4">
          <Text className="font-sans text-xs text-foreground-muted">
            {t('common.appName')}
          </Text>
          <Text className="font-sans text-xs text-foreground-muted">
            {appVersionLabel()}
          </Text>
        </View>
      </View>
    </SafeAreaView>
  );
}
