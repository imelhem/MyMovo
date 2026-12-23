import { useState } from 'react';
/**
 * Reports Center — General tab summary grid.
 *
 * A 2-column card grid, used for the General tab only. Every other tab keeps the
 * horizontal KPI carousel, because General is the one tab whose four headline
 * figures read comfortably as two rows while a refuelling tab's thirteen do not.
 *
 * NO RECALCULATION
 * ----------------
 * Figures are looked up from the `Widget[]` the General report already produced,
 * by key. Nothing is summed, averaged or re-derived here. The "secondary" lines
 * are other widgets from the SAME result, not new metrics.
 *
 * Empty summary values display zero; report calculations retain null so other
 * consumers can still distinguish missing records from recorded zero values.
 */
import Ionicons from '@expo/vector-icons/Ionicons';
import {
  Alert,
  Pressable,
  Text,
  useWindowDimensions,
  View,
} from 'react-native';

import { KpiCard, KpiStatCard } from '@/components/kpi-card';
import { useAppTheme } from '@/context/settings';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import type { UnitBreakdown, Widget } from '@/reports/types';
import { formatKm, formatMoney } from '@/utils/format';

import {
  compactValue,
  fullValue,
  GAP,
  MIN_CARD,
  SCREEN_PADDING,
} from './tile-metrics';

type Props = {
  widgets: Widget[];
  tab: string;
};

/** Decorative icon per card; the label carries the meaning. */
const ICONS: Record<string, keyof typeof Ionicons.glyphMap> = {
  balance: 'wallet-outline',
  incomeTotal: 'trending-up',
  costTotal: 'trending-down',
  distanceTotal: 'speedometer-outline',
};

/** Keyed lookup, not index: a reordered report must not mislabel these cards. */
function pick(widgets: Widget[], key: string): Widget | undefined {
  return widgets.find((widget) => widget.key === key);
}

function SecondaryLine({
  label,
  widget,
}: {
  label: string;
  widget: Widget | undefined;
}) {
  const unit = widget?.byUnit?.[0]?.unit;
  if (!widget) {
    return null;
  }
  return (
    <View className="flex-row items-baseline justify-between">
      <Text
        numberOfLines={1}
        className="min-w-0 flex-1 font-sans text-[11px] text-foreground-muted"
      >
        {label}
      </Text>
      <Text className="font-mono text-xs text-foreground-muted">
        {compactValue(widget.kind, widget.value ?? 0, unit)}
      </Text>
    </View>
  );
}

function SummaryCard({
  widget,
  label,
  secondary,
  width,
}: {
  widget: Widget | undefined;
  label: string;
  secondary?: { label: string; widget: Widget | undefined };
  width: number;
}) {
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();

  const unit: UnitBreakdown['unit'] | undefined = widget?.byUnit?.[0]?.unit;
  const hasData = Boolean(widget);
  const shown = hasData
    ? compactValue(widget!.kind, widget!.value ?? 0, unit)
    : null;
  const exact = hasData
    ? fullValue(widget!.kind, widget!.value ?? 0, unit)
    : null;
  const tone =
    widget?.kind === 'money' && (widget?.value ?? 0) < 0
      ? palette.danger
      : palette.foreground;

  return (
    <Pressable
      accessibilityRole="button"
      accessibilityLabel={
        hasData
          ? `${label}: ${exact}`
          : `${label}: ${t('reports.empty.noData')}`
      }
      disabled={!hasData}
      onPress={() => {
        if (hasData && shown !== exact) {
          Alert.alert(label, exact ?? '');
        }
      }}
      style={{ width }}
      className="min-h-11 justify-between gap-2 rounded-2xl border border-border bg-card p-4 active:opacity-70"
    >
      <View className="flex-row items-center gap-2">
        <View className="h-7 w-7 items-center justify-center rounded-lg bg-background-elevated">
          <Ionicons
            name={ICONS[widget?.key ?? 'balance'] ?? 'stats-chart-outline'}
            size={14}
            color={palette.brand}
          />
        </View>
        <Text
          numberOfLines={2}
          className="flex-1 font-sans-medium text-xs uppercase tracking-wide text-foreground-muted"
        >
          {label}
        </Text>
      </View>

      {hasData ? (
        <Text
          numberOfLines={1}
          adjustsFontSizeToFit
          minimumFontScale={0.6}
          className="font-mono-semibold text-xl"
          style={{ color: tone }}
        >
          {shown}
        </Text>
      ) : (
        <View className="flex-row items-center gap-1.5 py-1">
          <Ionicons
            name="remove-circle-outline"
            size={14}
            color={palette.foregroundMuted}
          />
          <Text className="min-w-0 flex-1 font-sans text-sm text-foreground-muted">
            {t('reports.empty.noData')}
          </Text>
        </View>
      )}

      {secondary ? (
        <SecondaryLine label={secondary.label} widget={secondary.widget} />
      ) : null}
    </Pressable>
  );
}

