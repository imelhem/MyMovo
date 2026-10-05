import { useFocusEffect } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useCallback, useMemo, useState } from 'react';
import { Pressable, ScrollView, Text, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';

import { ReportFilterBar } from '@/components/reports/report-filter-bar';
import { ChartCard, KpiRow } from '@/components/reports/report-parts';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import { loadReportDataset } from '@/reports/dataset';
import { buildExpenseReport } from '@/reports/expense';
import { buildGeneralReport } from '@/reports/general';
import { buildIncomeReport } from '@/reports/income';
import { buildReadingReport } from '@/reports/reading';
import { buildRefuelingReport } from '@/reports/refueling';
import { buildRouteReport } from '@/reports/route';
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
 * The seven report builders, resolved once.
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
};

/**
 * Reports Center.
 *
 * One dataset is loaded per filter selection and every tab derives from it, so
 * switching tabs is instant and two tabs can never disagree about the same
 * period. All arithmetic lives in `src/reports/*` as pure, unit-tested
 * functions; this file owns only filter state and rendering.
 */
export default function ReportsScreen() {
  const db = useSQLiteContext();
  const { t } = useAppTranslation();

  const [tab, setTab] = useState<ReportTab>('general');
  const [range, setRange] = useState<RangeKey>('currentYear');
  const [customStart, setCustomStart] = useState(oneYearAgoISO);
  const [customEnd, setCustomEnd] = useState(() => toISODateLocal(new Date()));
  const [scope, setScope] = useState<VehicleScope>({ kind: 'all' });
  const [dataset, setDataset] = useState<ReportDataset | null>(null);
  const [loading, setLoading] = useState(true);

  // The four filter values are the real dependencies. Depending on a callback
  // here instead would refire on every render.
  useFocusEffect(
    useCallback(() => {
      let active = true;
      void (async () => {
        setLoading(true);
        try {
          const next = await loadReportDataset(db, {
            range,
            customStart,
            customEnd,
            scope,
          });
          if (active) {
            setDataset(next);
          }
        } finally {
          if (active) {
            setLoading(false);
          }
        }
      })();
      return () => {
        active = false;
      };
    }, [db, range, customStart, customEnd, scope]),
  );

  const result = useMemo(
    () => (dataset ? BUILDERS[tab](dataset) : null),
    [dataset, tab],
  );

  return (
    <SafeAreaView edges={['top']} className="flex-1 bg-background">
      <View className="px-4 pb-2 pt-4">
        <Text className="font-sans-bold text-2xl text-foreground">
          {t('reports.title')}
        </Text>
      </View>

      <View className="pb-2">
        <ScrollView
          horizontal
          showsHorizontalScrollIndicator={false}
          contentContainerClassName="gap-2 px-4"
        >
          {REPORT_TABS.map((key) => {
            const active = tab === key;
            return (
              <Pressable
                key={key}
                accessibilityRole="tab"
                accessibilityState={{ selected: active }}
                onPress={() => setTab(key)}
                className={`rounded-full px-3.5 py-2 active:opacity-70 ${
                  active ? 'bg-brand' : 'bg-background-elevated'
                }`}
              >
                <Text
                  className={
                    active
                      ? 'font-sans-semibold text-sm text-on-brand'
                      : 'font-sans-medium text-sm text-foreground-muted'
                  }
                >
                  {t(REPORT_TAB_LABEL_KEYS[key])}
                </Text>
              </Pressable>
            );
          })}
        </ScrollView>
      </View>

      <View className="px-4 pb-3">
        <ReportFilterBar
          range={range}
          onRange={setRange}
          customStart={customStart}
          onCustomStart={setCustomStart}
          customEnd={customEnd}
          onCustomEnd={setCustomEnd}
          vehicles={dataset?.vehicles ?? []}
          scope={scope}
          onScope={setScope}
        />
      </View>

      <ScrollView contentContainerClassName="gap-4 px-4 pb-16">
        {loading ? (
          <Text className="py-10 text-center font-sans text-sm text-foreground-muted">
            {t('common.loading')}
          </Text>
        ) : result && result.widgets.length > 0 ? (
          <>
            {/* Filters -> KPI carousel -> charts. The KPI row owns its own
                horizontal paging so 13 refuelling tiles never compete for
                320pt of width. */}
            <KpiRow widgets={result.widgets} tab={tab} />
            {result.charts.map((chart) => (
              <ChartCard key={chart.key} chart={chart} tab={tab} />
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
