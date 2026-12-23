import { useFocusTask } from '@/hooks/useFocusTask';
import { LoadError } from '@/components/load-error';
import { BrandText as Text } from '@/components/brand-text';
/**
 * Insurance & policy tracking — list.
 *
 * Vehicle-scoped with an explicit "All vehicles" scope, mirroring the Reports
 * Center: a specific vehicle is picked with the `ScreenHeader` dropdown, and
 * the fleet-wide scope is a chip beside it. `VehicleDropdown` renders `null`
 * when nothing is selected, so that chip is also the only way BACK into the
 * fleet scope — which is the same reason the Reports Center needed its own
 * control.
 *
 * Everything shown here is DERIVED, never the stored `status`: an `active`
 * policy whose end date has passed reads as expired, and an `active` policy
 * expiring inside the warning window reads as expiring soon. The chip and the
 * sort both run off `effectiveStatus`, so they cannot disagree.
 */
import Ionicons from '@expo/vector-icons/Ionicons';
import { useLocalSearchParams, useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useCallback, useMemo, useRef, useState } from 'react';
import {
  ActivityIndicator,
  Alert,
  FlatList,
  Pressable,
  View,
  type AlertButton,
} from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';

import { EmptyScreen } from '@/components/empty-screen';
import { Fab } from '@/components/fab';
import { ScreenHeader } from '@/components/screen-header';
import { SwipeableRow } from '@/components/swipeable-row';
import { useAppTheme, useSettingsSnapshot } from '@/context/settings';
import { useSession } from '@/context/session';
import {
  cancelInsurancePolicy,
  daysUntilExpiry,
  deleteInsurancePolicy,
  effectiveStatus,
  getInsurancePolicies,
  summarizeInsurancePolicies,
  type InsurancePolicy,
  type InsuranceSummary,
} from '@/db/insurance';
import { getLastVehicleId, setLastVehicleId } from '@/db/settings';
import { getVehicles, type Vehicle } from '@/db/vehicles';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import type { Palette } from '@/lib/theme';
import { formatMoney, ltrIsolate } from '@/utils/format';
import { appVersionLabel } from '@/utils/app-version';

/** Matches the `soonDays` default the data layer summarises with. */
const SOON_DAYS = 30;

/** Shown in place of a money figure that does not exist yet. */
const DASH = '—';

type StatusView = { color: string; labelKey: string };

/**
 * Chip colour + label key for one policy.
 *
 * `active` splits in two: inside the warning window the policy is amber, not
 * green, because that is the state the user is meant to act on. Cancelled is
 * muted rather than danger — it is a deliberate, preserved state.
 */
function statusView(policy: InsurancePolicy, palette: Palette): StatusView {
  const status = effectiveStatus(policy);
  const remaining = daysUntilExpiry(policy);
  if (status === 'cancelled') {
    return {
      color: palette.foregroundMuted,
      labelKey: 'insurance.status.cancelled',
    };
  }
  if (status === 'expired') {
    return { color: palette.danger, labelKey: 'insurance.status.expired' };
  }
  if (status === 'pending') {
    return { color: palette.teal, labelKey: 'insurance.status.pending' };
  }
  if (remaining != null && remaining >= 0 && remaining <= SOON_DAYS) {
    return { color: palette.amber, labelKey: 'insurance.status.expiringSoon' };
  }
  return { color: palette.live, labelKey: 'insurance.status.active' };
}

/**
 * Sort buckets, most urgent first: expiring soon, then live, then pending,
 * then expired, then cancelled.
 */
function sortRank(policy: InsurancePolicy): number {
  const status = effectiveStatus(policy);
  if (status === 'cancelled') return 4;
  if (status === 'expired') return 3;
  if (status === 'pending') return 2;
  const remaining = daysUntilExpiry(policy);
  if (remaining != null && remaining >= 0 && remaining <= SOON_DAYS) return 0;
  return 1;
}

function Tile({
  label,
  value,
  tone,
}: {
  label: string;
  value: string;
  tone: string;
}) {
  return (
    <View className="flex-1 gap-0.5 rounded-2xl border border-border bg-card px-3 py-3">
      <Text
        numberOfLines={2}
        className="font-sans-medium text-[11px] uppercase tracking-wide text-foreground-muted"
      >
        {label}
      </Text>
      <Text
        numberOfLines={1}
        adjustsFontSizeToFit
        minimumFontScale={0.7}
        className="font-mono-semibold text-lg"
        style={{ color: tone }}
      >
        {value}
      </Text>
    </View>
  );
}

