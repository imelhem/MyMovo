/**
 * Reports Center — KPI presentation.
 *
 * LAYOUT RULES THAT DRIVE THIS FILE
 * ---------------------------------
 * A KPI tile must never be narrower than 180pt. Below that the uppercase
 * letter-spaced title starts breaking one character per line and the number
 * shreds across lines -- which is exactly what a shrinking `flex-1` grid
 * produced. So width is decided ONCE, from the viewport, and never negotiated
 * per tile.
 *
 * The tiles therefore render in a horizontal carousel on a phone (one card
 * visible, swipe for the rest) instead of a multi-column grid that tries to fit
 * 13 refuelling KPIs onto a 320pt screen.
 */
import Ionicons from '@expo/vector-icons/Ionicons';
import type { ReactNode } from 'react';
import {
  Alert,
  Pressable,
  ScrollView,
  Text,
  useWindowDimensions,
  View,
} from 'react-native';

import { BarChart } from '@/components/charts/bar-chart';
import { DonutChart } from '@/components/charts/donut-chart';
import { LineChart } from '@/components/charts/line-chart';
import { useAppTheme } from '@/context/settings';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import { chartColors } from '@/lib/theme';
import {
  formatCompact,
  formatEfficiency,
  formatKm,
  formatMoney,
  formatMoneyCompact,
} from '@/utils/format';

import type {
  ChartSpec,
  MetricKind,
  UnitBreakdown,
  Widget,
} from '@/reports/types';

/** Below this width, cards sit in a carousel. Above it, a wrap grid. */
const GRID_MIN_WIDTH = 900;
const MIN_CARD = 180;
const MAX_CARD = 240;
const GAP = 12;
const SCREEN_PADDING = 32;

/**
 * How many cards fit without any of them dropping under MIN_CARD.
 *
 * Derived rather than hardcoded per device, because a 320pt phone and a 480pt
 * phone are both "phones" but fit different numbers of cards. On a narrow
 * screen this returns 1, which is the requirement: never squeeze.
 */
export function cardsPerRow(screenWidth: number): number {
  if (screenWidth >= GRID_MIN_WIDTH) {
    const available = screenWidth - SCREEN_PADDING;
    return Math.max(2, Math.floor((available + GAP) / (MIN_CARD + GAP)));
  }
  const available = screenWidth - SCREEN_PADDING;
  const two = (available - GAP) / 2;
  return two >= MIN_CARD ? 2 : 1;
}

function unitSuffix(unit: UnitBreakdown['unit']): string {
  if (unit === 'hours') return 'hrs';
  if (unit === 'volume') return 'L';
  return unit;
}

/** Full-precision text, revealed on tap. */
function fullValue(kind: MetricKind, value: number, unit?: string): string {
  if (!Number.isFinite(value)) return '—';
  switch (kind) {
    case 'money':
      return formatMoney(value);
    case 'distance':
      return unit
        ? `${formatKm(value, unit === 'mi' ? 'mi' : 'km')}`
        : String(value);
    case 'electricConsumption':
      return `${formatCompact(value)} kWh/100 ${unit === 'mi' ? 'mi' : 'km'}`;
    case 'efficiency':
      return formatEfficiency(value);
    case 'pricePerVolume':
      return `${formatMoney(value)}/${unit ?? 'L'}`;
    case 'pricePerDistance':
      return `${formatMoney(value)}/${unit ?? 'km'}`;
    default:
      return formatCompact(value);
  }
}

/** Tile-sized text: compact magnitude so it cannot overflow 180pt. */
function compactValue(kind: MetricKind, value: number, unit?: string): string {
  if (!Number.isFinite(value)) return '—';
  switch (kind) {
    case 'money':
      return formatMoneyCompact(value);
    case 'distance':
      return unit === 'hours'
        ? `${formatCompact(value)} hrs`
        : `${formatCompact(value)} ${unit ?? 'km'}`;
    case 'electricConsumption':
      return `${formatCompact(value)} kWh/100 ${unit === 'mi' ? 'mi' : 'km'}`;
    case 'efficiency':
      return formatEfficiency(value);
    case 'pricePerVolume':
      return `${formatMoneyCompact(value)}/${unit ?? 'L'}`;
    case 'pricePerDistance':
      return `${formatMoneyCompact(value)}/${unit ?? 'km'}`;
    default:
      return formatCompact(value);
  }
}

