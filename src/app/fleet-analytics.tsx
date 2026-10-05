import Ionicons from '@expo/vector-icons/Ionicons';
import { useFocusEffect } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useCallback, useEffect, useState } from 'react';
import { Pressable, ScrollView, Text, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';

import { BarChart, type BarChartPoint } from '@/components/charts/bar-chart';
import { LineChart, type LineChartPoint } from '@/components/charts/line-chart';
import { DonutChart, type DonutSlice } from '@/components/charts/donut-chart';
import { SearchPanel } from '@/components/search-panel';
import { ScreenHeader } from '@/components/screen-header';
import { useAppTheme, useSettingsSnapshot } from '@/context/settings';
import { getExpenses, type Expense } from '@/db/expenses';
import { getFuelLogs, type FuelLog } from '@/db/fuelLogs';
import {
  getMaintenanceRecords,
  type MaintenanceRecord,
} from '@/db/maintenance';
import { getDrivers, type Driver } from '@/db/drivers';
import { getIncomes, summarizeIncomes, type Income } from '@/db/incomes';
import { getRoutes, routeNet, type Route } from '@/db/routes';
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
import { formatEfficiency, formatKm, formatMoney } from '@/utils/format';
import { getActiveLocaleTag } from '@/i18n/formatting';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import { chartColors } from '@/lib/theme';

function shortMonthLabel(monthIndex: number): string {
  try {
    return new Intl.DateTimeFormat(getActiveLocaleTag(), {
      month: 'short',
    }).format(new Date(2026, monthIndex, 1));
  } catch {
    return (
      [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ][monthIndex] ?? ''
    );
  }
}

export default function FleetAnalyticsScreen() {
  useSettingsSnapshot();
  const { palette } = useAppTheme();
  const donutColors = chartColors(palette);
  const { t } = useAppTranslation();
  const db = useSQLiteContext();
  const [vehicles, setVehicles] = useState<Vehicle[]>([]);
  const [selectedId, setSelectedId] = useState<number | null>(null);
  const [fuelLogs, setFuelLogs] = useState<FuelLog[]>([]);
  const [expenses, setExpenses] = useState<Expense[]>([]);
  const [services, setServices] = useState<MaintenanceRecord[]>([]);
  const [incomes, setIncomes] = useState<Income[]>([]);
  const [routes, setRoutes] = useState<Route[]>([]);
  const [drivers, setDrivers] = useState<Driver[]>([]);
  const [query, setQuery] = useState('');
  const [searchOpen, setSearchOpen] = useState(false);
  const [typeFilter, setTypeFilter] = useState<'all' | 'fuel' | 'expense'>(
    'all',
  );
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
        const [logs, exp, service, incomeList, routeList, driverList] =
          await Promise.all([
            getFuelLogs(db, vehicleId),
            getExpenses(db, vehicleId),
            getMaintenanceRecords(db, vehicleId),
            getIncomes(db, vehicleId),
            getRoutes(db, vehicleId),
            getDrivers(db),
          ]);
        if (!active) return;
        setFuelLogs(logs);
        setExpenses(exp);
        setServices(service);
        setIncomes(incomeList);
        setRoutes(routeList);
        setDrivers(driverList);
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
          (item) =>
            itemDate(item) >= bounds.from && itemDate(item) <= bounds.to,
        );
  const typeFiltered =
    typeFilter === 'all'
      ? rangedItems
      : rangedItems.filter((item) => item.kind === typeFilter);
  const searched = typeFiltered.filter((item) =>
    matchesTimelineItem(item, query),
  );
  const visibleLogs = searched.flatMap((item) =>
    item.kind === 'fuel' ? [item.log] : [],
  );
  const visibleExpenses = searched.flatMap((item) =>
    item.kind === 'expense' ? [item.expense] : [],
  );
  const serviceQuery = query.trim().toLowerCase();
  const visibleServices = services.filter((record) => {
    if (
      bounds != null &&
      (record.date < bounds.from || record.date > bounds.to)
    ) {
      return false;
    }
    if (serviceQuery === '') {
      return true;
    }
    return [
      record.title,
      record.serviceType,
      ...record.serviceTypes,
      record.notes,
    ]
      .filter((value): value is string => typeof value === 'string')
      .some((value) => value.toLowerCase().includes(serviceQuery));
  });
  const preventiveSpend = visibleServices
    .filter((record) => record.type === 'preventive')
    .reduce((sum, record) => sum + record.totalCost, 0);
  const correctiveSpend = visibleServices
    .filter((record) => record.type === 'corrective')
    .reduce((sum, record) => sum + record.totalCost, 0);
  const preventiveCount = visibleServices.filter(
    (record) => record.type === 'preventive',
  ).length;
  const correctiveCount = visibleServices.filter(
    (record) => record.type === 'corrective',
  ).length;
  const serviceTotal = preventiveSpend + correctiveSpend;
  const preventiveShare =
    serviceTotal > 0 ? (preventiveSpend / serviceTotal) * 100 : 0;

  const inRange = (date: string) =>
    bounds == null || (date >= bounds.from && date <= bounds.to);
  const visibleIncomes = incomes.filter((income) => inRange(income.date));
  const incomeTotals = summarizeIncomes(visibleIncomes);
  const visibleRoutes = routes.filter((route) =>
    inRange(route.endDate ?? route.startDate ?? ''),
  );
  const routeIncome = visibleRoutes.reduce(
    (sum, route) => sum + route.income,
    0,
  );
  const routeReimbursement = visibleRoutes.reduce(
    (sum, route) => sum + route.driverPay,
    0,
  );
  const routeNetTotal = routeIncome - routeReimbursement;
  const totalOperatingCost =
    visibleLogs.reduce((sum, log) => sum + log.cost, 0) +
    visibleExpenses.reduce((sum, expense) => sum + expense.amount, 0) +
    visibleServices.reduce((sum, record) => sum + record.totalCost, 0);
  const netAfterCosts =
    incomeTotals.total - totalOperatingCost - routeReimbursement;
  const recentTrips = [...visibleRoutes]
    .filter((route) => route.income > 0 || route.driverPay > 0)
    .sort((a, b) =>
      (b.endDate ?? b.startDate ?? '').localeCompare(
        a.endDate ?? a.startDate ?? '',
      ),
    )
    .slice(0, 5);
  const driverReport = incomeTotals.byDriver.map((entry) => {
    const driver = drivers.find((d) => d.id === entry.driverId) ?? null;
    const reimbursements = visibleRoutes
      .filter((route) => route.driverId === entry.driverId)
      .reduce((sum, route) => sum + route.driverPay, 0);
    return {
      driverId: entry.driverId,
      name: driver?.name ?? '—',
      income: entry.total,
      count: entry.count,
      reimbursements,
      net: entry.total - reimbursements,
    };
  });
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
    monthly.push({ label: shortMonthLabel(d.getMonth()), value: total });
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

  const selectedVehicle = vehicles.find((v) => v.id === selectedId) ?? null;
  const chargeOdometerUnit = selectedVehicle?.odometerUnit;
  const chargingLogs = visibleLogs.filter(
    (l) =>
      l.fuelType === 'Electric' && l.chargingKwh != null && l.chargingKwh > 0,
  );
  const distanceSincePrevious = new Map<number, number>();
  {
    let lastOdo: number | null = null;
    for (const log of sorted) {
      if (log.odometer != null) {
        if (lastOdo != null && log.odometer > lastOdo) {
          distanceSincePrevious.set(log.id, log.odometer - lastOdo);
        }
        lastOdo = log.odometer;
      }
    }
  }
  const toMiles = chargeOdometerUnit === 'mi' ? 1 : 0.621371;
  const chargeEfficiencyUnit =
    chargeOdometerUnit === 'mi'
      ? 'mi/kWh'
      : chargeOdometerUnit === 'hours'
        ? 'h/kWh'
        : 'km/kWh';
  const chargeEfficiencies = chargingLogs.flatMap((log) => {
    const distance = distanceSincePrevious.get(log.id);
    if (distance == null || distance <= 0 || !log.chargingKwh) {
      return [];
    }
    return [
      {
        distance,
        value: Math.round(((distance * toMiles) / log.chargingKwh) * 10) / 10,
      },
    ];
  });
  const chargingEffPoints: LineChartPoint[] = chargeEfficiencies.map((e) => ({
    x: e.distance,
    y: e.value,
  }));
  const avgChargingEff =
    chargeEfficiencies.length > 0
      ? chargeEfficiencies.reduce((s, e) => s + e.value, 0) /
        chargeEfficiencies.length
      : null;
  const rateFor = (log: FuelLog): number | null => {
    if (log.chargingCostPerKwh != null && log.chargingCostPerKwh > 0) {
      return log.chargingCostPerKwh;
    }
    if (log.cost > 0 && log.chargingKwh != null && log.chargingKwh > 0) {
      return log.cost / log.chargingKwh;
    }
    return null;
  };
  const rateEntries = chargingLogs.flatMap((log) => {
    const rate = rateFor(log);
    return rate == null ? [] : [{ log, rate }];
  });
  const avgRateFor = (entries: { rate: number }[]): number | null =>
    entries.length > 0
      ? entries.reduce((s, e) => s + e.rate, 0) / entries.length
      : null;
  const avgCostPerKwh = avgRateFor(rateEntries);
  const totalEnergyKwh = chargingLogs.reduce(
    (s, l) => s + (l.chargingKwh ?? 0),
    0,
  );
  const homeEntries = rateEntries.filter(
    (e) => e.log.chargingLocation === 'home',
  );
  const publicEntries = rateEntries.filter(
    (e) => e.log.chargingLocation === 'public',
  );
  const homeAvgRate = avgRateFor(homeEntries);
  const publicAvgRate = avgRateFor(publicEntries);
  const homeSpend = homeEntries.reduce((s, e) => s + e.log.cost, 0);
  const publicSpend = publicEntries.reduce((s, e) => s + e.log.cost, 0);
  const rateGap =
    homeAvgRate != null && publicAvgRate != null
      ? Math.abs(homeAvgRate - publicAvgRate)
      : null;

  const batterySamples = [...visibleLogs]
    .filter(
      (l) =>
        l.batteryCapacityKwh != null &&
        l.batteryCapacityKwh > 0 &&
        l.odometer != null,
    )
    .sort((a, b) => (a.odometer ?? 0) - (b.odometer ?? 0));
  const batteryPoints: LineChartPoint[] = batterySamples.map((l) => ({
    x: l.odometer ?? 0,
    y: l.batteryCapacityKwh ?? 0,
  }));
  const batteryBaseline = batterySamples[0]?.batteryCapacityKwh ?? null;
  const batteryLatest =
    batterySamples[batterySamples.length - 1]?.batteryCapacityKwh ?? null;
  const batteryLossPct =
    batteryBaseline != null && batteryLatest != null && batteryBaseline > 0
      ? ((batteryBaseline - batteryLatest) / batteryBaseline) * 100
      : null;
  const batteryFirstOdo = batterySamples[0]?.odometer ?? null;
  const batteryLastOdo =
    batterySamples[batterySamples.length - 1]?.odometer ?? null;

  // Hour-meter analytics for equipment (airplane, boat, tractor, generator).
  const isHourMeter = chargeOdometerUnit === 'hours';
  const hourSamples = [
    ...visibleLogs.map((log) => ({
      date: log.date,
      hours: log.odometer,
      cost: log.cost,
    })),
    ...visibleServices.map((record) => ({
      date: record.date,
      hours: record.odometer,
      cost: record.totalCost,
    })),
  ]
    .filter(
      (sample): sample is { date: string; hours: number; cost: number } =>
        sample.hours != null,
    )
    .sort((a, b) => a.date.localeCompare(b.date));
  const firstHours = hourSamples[0]?.hours ?? null;
  const lastHours = hourSamples[hourSamples.length - 1]?.hours ?? null;
  const hoursSpan =
    firstHours != null && lastHours != null
      ? Math.max(0, lastHours - firstHours)
      : 0;
  const totalEquipmentCost = hourSamples.reduce(
    (sum, sample) => sum + sample.cost,
    0,
  );
  const costPerHour = hoursSpan > 0 ? totalEquipmentCost / hoursSpan : null;
  const incomePerHour = hoursSpan > 0 ? incomeTotals.total / hoursSpan : null;
  const hourlyCostPoints: LineChartPoint[] = [];
  {
    let previous: { hours: number; cost: number } | null = null;
    for (const sample of hourSamples) {
      if (previous && sample.hours > previous.hours && previous.cost > 0) {
        hourlyCostPoints.push({
          x: sample.hours,
          y: Math.round(
            ((sample.cost / (sample.hours - previous.hours)) * 100) / 100,
          ),
        });
      }
      previous = sample;
    }
  }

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
      color: donutColors[i % donutColors.length],
    }));

  return (
    <SafeAreaView edges={['top']} className="flex-1 bg-background">
      <View className="px-4">
        <ScreenHeader
          title={t('maintenance.reports.title')}
          vehicles={vehicles}
          selectedId={selectedId}
          onSelectVehicle={handleSelectVehicle}
          actions={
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
          }
        />
      </View>
      {searchOpen ? (
        <View className="px-4 pb-2">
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
                  count: allItems.filter((i) => i.kind === 'fuel').length,
                }),
              },
              {
                key: 'expense',
                label: t('maintenance.reports.filterExpense', {
                  count: allItems.filter((i) => i.kind === 'expense').length,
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
            totalText={
              filtering
                ? t('maintenance.reports.showingFiltered', {
                    shown: searched.length,
                    total: allItems.length,
                  })
                : t('maintenance.reports.showing', {
                    shown: searched.length,
                    total: allItems.length,
                  })
            }
          />
        </View>
      ) : null}
      <ScrollView contentContainerClassName="gap-4 px-4 pb-16 pt-1">
        <View className="flex-row gap-3">
          <View className="flex-1 rounded-2xl border border-border bg-card p-4">
            <Text className="font-sans-medium text-xs uppercase tracking-wider text-foreground-muted">
              {t('maintenance.reports.thisMonth')}
            </Text>
            <Text className="mt-1 font-mono-semibold text-lg text-amber">
              {formatMoney(thisMonth)}
            </Text>
            <Text className="font-sans text-xs text-foreground-muted">
              {t('maintenance.reports.totalSpend')}
            </Text>
          </View>
          <View className="flex-1 rounded-2xl border border-border bg-card p-4">
            <Text className="font-sans-medium text-xs uppercase tracking-wider text-foreground-muted">
              {t('maintenance.reports.avgEfficiency')}
            </Text>
            <Text className="mt-1 font-mono-semibold text-lg text-teal">
              {avgEfficiency != null ? formatEfficiency(avgEfficiency) : '—'}
            </Text>
            <Text className="font-sans text-xs text-foreground-muted">
              {t('maintenance.reports.acrossTanks')}
            </Text>
          </View>
        </View>

        <View className="gap-4 rounded-3xl border border-border bg-card p-4">
          <Text className="font-sans-semibold text-base text-foreground">
            {t('maintenance.reports.monthlySpend')}
          </Text>
          <BarChart data={monthly} />
        </View>

        <View className="gap-4 rounded-3xl border border-border bg-card p-4">
          <Text className="font-sans-semibold text-base text-foreground">
            {t('maintenance.reports.efficiencyTrend')}
          </Text>
          {effPoints.length >= 2 ? (
            <LineChart points={effPoints} />
          ) : (
            <Text className="py-8 text-center font-sans text-sm text-foreground-muted">
              {t('maintenance.reports.efficiencyHint')}
            </Text>
          )}
        </View>

        {chargingLogs.length > 0 ? (
          <View className="gap-4 rounded-3xl border border-border bg-card p-4">
            <Text className="font-sans-semibold text-base text-foreground">
              {t('maintenance.reports.chargingAnalytics')}
            </Text>
            <View className="flex-row gap-3">
              <View className="flex-1 rounded-2xl bg-background p-3">
                <Text className="font-sans text-xs text-foreground-muted">
                  {t('maintenance.reports.avgElectricEfficiency')}
                </Text>
                <Text className="font-mono-semibold text-lg text-teal">
                  {avgChargingEff != null
                    ? `${avgChargingEff.toFixed(1)} ${chargeEfficiencyUnit}`
                    : '—'}
                </Text>
              </View>
              <View className="flex-1 rounded-2xl bg-background p-3">
                <Text className="font-sans text-xs text-foreground-muted">
                  {t('maintenance.reports.avgCostPerKwh')}
                </Text>
                <Text className="font-mono-semibold text-lg text-amber">
                  {avgCostPerKwh != null ? formatMoney(avgCostPerKwh) : '—'}
                </Text>
              </View>
            </View>
            <Text className="font-sans text-xs text-foreground-muted">
              {t('maintenance.reports.totalEnergy')}:{' '}
              {totalEnergyKwh.toFixed(1)} kWh
            </Text>
            <Text className="font-sans-medium text-sm text-foreground">
              {t('maintenance.reports.chargingEffTrend')}
            </Text>
            {chargeEfficiencies.length >= 2 ? (
              <LineChart
                points={chargingEffPoints}
                yUnit={chargeEfficiencyUnit}
                xAxisLabels={
                  chargeEfficiencies.length > 0
                    ? {
                        first: formatKm(
                          chargeEfficiencies[0].distance,
                          chargeOdometerUnit,
                        ),
                        last: formatKm(
                          chargeEfficiencies[chargeEfficiencies.length - 1]
                            .distance,
                          chargeOdometerUnit,
                        ),
                      }
                    : undefined
                }
              />
            ) : (
              <Text className="py-4 text-center font-sans text-sm text-foreground-muted">
                {t('maintenance.reports.chargingEffHint')}
              </Text>
            )}
          </View>
        ) : null}

        {homeEntries.length > 0 || publicEntries.length > 0 ? (
          <View className="gap-3 rounded-3xl border border-border bg-card p-4">
            <Text className="font-sans-semibold text-base text-foreground">
              {t('maintenance.reports.locationCostCompare')}
            </Text>
            <View className="flex-row gap-3">
              <View className="flex-1 rounded-2xl bg-background p-3">
                <Text className="font-sans text-xs text-foreground-muted">
                  {t('maintenance.reports.homeLabel')}
                </Text>
                <Text className="font-mono-semibold text-lg text-live">
                  {homeAvgRate != null ? formatMoney(homeAvgRate) : '—'}
                </Text>
                <Text className="font-sans text-xs text-foreground-muted">
                  {formatMoney(homeSpend)}
                </Text>
              </View>
              <View className="flex-1 rounded-2xl bg-background p-3">
                <Text className="font-sans text-xs text-foreground-muted">
                  {t('maintenance.reports.publicLabel')}
                </Text>
                <Text className="font-mono-semibold text-lg text-amber">
                  {publicAvgRate != null ? formatMoney(publicAvgRate) : '—'}
                </Text>
                <Text className="font-sans text-xs text-foreground-muted">
                  {formatMoney(publicSpend)}
                </Text>
              </View>
            </View>
            {rateGap != null && homeAvgRate != null && publicAvgRate != null ? (
              <Text className="font-sans text-xs text-foreground-muted">
                {homeAvgRate <= publicAvgRate
                  ? t('maintenance.reports.homeCheaper', {
                      value: formatMoney(rateGap),
                    })
                  : t('maintenance.reports.publicCheaper', {
                      value: formatMoney(rateGap),
                    })}
              </Text>
            ) : (
              <Text className="font-sans text-xs text-foreground-muted">
                {t('maintenance.reports.locationCompareHint')}
              </Text>
            )}
          </View>
        ) : null}

        <View className="gap-4 rounded-3xl border border-border bg-card p-4">
          <Text className="font-sans-semibold text-base text-foreground">
            {t('maintenance.reports.batteryHealth')}
          </Text>
          {batterySamples.length > 0 ? (
            <>
              <View className="flex-row gap-3">
                <View className="flex-1 rounded-2xl bg-background p-3">
                  <Text className="font-sans text-xs text-foreground-muted">
                    {t('maintenance.reports.batteryHealthBaseline')}
                  </Text>
                  <Text className="font-mono-semibold text-lg text-teal">
                    {batteryBaseline?.toFixed(1) ?? '—'} kWh
                  </Text>
                </View>
                <View className="flex-1 rounded-2xl bg-background p-3">
                  <Text className="font-sans text-xs text-foreground-muted">
                    {t('maintenance.reports.batteryHealthLatest')}
                  </Text>
                  <Text className="font-mono-semibold text-lg text-teal">
                    {batteryLatest?.toFixed(1) ?? '—'} kWh
                  </Text>
                </View>
                <View className="flex-1 rounded-2xl bg-background p-3">
                  <Text className="font-sans text-xs text-foreground-muted">
                    {t('maintenance.reports.batteryHealthLost')}
                  </Text>
                  <Text className="font-mono-semibold text-lg text-danger">
                    {batteryLossPct != null
                      ? `${batteryLossPct <= 0 ? '0' : batteryLossPct.toFixed(1)}%`
                      : '—'}
                  </Text>
                </View>
              </View>
              {batterySamples.length >= 2 ? (
                <LineChart
                  points={batteryPoints}
                  color={palette.brand}
                  yUnit="kWh"
                  xAxisLabels={
                    batteryFirstOdo != null && batteryLastOdo != null
                      ? {
                          first: formatKm(batteryFirstOdo, chargeOdometerUnit),
                          last: formatKm(batteryLastOdo, chargeOdometerUnit),
                        }
                      : undefined
                  }
                />
              ) : null}
            </>
          ) : (
            <Text className="py-4 text-center font-sans text-sm text-foreground-muted">
              {t('maintenance.reports.batteryHealthHint')}
            </Text>
          )}
        </View>

        {isHourMeter ? (
          <View className="gap-4 rounded-3xl border border-border bg-card p-4">
            <Text className="font-sans-semibold text-base text-foreground">
              {t('maintenance.reports.hourMeterTitle')}
            </Text>
            <View className="flex-row gap-3">
              <View className="flex-1 rounded-2xl bg-background p-3">
                <Text className="font-sans text-xs text-foreground-muted">
                  {t('maintenance.reports.costPerHour')}
                </Text>
                <Text className="font-mono-semibold text-lg text-amber">
                  {costPerHour != null ? formatMoney(costPerHour) : '—'}
                </Text>
              </View>
              <View className="flex-1 rounded-2xl bg-background p-3">
                <Text className="font-sans text-xs text-foreground-muted">
                  {t('maintenance.reports.incomePerHour')}
                </Text>
                <Text className="font-mono-semibold text-lg text-live">
                  {incomePerHour != null ? formatMoney(incomePerHour) : '—'}
                </Text>
              </View>
              <View className="flex-1 rounded-2xl bg-background p-3">
                <Text className="font-sans text-xs text-foreground-muted">
                  {t('maintenance.reports.hoursTracked')}
                </Text>
                <Text className="font-mono-semibold text-lg text-teal">
                  {hoursSpan > 0 ? `${hoursSpan.toFixed(1)} h` : '—'}
                </Text>
              </View>
            </View>
            {hourlyCostPoints.length >= 2 ? (
              <LineChart
                points={hourlyCostPoints}
                color={palette.brand}
                yUnit="/h"
                xAxisLabels={
                  hourlyCostPoints.length > 0
                    ? {
                        first: `${Math.round(hourlyCostPoints[0].x)} h`,
                        last: `${Math.round(hourlyCostPoints[hourlyCostPoints.length - 1].x)} h`,
                      }
                    : undefined
                }
              />
            ) : (
              <Text className="py-4 text-center font-sans text-sm text-foreground-muted">
                {t('maintenance.reports.hourMeterHint')}
              </Text>
            )}
          </View>
        ) : null}

        {incomeTotals.count > 0 || visibleRoutes.length > 0 ? (
          <View className="gap-4 rounded-3xl border border-border bg-card p-4">
            <Text className="font-sans-semibold text-base text-foreground">
              {t('maintenance.reports.incomeTitle')}
            </Text>
            <View className="flex-row gap-3">
              <View className="flex-1 rounded-2xl bg-background p-3">
                <Text className="font-sans text-xs text-foreground-muted">
                  {t('maintenance.reports.incomeTotal')}
                </Text>
                <Text className="font-mono-semibold text-lg text-live">
                  {formatMoney(incomeTotals.total)}
                </Text>
              </View>
              <View className="flex-1 rounded-2xl bg-background p-3">
                <Text className="font-sans text-xs text-foreground-muted">
                  {t('maintenance.reports.incomePerTrip')}
                </Text>
                <Text className="font-mono-semibold text-lg text-teal">
                  {incomeTotals.perTrip != null
                    ? formatMoney(incomeTotals.perTrip)
                    : '—'}
                </Text>
              </View>
              <View className="flex-1 rounded-2xl bg-background p-3">
                <Text className="font-sans text-xs text-foreground-muted">
                  {t('maintenance.reports.netAfterCosts')}
                </Text>
                <Text
                  className={`font-mono-semibold text-lg ${
                    netAfterCosts >= 0 ? 'text-live' : 'text-danger'
                  }`}
                >
                  {formatMoney(netAfterCosts)}
                </Text>
              </View>
            </View>
            {visibleRoutes.length > 0 ? (
              <View className="gap-2">
                <Text className="font-sans-medium text-sm text-foreground">
                  {t('maintenance.reports.tripEconomics')}
                </Text>
                <Text className="font-sans text-xs text-foreground-muted">
                  {t('maintenance.reports.tripTotals', {
                    income: formatMoney(routeIncome),
                    pay: formatMoney(routeReimbursement),
                    net: formatMoney(routeNetTotal),
                  })}
                </Text>
                {recentTrips.map((route) => (
                  <View
                    key={route.id}
                    className="flex-row items-center justify-between rounded-xl bg-background px-3 py-2"
                  >
                    <Text className="font-mono text-xs text-foreground-muted">
                      {route.endDate ?? route.startDate ?? '—'} ·{' '}
                      {route.distance.toFixed(0)}
                    </Text>
                    <View className="flex-row items-center gap-3">
                      <Text className="font-mono text-xs text-live">
                        {formatMoney(route.income)}
                      </Text>
                      <Text className="font-mono text-xs text-amber">
                        −{formatMoney(route.driverPay)}
                      </Text>
                      <Text className="font-mono-semibold text-xs text-foreground">
                        {formatMoney(routeNet(route))}
                      </Text>
                    </View>
                  </View>
                ))}
              </View>
            ) : null}
            {driverReport.length > 0 ? (
              <View className="gap-2">
                <Text className="font-sans-medium text-sm text-foreground">
                  {t('maintenance.reports.driverReports')}
                </Text>
                {driverReport.map((entry) => (
                  <View
                    key={entry.driverId}
                    className="flex-row items-center justify-between rounded-xl bg-background px-3 py-2"
                  >
                    <Text
                      className="font-sans text-sm text-foreground"
                      numberOfLines={1}
                    >
                      {entry.name}
                    </Text>
                    <View className="flex-row items-center gap-3">
                      <Text className="font-mono text-xs text-foreground-muted">
                        {t('maintenance.reports.incomeCount', {
                          count: entry.count,
                        })}
                      </Text>
                      <Text className="font-mono text-xs text-live">
                        {formatMoney(entry.income)}
                      </Text>
                      <Text className="font-mono text-xs text-amber">
                        −{formatMoney(entry.reimbursements)}
                      </Text>
                    </View>
                  </View>
                ))}
              </View>
            ) : null}
          </View>
        ) : null}

        <View className="gap-3 rounded-3xl border border-border bg-card p-4">
          <Text className="font-sans-semibold text-base text-foreground">
            {t('maintenance.reports.serviceSpendSplit')}
          </Text>
          <View className="flex-row gap-3">
            <View className="flex-1 rounded-2xl bg-background p-3">
              <Text className="font-sans text-xs text-foreground-muted">
                {t('maintenance.serviceForm.kind.preventive')}
              </Text>
              <Text className="font-mono-semibold text-lg text-live">
                {formatMoney(preventiveSpend)}
              </Text>
              <Text className="font-sans text-xs text-foreground-muted">
                {t('maintenance.reports.serviceCount', {
                  count: preventiveCount,
                })}
              </Text>
            </View>
            <View className="flex-1 rounded-2xl bg-background p-3">
              <Text className="font-sans text-xs text-foreground-muted">
                {t('maintenance.serviceForm.kind.corrective')}
              </Text>
              <Text className="font-mono-semibold text-lg text-danger">
                {formatMoney(correctiveSpend)}
              </Text>
              <Text className="font-sans text-xs text-foreground-muted">
                {t('maintenance.reports.serviceCount', {
                  count: correctiveCount,
                })}
              </Text>
            </View>
          </View>
          {serviceTotal > 0 ? (
            <>
              <View className="h-2 flex-row overflow-hidden rounded-full bg-background-elevated">
                <View
                  className="h-full bg-live"
                  style={{ width: `${Math.max(2, preventiveShare)}%` }}
                />
                <View className="h-full flex-1 bg-danger" />
              </View>
              <Text className="font-sans text-xs text-foreground-muted">
                {t('maintenance.reports.preventiveShare', {
                  value: Math.round(preventiveShare),
                })}
              </Text>
            </>
          ) : (
            <Text className="font-sans text-xs text-foreground-muted">
              {t('maintenance.reports.noServices')}
            </Text>
          )}
        </View>

        <View className="gap-4 rounded-3xl border border-border bg-card p-4">
          <Text className="font-sans-semibold text-base text-foreground">
            {t('maintenance.reports.expensesByCategory')}
          </Text>
          {donut.length > 0 ? (
            <DonutChart data={donut} />
          ) : (
            <Text className="py-8 text-center font-sans text-sm text-foreground-muted">
              {t('maintenance.reports.noExpenses')}
            </Text>
          )}
        </View>
      </ScrollView>
    </SafeAreaView>
  );
}