export default function InsuranceScreen() {
  const router = useRouter();
  const db = useSQLiteContext();
  const { palette } = useAppTheme();
  const { t, isRTL } = useAppTranslation();
  const { can } = useSession();
  useSettingsSnapshot();
  const params = useLocalSearchParams<{ vehicleId?: string }>();

  const canCreate = can('create');
  const canEdit = can('edit');
  const canDelete = can('delete');

  const [vehicles, setVehicles] = useState<Vehicle[]>([]);
  const appliedRoute = useRef<string | undefined>(undefined);
  const [scopeId, setScopeId] = useState<number | null | undefined>(undefined);
  const [policies, setPolicies] = useState<InsurancePolicy[]>([]);
  const [summary, setSummary] = useState<InsuranceSummary | null>(null);

  const loadInsurance = useCallback(
    async (isCurrent: () => boolean) => {
      const [list, last] = await Promise.all([
        getVehicles(db),
        getLastVehicleId(db),
      ]);
      const requested =
        params.vehicleId != null ? Number(params.vehicleId) : last;
      const routeChanged = params.vehicleId !== appliedRoute.current;
      const wanted =
        routeChanged || scopeId === undefined ? requested : scopeId;
      const resolved =
        !routeChanged && scopeId === null
          ? null
          : list.some((v) => v.id === wanted)
            ? wanted
            : (list[0]?.id ?? null);
      const rows = await getInsurancePolicies(db, resolved);
      const totals = summarizeInsurancePolicies(rows, SOON_DAYS);
      if (!isCurrent()) return;
      appliedRoute.current = params.vehicleId;
      setVehicles(list);
      setScopeId(resolved);
      setPolicies(rows);
      setSummary(totals);
    },
    [db, scopeId, params.vehicleId],
  );
  const {
    loading,
    failed,
    retry,
    refresh: loadPolicies,
  } = useFocusTask(loadInsurance);

  const sorted = useMemo(() => {
    const far = Number.MAX_SAFE_INTEGER;
    const remainingOf = (policy: InsurancePolicy) => {
      const days = daysUntilExpiry(policy);
      return days == null ? far : days;
    };
    return [...policies].sort((a, b) => {
      const rank = sortRank(a) - sortRank(b);
      if (rank !== 0) {
        return rank;
      }
      const left = remainingOf(a);
      const right = remainingOf(b);
      if (left !== right) {
        return left - right;
      }
      return b.id - a.id;
    });
  }, [policies]);

  function handleSelectVehicle(id: number) {
    setScopeId(id);
    void setLastVehicleId(db, id).catch(() => {});
  }

  /**
   * The fleet scope. Remembered through `setLastVehicleId`, which every other
   * screen already uses to keep the scoped vehicle, so returning to a vehicle
   * restores the one the user was last looking at instead of the first one.
   */
  async function toggleAllVehicles() {
    if (scopeId != null) {
      await setLastVehicleId(db, scopeId);
      setScopeId(null);
      return;
    }
    const last = await getLastVehicleId(db);
    const restored =
      last != null && vehicles.some((v) => v.id === last)
        ? last
        : (vehicles[0]?.id ?? null);
    setScopeId(restored);
    if (restored != null) {
      void setLastVehicleId(db, restored).catch(() => {});
    }
  }

  function openForm(id?: number) {
    router.push(
      id != null
        ? { pathname: '/insurance-form', params: { id: String(id) } }
        : {
            pathname: '/insurance-form',
            params:
              scopeId != null ? { vehicleId: String(scopeId) } : undefined,
          },
    );
  }

  function confirmCancel(policy: InsurancePolicy) {
    Alert.alert(
      t('insurance.list.cancelTitle'),
      t('insurance.list.cancelMessage', { provider: policy.provider }),
      [
        { text: t('common.cancel'), style: 'cancel' },
        {
          text: t('insurance.list.cancelPolicy'),
          onPress: () => {
            void cancelInsurancePolicy(db, policy.id).then(loadPolicies);
          },
        },
      ],
    );
  }

  function confirmDelete(policy: InsurancePolicy) {
    Alert.alert(
      t('insurance.list.deleteTitle'),
      t('insurance.list.deleteMessage', { provider: policy.provider }),
      [
        { text: t('common.cancel'), style: 'cancel' },
        {
          text: t('common.delete'),
          style: 'destructive',
          onPress: () => {
            void deleteInsurancePolicy(db, policy.id).then(loadPolicies);
          },
        },
      ],
    );
  }

  /**
   * Long-press menu.
   *
   * Cancelling comes FIRST: renewal history is the point of the module, so a
   * live policy should be cancelled rather than deleted. A hard delete stays in
   * the same menu, behind a confirmation, for cleaning up a mis-entry.
   */
  function promptActions(policy: InsurancePolicy) {
    const status = effectiveStatus(policy);
    const cancellable =
      canEdit && (status === 'active' || status === 'pending');
    if (!cancellable && !canDelete) {
      return;
    }
    const buttons: AlertButton[] = [];
    if (cancellable) {
      buttons.push({
        text: t('insurance.list.cancelPolicy'),
        onPress: () => confirmCancel(policy),
      });
    }
    if (canDelete) {
      buttons.push({
        text: t('common.delete'),
        style: 'destructive',
        onPress: () => confirmDelete(policy),
      });
    }
    buttons.push({ text: t('common.cancel'), style: 'cancel' });
    Alert.alert(policy.provider, undefined, buttons);
  }

  /**
   * A premium total of zero means "no active policy", not "free cover", so the
   * money tiles show an em dash until at least one policy is in force. A null
   * cheapest premium is the same case and is never rendered as 0.
   */
  const hasActive = (summary?.activeCount ?? 0) > 0;
  const moneyTone = hasActive ? palette.foreground : palette.foregroundMuted;
  const annualPremium = hasActive
    ? formatMoney(summary?.activeAnnualPremium ?? 0)
    : DASH;
  const cheapestPremium =
    summary?.cheapestActivePremium != null
      ? formatMoney(summary.cheapestActivePremium)
      : DASH;

  return (
    <SafeAreaView edges={['top', 'bottom']} className="flex-1 bg-background">
      <View className="px-4">
        <ScreenHeader
          title={t('insurance.title')}
          vehicles={vehicles}
          selectedId={scopeId}
          onSelectVehicle={handleSelectVehicle}
          backTo="/settings"
          actions={
            <Pressable
              accessibilityRole="button"
              accessibilityState={{ selected: scopeId == null }}
              accessibilityLabel={t('insurance.list.allVehicles')}
              onPress={() => void toggleAllVehicles()}
              hitSlop={8}
              className={`flex-row items-center gap-1.5 rounded-full border py-2 active:opacity-80 ${
                isRTL ? 'pl-2.5 pr-3' : 'pl-3 pr-2.5'
              } ${
                scopeId == null
                  ? 'border-brand bg-brand'
                  : 'border-border bg-card'
              }`}
            >
              <Ionicons
                name="albums-outline"
                size={16}
                color={
                  scopeId == null ? palette.onBrand : palette.foregroundMuted
                }
              />
              <Text
                numberOfLines={1}
                className={`font-sans-semibold text-sm ${
                  scopeId == null ? 'text-on-brand' : 'text-foreground'
                }`}
              >
                {t('insurance.list.allVehicles')}
              </Text>
            </Pressable>
          }
        />
      </View>

      {failed ? (
        <LoadError onRetry={retry} />
      ) : loading ? (
        <View className="flex-1 items-center justify-center">
          <ActivityIndicator color={palette.brand} size="large" />
        </View>
      ) : vehicles.length === 0 ? (
        <EmptyScreen
          title={t('insurance.list.noVehiclesTitle')}
          description={t('insurance.list.noVehiclesHint')}
        />
      ) : sorted.length === 0 ? (
        <EmptyScreen
          title={t('insurance.list.emptyTitle')}
          description={t('insurance.list.emptyHint')}
        />
      ) : (
        <FlatList
          data={sorted}
          keyExtractor={(item) => String(item.id)}
          contentContainerStyle={{ padding: 16, paddingBottom: 120, gap: 12 }}
          ListHeaderComponent={
            <View className="gap-3 pb-2">
              <View className="flex-row gap-3">
                <Tile
                  label={t('insurance.list.activePolicies')}
                  value={String(summary?.activeCount ?? 0)}
                  tone={palette.live}
                />
                <Tile
                  label={t('insurance.list.expiringSoon')}
                  value={String(summary?.expiringSoonCount ?? 0)}
                  tone={palette.amber}
                />
              </View>
              <View className="flex-row gap-3">
                <Tile
                  label={t('insurance.list.annualPremium')}
                  value={annualPremium}
                  tone={moneyTone}
                />
                <Tile
                  label={t('insurance.list.cheapestPremium')}
                  value={cheapestPremium}
                  tone={moneyTone}
                />
              </View>
            </View>
          }
          renderItem={({ item }) => {
            const tone = statusView(item, palette);
            const status = effectiveStatus(item);
            const remaining = daysUntilExpiry(item);
            const dateRange = ltrIsolate(
              `${item.startDate} – ${item.endDate ?? t('insurance.list.openEnded')}`,
            );
            /**
             * Countdown only where it means something: an expired policy says
             * how long ago it lapsed, an in-force one says how long is left. A
             * cancelled policy gets neither — its chip already tells the story.
             */
            const countdownDays =
              status === 'expired'
                ? remaining
                : status === 'active' &&
                    remaining != null &&
                    remaining >= 0 &&
                    remaining <= SOON_DAYS
                  ? remaining
                  : null;
            const countdown =
              countdownDays == null ? null : (
                <Text
                  className="font-mono-semibold text-[11px]"
                  style={{
                    color:
                      status === 'expired' ? palette.danger : palette.amber,
                  }}
                >
                  {countdownDays >= 0
                    ? t('insurance.list.daysLeft', { days: countdownDays })
                    : t('insurance.list.daysAgo', {
                        days: Math.abs(countdownDays),
                      })}
                </Text>
              );
            return (
              <SwipeableRow onDelete={() => confirmDelete(item)}>
                <Pressable
                  accessibilityRole="button"
                  accessibilityLabel={item.provider}
                  onPress={() => openForm(item.id)}
                  onLongPress={() => promptActions(item)}
                  className="gap-2 rounded-2xl border border-border bg-card p-4 active:opacity-80"
                >
                  <View className="flex-row items-center gap-3">
                    <View
                      className="h-11 w-11 items-center justify-center rounded-full"
                      style={{ backgroundColor: `${tone.color}1F` }}
                    >
                      <Ionicons
                        name="shield-checkmark-outline"
                        size={20}
                        color={tone.color}
                      />
                    </View>
                    <View className="flex-1 gap-0.5">
                      <Text
                        className="font-sans-semibold text-base text-foreground"
                        numberOfLines={1}
                      >
                        {item.provider}
                      </Text>
                      <Text
                        className="font-mono text-xs text-foreground-muted"
                        numberOfLines={1}
                      >
                        {ltrIsolate(
                          [
                            item.policyNumber,
                            t(`insurance.type.${item.policyType}`, {
                              defaultValue: item.policyType,
                            }),
                          ]
                            .filter(Boolean)
                            .join(' · '),
                        )}
                      </Text>
                    </View>
                    <Text className="font-mono-semibold text-lg text-foreground">
                      {formatMoney(item.premium)}
                    </Text>
                  </View>
                  <View className="flex-row items-center justify-between gap-2">
                    <View className="flex-row items-center gap-2">
                      <View
                        className="rounded-full px-2 py-0.5"
                        style={{ backgroundColor: `${tone.color}1F` }}
                      >
                        <Text
                          className="font-mono-semibold text-[11px]"
                          style={{ color: tone.color }}
                        >
                          {t(tone.labelKey)}
                        </Text>
                      </View>
                      {countdown}
                    </View>
                    <Text
                      numberOfLines={1}
                      className="flex-1 font-mono text-xs text-foreground-muted"
                    >
                      {dateRange}
                    </Text>
                  </View>
                </Pressable>
              </SwipeableRow>
            );
          }}
        />
      )}

      {canCreate ? (
        <Fab onPress={() => openForm()} icon="shield-checkmark-outline" />
      ) : null}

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