export function StatTile({
  widget,
  tab,
  width,
}: {
  widget: Widget;
  tab: string;
  width: number;
}) {
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const label = t(`reports.widgets.${tab}.${widget.key}`);
  const breakdown = widget.byUnit;
  const multi = Boolean(breakdown && breakdown.length > 1);
  const singleUnit = breakdown?.[0] ? unitSuffix(breakdown[0].unit) : undefined;

  // Under All Vehicles a blended distance is meaningless, so the headline is
  // replaced by one row per unit group.
  const displayUnit = multi ? undefined : singleUnit;
  const primary = multi ? null : widget.value;
  const shown = multi
    ? null
    : compactValue(widget.kind, primary ?? NaN, displayUnit);
  const exact = multi
    ? null
    : fullValue(widget.kind, primary ?? NaN, displayUnit);

  const tone =
    widget.kind === 'money' && (widget.value ?? 0) < 0
      ? palette.danger
      : palette.foreground;

  const onPress = () => {
    // A blended multi-unit tile has no single exact figure to show, and a value
    // that is already compact gains nothing from a tap.
    if (multi || primary == null || shown === exact) {
      return;
    }
    Alert.alert(label, exact ?? '');
  };

  return (
    <Pressable
      accessibilityRole="button"
      accessibilityLabel={
        multi
          ? breakdown!
              .map((row) => `${row.unit} ${row.value ?? '—'}`)
              .join(', ')
          : `${label}: ${exact ?? '—'}`
      }
      accessibilityHint={multi ? undefined : t('reports.kpi.showFullValue')}
      onPress={onPress}
      style={{ width }}
      className="min-h-11 justify-center rounded-2xl border border-border bg-card p-4 active:opacity-70"
    >
      <Text
        numberOfLines={2}
        className="font-sans-medium text-xs uppercase tracking-wide text-foreground-muted"
      >
        {label}
      </Text>

      {multi ? (
        <View className="mt-1.5 gap-1">
          {breakdown!.map((row) => (
            <View
              key={row.unit}
              className="flex-row items-baseline justify-between"
            >
              <Text className="font-sans text-[11px] text-foreground-muted">
                {unitSuffix(row.unit)}
              </Text>
              <Text className="font-mono-semibold text-sm text-foreground">
                {compactValue(
                  widget.kind,
                  row.value ?? NaN,
                  unitSuffix(row.unit),
                )}
              </Text>
            </View>
          ))}
        </View>
      ) : (
        <Text
          numberOfLines={1}
          adjustsFontSizeToFit
          minimumFontScale={0.6}
          className="mt-1 font-mono-semibold text-2xl"
          style={{ color: tone }}
        >
          {shown}
        </Text>
      )}

      {widget.secondaryKey && widget.secondaryValue != null ? (
        <Text
          numberOfLines={1}
          className="mt-0.5 font-sans text-[11px] text-foreground-muted"
        >
          {t(`reports.widgets.${tab}.${widget.secondaryKey}`)}
        </Text>
      ) : null}
    </Pressable>
  );
}

/**
 * KPI carousel / grid.
 *
 * Phone: one card, swipe for the rest. Wider: two, then a wrap grid. Cards are
 * always >= MIN_CARD wide, which is the whole point -- the previous flex-wrap of
 * `flex-1 min-w-[140px]` tiles let the width collapse until the text broke
 * vertically.
 */