export function SummaryGrid({ widgets, tab }: Props) {
  const { width } = useWindowDimensions();
  const { t } = useAppTranslation();

  const [measuredWidth, setMeasuredWidth] = useState<number | null>(null);
  const availableWidth = measuredWidth ?? Math.max(1, width - SCREEN_PADDING);
  const columns = availableWidth >= MIN_CARD * 2 + GAP ? 2 : 1;
  const cardWidth = (availableWidth - GAP * (columns - 1)) / columns;
  const chartColumns = availableWidth >= 220 * 2 + GAP ? 2 : 1;
  const chartWidth = (availableWidth - GAP * (chartColumns - 1)) / chartColumns;

  // Extract key metrics for bullet charts
  const balanceWidget = pick(widgets, 'balance');
  const incomeWidget = pick(widgets, 'incomeTotal');
  const costWidget = pick(widgets, 'costTotal');
  const distanceWidget = pick(widgets, 'distanceTotal');
  const avgCostWidget = pick(widgets, 'avgCostPerDistance');

  /**
   * Bullet-chart band edges, always ascending: [band-1 end, band-2 end, axis max].
   * The chart sorts them and clamps band widths, so the caller only has to make
   * the boundaries meaningful, not worry about the geometry.
   */
  const getBalanceRanges = (value: number) => {
    const abs = Math.abs(value || 0);
    const base = Math.max(abs * 2, 1000);
    // Left of zero is a loss (poor), right of zero is a profit (good).
    return [0, 0, base] as [number, number, number];
  };

  /**
   * Income measured against the cost it must cover: below cost is poor, cost
   * is break-even, above it is healthy.
   */
  const getCoverageRanges = (income: number, cost: number) => {
    const top = Math.max(income, cost, 1) * 1.25;
    return [cost * 0.5, cost, top] as [number, number, number];
  };

  return (
    <View
      className="gap-4"
      onLayout={({ nativeEvent }) => {
        const next = nativeEvent.layout.width;
        if (next > 0)
          setMeasuredWidth((previous) =>
            previous != null && Math.abs(previous - next) < 0.5
              ? previous
              : next,
          );
      }}
    >
      {/* KPI bullet charts - each metric measured against a real target */}
      <View className="flex-row flex-wrap gap-3">
        <View style={{ width: chartWidth, flexShrink: 0 }}>
          {/* Net balance is measured against break-even. */}
          <KpiCard
            fill={false}
            icon="wallet-outline"
            compareToTarget
            label={t(`reports.widgets.${tab}.balance`)}
            value={balanceWidget?.value ?? 0}
            target={0}
            ranges={getBalanceRanges(balanceWidget?.value ?? 0)}
            rangeLabels={[
              t('maintenance.fleet.ranges.net.loss'),
              t('maintenance.fleet.ranges.net.breakEven'),
              t('maintenance.fleet.ranges.net.profit'),
            ]}
            targetLabel={t('maintenance.fleet.ranges.net.breakEven')}
            formatValue={(value) => formatMoney(value)}
          />
        </View>
        <View style={{ width: chartWidth, flexShrink: 0 }}>
          {/* Income is measured against the cost it has to cover. */}
          <KpiCard
            fill={false}
            icon="trending-up"
            compareToTarget
            label={t(`reports.widgets.${tab}.incomeTotal`)}
            value={incomeWidget?.value ?? 0}
            target={costWidget?.value ?? 0}
            ranges={getCoverageRanges(
              incomeWidget?.value ?? 0,
              costWidget?.value ?? 0,
            )}
            rangeLabels={[
              t('maintenance.fleet.ranges.income.belowCost'),
              t('maintenance.fleet.ranges.income.breakEven'),
              t('maintenance.fleet.ranges.income.aboveCost'),
            ]}
            targetLabel={t('maintenance.fleet.ranges.income.breakEven')}
            formatValue={(value) => formatMoney(value)}
          />
        </View>
        <View style={{ width: chartWidth, flexShrink: 0 }}>
          {/* Cost is measured against the income available to pay it. */}
          <KpiCard
            fill={false}
            icon="trending-down"
            compareToTarget
            label={t(`reports.widgets.${tab}.costTotal`)}
            value={costWidget?.value ?? 0}
            target={incomeWidget?.value ?? 0}
            ranges={getCoverageRanges(
              costWidget?.value ?? 0,
              incomeWidget?.value ?? 0,
            )}
            rangeLabels={[
              t('maintenance.fleet.ranges.cost.under'),
              t('maintenance.fleet.ranges.cost.atLimit'),
              t('maintenance.fleet.ranges.cost.over'),
            ]}
            targetLabel={t('maintenance.fleet.ranges.cost.atLimit')}
            formatValue={(value) => formatMoney(value)}
            lowerIsBetter
          />
        </View>
        <View style={{ width: chartWidth, flexShrink: 0 }}>
          {/* Distance has no goal to measure against, so it is a stat tile. */}
          <KpiStatCard
            fill={false}
            icon="speedometer-outline"
            label={t(`reports.widgets.${tab}.distanceTotal`)}
            value={formatKm(distanceWidget?.value ?? 0, 'km')}
            secondaryLabel={t(`reports.widgets.${tab}.avgCostPerDistance`)}
            secondaryValue={formatMoney(avgCostWidget?.value ?? 0)}
            tone="muted"
          />
        </View>
      </View>

      {/* Summary Cards */}
      <View className="flex-row flex-wrap" style={{ gap: GAP, marginTop: 16 }}>
        <SummaryCard
          widget={pick(widgets, 'balance')}
          label={t(`reports.widgets.${tab}.balance`)}
          secondary={{
            label: t(`reports.widgets.${tab}.incomeTotal`),
            widget: pick(widgets, 'incomeTotal'),
          }}
          width={cardWidth}
        />
        <SummaryCard
          widget={pick(widgets, 'incomeTotal')}
          label={t(`reports.widgets.${tab}.incomeTotal`)}
          secondary={{
            label: t(`reports.widgets.${tab}.balance`),
            widget: pick(widgets, 'balance'),
          }}
          width={cardWidth}
        />
        <SummaryCard
          widget={pick(widgets, 'costTotal')}
          label={t(`reports.widgets.${tab}.costTotal`)}
          secondary={{
            label: t(`reports.widgets.${tab}.expenseTotal`),
            widget: pick(widgets, 'expenseTotal'),
          }}
          width={cardWidth}
        />
        <SummaryCard
          widget={pick(widgets, 'distanceTotal')}
          label={t(`reports.widgets.${tab}.distanceTotal`)}
          secondary={{
            label: t(`reports.widgets.${tab}.avgCostPerDistance`),
            widget: pick(widgets, 'avgCostPerDistance'),
          }}
          width={cardWidth}
        />
      </View>
    </View>
  );
}
