import { useFocusTask } from '@/hooks/useFocusTask';
import { LoadError } from '@/components/load-error';
import { buildReportPdfHtml } from '@/reports/pdf-document';
import { shareReportPdf } from '@/utils/share-report-pdf';
import { useLocalSearchParams, useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import { Animated, Easing, ScrollView, Text, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';

import { VehicleSelectorHeader } from '@/components/reports/vehicle-selector-header';
import { buildVehicleComparison } from '@/reports/vehicle-comparison';
import { PeriodSelector } from '@/components/reports/period-selector';
import { ChartCard, KpiRow } from '@/components/reports/report-parts';
import { Reveal } from '@/components/reports/reveal';
import { ReportsTabBar } from '@/components/reports/reports-tab-bar';
import { SummaryGrid } from '@/components/reports/summary-grid';
import { MainTabsHeader } from '@/components/main-tabs-header';
import { useAppTheme } from '@/context/settings';
import { useReducedMotion } from '@/hooks/useReducedMotion';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import { getVehicles, displayName, type Vehicle } from '@/db/vehicles';
import { loadReportDataset } from '@/reports/dataset';
import { buildExpenseReport } from '@/reports/expense';
import { buildGeneralReport } from '@/reports/general';
import { buildIncomeReport } from '@/reports/income';
import { buildReadingReport } from '@/reports/reading';
import { buildRefuelingReport } from '@/reports/refueling';
import { buildRouteReport } from '@/reports/route';
import { buildScheduleReport } from '@/reports/schedules';
import { buildServiceReport } from '@/reports/service';
import {
  REPORT_TABS,
  REPORT_TAB_LABEL_KEYS,
  type ReportDataset,
  type ReportResult,
  type ReportTab,
  type VehicleScope,
} from '@/reports/types';
import {
  oneYearAgoISO,
  toISODateLocal,
  type RangeKey,
} from '@/utils/record-filter';

/**
 * The eight report builders, resolved once.
 *
 * A lookup table rather than a switch, so adding a tab is one line here plus its
 * module, and a missing builder is a compile error rather than a blank screen.
 */
const BUILDERS: Record<ReportTab, (dataset: ReportDataset) => ReportResult> = {
  general: buildGeneralReport,
  refueling: buildRefuelingReport,
  expense: buildExpenseReport,
  income: buildIncomeReport,
  service: buildServiceReport,
  route: buildRouteReport,
  reading: buildReadingReport,
  maintenance: buildScheduleReport,
};

/**
 * Deep-link parameters that narrow a donut chart, keyed by which parameter
 * applies to which chart.
 *
 * Only DONUT charts are filterable: they are the ones whose whole content is a
 * set of labels, so "show me fuel" is a slice lookup. Bar and line charts would
 * need real filtering to be meaningful, and that would mean changing how reports
 * are computed -- explicitly out of scope here.
 */
const DONUT_FILTER_PARAMS: Record<
  string,
  'category' | 'fuelType' | 'serviceType'
> = {
  expenseByCategory: 'category',
  topExpenseCategories: 'category',
  incomeByCategory: 'category',
  fuelTypeDistribution: 'fuelType',
  costByServiceType: 'serviceType',
  serviceKindSplit: 'serviceType',
};

function donutFilterFor(
  chartKey: string,
  params: {
    category?: string;
    fuelType?: string;
    serviceType?: string;
  },
): string | undefined {
  const which = DONUT_FILTER_PARAMS[chartKey];
  if (!which) {
    return undefined;
  }
  const value = params[which];
  return typeof value === 'string' && value.trim() !== '' ? value : undefined;
}

/** Rows the reports count, for the period summary line. */
function countEntries(dataset: ReportDataset): number {
  return (
    dataset.fuelLogs.length +
    dataset.expenses.length +
    dataset.services.length +
    dataset.incomes.length +
    dataset.routes.length +
    dataset.readings.length
  );
}

/**
 * Reports Center.
 *
 * One dataset is loaded per filter selection and every tab derives from it, so
 * switching tabs is instant and two tabs can never disagree about the same
 * period. All arithmetic lives in `src/reports/*` as pure, unit-tested
 * functions; this file owns only filter state, presentation and the share text.
 */
export default function ReportsScreen() {
  const db = useSQLiteContext();
  const router = useRouter();
  const { palette } = useAppTheme();
  const { t, isRTL } = useAppTranslation();

  /**
   * Deep-link contract. These replace the two report screens that used to own
   * this behaviour (`/expense-report?category=…` and `/fleet-report`):
   *
   *   /reports?tab=expense&category=fuel
   *   /reports?tab=general
   *
   * An unknown `tab` falls back to `general` rather than rendering nothing, so
   * a stale bookmark degrades instead of showing a blank screen.
   */
  const params = useLocalSearchParams<{
    tab?: string;
    category?: string;
    vehicle?: string;
    fuelType?: string;
    serviceType?: string;
  }>();

  const requestedTab = REPORT_TABS.find((key) => key === params.tab);
  /**
   * The URL is the single source of truth for `tab` and `vehicle`, rather than
   * local state mirrored into it by an effect. Deriving instead of syncing
   * removes a whole class of bug (stale state after a back navigation, an effect
   * loop) and makes a copied link restore the exact view for free.
   */
  const tab: ReportTab = requestedTab ?? 'general';
  const requestedVehicleId = Number(params.vehicle);
  /**
   * Memoised so the object identity is stable across renders: the loader effect
   * depends on `scope`, and a fresh object each render would refire it forever.
   */
  const scope: VehicleScope = useMemo(
    () =>
      Number.isInteger(requestedVehicleId) && requestedVehicleId > 0
        ? { kind: 'vehicle' as const, id: requestedVehicleId }
        : { kind: 'all' as const },
    [requestedVehicleId],
  );

  const [range, setRange] = useState<RangeKey>('currentYear');
  const [customStart, setCustomStart] = useState(oneYearAgoISO);
  const [customEnd, setCustomEnd] = useState(() => toISODateLocal(new Date()));
  const [dataset, setDataset] = useState<ReportDataset | null>(null);
  const [vehicles, setVehicles] = useState<Vehicle[]>([]);
  /** Guards against a second share while the sheet is still open. */
  const sharing = useRef(false);
  const [pdfState, setPdfState] = useState<'idle' | 'busy' | 'error'>('idle');

  /**
   * Entrance animation for the report sections.
   *
   * One animated value drives every section (see `Reveal`), so switching
   * category re-runs a single animation instead of restarting one timer per
   * card. It is re-run when the CATEGORY changes and when the first report of
   * the session arrives — not on every dataset reload, because changing the
   * period should update the figures in place rather than re-animate the
   * whole screen.
   *
   * `Animated.Value` in state, not a ref: `react-hooks/refs` forbids touching
   * a ref while rendering, and the lazy initializer runs once, so the identity
   * is stable anyway.
   */
  const [entrance] = useState(() => new Animated.Value(0));
  const reduceMotion = useReducedMotion();

  // `replace` avoids stacking a history entry per tab tap or vehicle change.
  const setTabParam = useCallback(
    (next: ReportTab) => router.setParams({ tab: next }),
    [router],
  );
  const setScopeParam = useCallback(
    (next: VehicleScope) =>
      router.setParams({
        vehicle: next.kind === 'vehicle' ? String(next.id) : 'all',
      }),
    [router],
  );

  const loadReports = useCallback(
    async (isCurrent: () => boolean) => {
      setDataset(null);
      const fleet = await getVehicles(db);
      if (!isCurrent()) return;
      const next = await loadReportDataset(
        db,
        { range, customStart, customEnd, scope },
        fleet,
      );
      if (!isCurrent()) return;
      setDataset(next);
      setVehicles(fleet);
    },
    [db, range, customStart, customEnd, scope],
  );
  const { loading, failed, retry } = useFocusTask(loadReports);

  const result = useMemo(() => {
    if (!dataset || loading || failed) return null;
    const report = BUILDERS[tab](dataset);
    return {
      ...report,
      charts: [...buildVehicleComparison(dataset), ...report.charts],
    };
  }, [dataset, tab, loading, failed]);

  /**
   * Whether there is anything to show. Flipping from false to true is the
   * moment the first report of the session appears, which is when the
   * entrance animation starts.
   */
  const hasResult = result !== null;

  useEffect(() => {
    if (!hasResult || loading) {
      return;
    }
    /**
     * `setValue(0)` before starting is what makes the animation REPLAY: the
     * value has to be back at zero, otherwise a second run would start from
     * where the last one ended and nothing would appear to happen.
     */
    entrance.setValue(0);
    const animation = Animated.timing(entrance, {
      toValue: 1,
      duration: reduceMotion ? 0 : 420,
      easing: Easing.out(Easing.cubic),
      useNativeDriver: true,
    });
    animation.start();
    return () => animation.stop();
    // `tab` is the trigger: a new category is a new report, and it should
    // arrive rather than pop. `hasResult` covers the first load.
  }, [tab, hasResult, loading, entrance, reduceMotion]);

  /** Export the current, already-computed report and the same visible chart filters. */
  const shareSummary = useCallback(async () => {
    if (!result || !dataset || loading || sharing.current) return;
    sharing.current = true;
    setPdfState('busy');
    try {
      const owner =
        scope.kind === 'vehicle'
          ? vehicles.find((vehicle) => vehicle.id === scope.id)
          : null;
      const html = buildReportPdfHtml({
        title: `${t('reports.title')} — ${t(REPORT_TAB_LABEL_KEYS[tab])}`,
        vehicle: owner ? displayName(owner) : t('reports.filters.allVehicles'),
        period: dataset.bounds
          ? `${dataset.bounds.from} – ${dataset.bounds.to}`
          : t('reports.period.allTime'),
        entries: t('reports.period.entries', { count: countEntries(dataset) }),
        result: {
          ...result,
          charts: result.charts.map((chart) => {
            const filter = donutFilterFor(chart.key, params);
            return chart.kind === 'donut' && filter
              ? {
                  ...chart,
                  slices: chart.slices.filter(
                    (slice) => slice.label === filter,
                  ),
                }
              : chart;
          }),
        },
        tab,
        rtl: isRTL,
        unit: owner?.odometerUnit,
        translate: (key) => String(t(key)),
        empty: t('reports.empty.noData'),
      });
      await shareReportPdf(
        html,
        `myMovo-${tab}-${scope.kind === 'vehicle' ? scope.id : 'all'}-${toISODateLocal(new Date())}.pdf`,
      );
      setPdfState('idle');
    } catch {
      setPdfState('error');
    } finally {
      sharing.current = false;
    }
  }, [result, dataset, loading, scope, vehicles, tab, params, isRTL, t]);

  return (
    <SafeAreaView edges={['bottom']} className="flex-1 bg-background">
      <MainTabsHeader
        title={t('common.tabs.reports')}
        vehicles={vehicles}
        selectedId={
          scope.kind === 'vehicle' ? scope.id : (vehicles[0]?.id ?? null)
        }
        onSelectVehicle={(id) => setScopeParam({ kind: 'vehicle', id })}
        showVehicleSelector={false}
      />
      <VehicleSelectorHeader
        vehicles={vehicles}
        scope={scope}
        onScope={setScopeParam}
        onShare={() => void shareSummary()}
      />

      <ReportsTabBar value={tab} onChange={setTabParam} />

      <View className="pb-3 pt-3">
        <PeriodSelector
          range={range}
          onRange={setRange}
          customStart={customStart}
          onCustomStart={setCustomStart}
          customEnd={customEnd}
          onCustomEnd={setCustomEnd}
          entryCount={dataset ? countEntries(dataset) : 0}
        />
      </View>

      {pdfState !== 'idle' && (
        <Text
          accessibilityRole="alert"
          className="px-4 pb-2 font-sans text-sm text-foreground-muted"
        >
          {t(
            pdfState === 'busy'
              ? 'reports.export.preparing'
              : 'reports.export.failed',
          )}
        </Text>
      )}
      <ScrollView contentContainerClassName="gap-4 px-4 pb-32">
        {failed ? (
          <LoadError onRetry={retry} />
        ) : loading ? (
          <Text
            className="py-10 text-center font-sans text-sm text-foreground-muted"
            style={{ color: palette.foregroundMuted }}
          >
            {t('common.loading')}
          </Text>
        ) : result && result.widgets.length > 0 ? (
          <>
            {/* General gets a 2-column summary grid; every other tab keeps the
                carousel, because thirteen refuelling KPIs do not fit a grid. */}
            <Reveal
              progress={entrance}
              index={0}
              total={result.charts.length + 1}
            >
              {tab === 'general' ? (
                <SummaryGrid widgets={result.widgets} tab={tab} />
              ) : (
                <KpiRow widgets={result.widgets} tab={tab} />
              )}
            </Reveal>
            {result.charts.map((chart, index) => (
              <Reveal
                key={chart.key}
                progress={entrance}
                index={index + 1}
                total={result.charts.length + 1}
              >
                <ChartCard
                  chart={chart}
                  tab={tab}
                  // Presentation-only narrowing: the dataset and every report
                  // calculation are untouched.
                  {...(chart.kind === 'donut'
                    ? { sliceFilter: donutFilterFor(chart.key, params) }
                    : {})}
                />
              </Reveal>
            ))}
          </>
        ) : (
          <View className="items-center gap-2 py-16">
            <Text className="font-sans-medium text-base text-foreground">
              {t('reports.empty.noData')}
            </Text>
            <Text className="px-8 text-center font-sans text-sm text-foreground-muted">
              {t('reports.empty.hint')}
            </Text>
          </View>
        )}
      </ScrollView>
    </SafeAreaView>
  );
}