export function KpiRow({ widgets, tab }: { widgets: Widget[]; tab: string }) {
  const { width } = useWindowDimensions();
  const perRow = cardsPerRow(width);
  const grid = width >= GRID_MIN_WIDTH;
  // Identical arithmetic for both layouts; only the container differs.
  const cardWidth = Math.min(
    MAX_CARD,
    Math.max(MIN_CARD, (width - SCREEN_PADDING - GAP * (perRow - 1)) / perRow),
  );

  if (grid) {
    return (
      <View className="flex-row flex-wrap" style={{ gap: GAP }}>
        {widgets.map((widget) => (
          <StatTile
            key={widget.key}
            widget={widget}
            tab={tab}
            width={cardWidth}
          />
        ))}
      </View>
    );
  }

  return (
    <ScrollView
      horizontal
      showsHorizontalScrollIndicator={false}
      contentContainerClassName="pr-4"
      style={{ gap: GAP }}
      // One card per screenful on a phone, two on a tablet: a horizontal
      // carousel has no scrollbar on mobile, so it is announced as adjustable
      // and the swipe affordance is implicit.
      accessibilityRole="adjustable"
    >
      {widgets.map((widget) => (
        <StatTile
          key={widget.key}
          widget={widget}
          tab={tab}
          width={cardWidth}
        />
      ))}
    </ScrollView>
  );
}

export function ChartCard({
  chart,
  tab,
  sliceFilter,
}: {
  chart: ChartSpec;
  tab: string;
  /**
   * Restricts a donut chart to one slice. This is a PRESENTATION filter only:
   * the dataset and every report calculation are untouched, so a deep link
   * carrying `?category=fuel` narrows what is shown without changing what was
   * computed.
   */
  sliceFilter?: string;
}) {
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const title = t(`reports.charts.${tab}.${chart.key}`);
  const colors = chartColors(palette);

  let body: ReactNode = null;
  if (chart.kind === 'bar') {
    const [first, second] = chart.series;
    body =
      first && first.points.length > 0 ? (
        <>
          <BarChart
            data={first.points}
            color={colors[0]}
            compareData={second?.points}
            compareColor={colors[3]}
          />
          {second ? (
            <View className="mt-3 flex-row flex-wrap gap-4">
              {[first, second].map((series) => (
                <View
                  key={series.nameKey}
                  className="flex-row items-center gap-1.5"
                >
                  <View
                    className="h-2.5 w-2.5 rounded-full"
                    style={{
                      backgroundColor: series === first ? colors[0] : colors[3],
                    }}
                  />
                  <Text className="font-sans text-xs text-foreground-muted">
                    {t(series.nameKey)}
                  </Text>
                </View>
              ))}
            </View>
          ) : null}
        </>
      ) : null;
  } else if (chart.kind === 'line') {
    body =
      chart.points.length >= 2 ? (
        <LineChart
          points={chart.points}
          color={palette.brand}
          {...(chart.unitKey ? { yUnit: t(chart.unitKey) } : {})}
        />
      ) : null;
  } else if (chart.kind === 'donut') {
    const slices = sliceFilter
      ? chart.slices.filter((slice) => slice.label === sliceFilter)
      : chart.slices;
    body =
      slices.length > 0 ? (
        <DonutChart
          data={slices.map((slice, index) => ({
            ...slice,
            color: colors[index % colors.length],
          }))}
        />
      ) : null;
  }

  return (
    <View className="gap-4 rounded-3xl border border-border bg-card p-4">
      <Text className="font-sans-semibold text-base text-foreground">
        {title}
      </Text>
      {chart.kind === 'bar' && chart.key.startsWith('vehicle') && body ? (
        <ScrollView horizontal showsHorizontalScrollIndicator>
          <View
            style={{
              minWidth: Math.max(
                280,
                (chart.series[0]?.points.length ?? 0) * 110,
              ),
            }}
          >
            {body}
          </View>
        </ScrollView>
      ) : (
        (body ?? (
          <View className="items-center gap-1.5 py-6">
            <Ionicons
              name="stats-chart-outline"
              size={22}
              color={palette.foregroundMuted}
            />
            <Text className="text-center font-sans text-sm text-foreground-muted">
              {t('reports.empty.noData')}
            </Text>
          </View>
        ))
      )}
    </View>
  );
}
