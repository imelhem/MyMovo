import Ionicons from '@expo/vector-icons/Ionicons';
import { Text, View } from 'react-native';

import {
  BulletChart,
  type BulletStatusTone,
} from '@/components/charts/bullet-chart';
import { useAppTheme } from '@/context/settings';
import { useScaledFontSize } from '@/hooks/useDynamicType';

type KpiCardProps = {
  /** Icon shown in the tinted badge next to the label. */
  icon: keyof typeof Ionicons.glyphMap;
  /** Disable fill in an unbounded vertical ScrollView or wrapping grid. */
  fill?: boolean;
  /** Metric name. */
  label: string;
  /** Current value. */
  value: number;
  /** Target / goal value the metric is measured against. */
  target: number;
  /** Ascending band boundaries. */
  ranges: [number, number, number];
  /**
   * Visible band labels. The label of the band the value falls in is also used
   * as the status word, so the legend and the status can never disagree.
   */
  rangeLabels: [string, string, string];
  /** Text for the target marker. */
  targetLabel: string;
  /** Formats the value for display (money, plain number, …). */
  formatValue?: (value: number) => string;
  /** When true the low end of the scale is the good end. */
  lowerIsBetter?: boolean;
  compareToTarget?: boolean;
};

/**
 * Which band a value falls into. The bands are ascending, so the first band is
 * the low end of the scale.
 */
function bandIndexFor(
  value: number,
  ranges: [number, number, number],
): 0 | 1 | 2 {
  const [first, second] = [...ranges].sort((a, b) => a - b);
  if (value <= first) return 0;
  if (value <= second) return 1;
  return 2;
}

/**
 * A single KPI presented as a bullet chart — the pattern the ui-ux-pro-max
 * guidance recommends for "performance vs target" in a dashboard grid: the
 * qualitative bands give context, the bar shows where the metric actually
 * sits, and the marker shows the goal.
 *
 * The value, the target, the band names and the status are all rendered as
 * text, so nothing depends on colour perception alone.
 */
export function KpiCard({
  icon,
  fill = true,
  label,
  value,
  target,
  ranges,
  rangeLabels,
  targetLabel,
  formatValue,
  lowerIsBetter = false,
  compareToTarget = false,
}: KpiCardProps) {
  const { palette } = useAppTheme();
  const labelSize = useScaledFontSize(12, { max: 15 });

  // The status is derived from where the value lands, not hard-coded.
  const band = compareToTarget
    ? value < target
      ? 0
      : value > target
        ? 2
        : 1
    : bandIndexFor(value, ranges);
  const tone: BulletStatusTone = lowerIsBetter
    ? band === 0
      ? 'good'
      : band === 1
        ? 'warn'
        : 'bad'
    : band === 0
      ? 'bad'
      : band === 1
        ? 'warn'
        : 'good';

  const tint =
    tone === 'good'
      ? palette.live
      : tone === 'bad'
        ? palette.danger
        : palette.amber;

  return (
    <View
      className={`${fill ? 'flex-1' : 'shrink-0'} gap-2 rounded-2xl border border-border bg-card p-4`}
    >
      <View className="flex-row items-center gap-2">
        <View
          className="h-7 w-7 items-center justify-center rounded-lg"
          style={{ backgroundColor: `${tint}1F` }}
        >
          <Ionicons name={icon} size={15} color={tint} />
        </View>
        <Text
          numberOfLines={1}
          style={{ fontSize: labelSize }}
          className="flex-1 font-sans-medium uppercase tracking-wide text-foreground-muted"
        >
          {label}
        </Text>
      </View>

      <BulletChart
        value={value}
        target={target}
        ranges={ranges}
        rangeLabels={rangeLabels}
        status={{ label: rangeLabels[band], tone }}
        targetLabel={targetLabel}
        formatValue={formatValue}
        lowerIsBetter={lowerIsBetter}
      />
    </View>
  );
}

type KpiStatCardProps = {
  icon: keyof typeof Ionicons.glyphMap;
  /** Disable fill in an unbounded vertical ScrollView or wrapping grid. */
  fill?: boolean;
  label: string;
  value: string;
  /** Optional second line under the value. */
  secondaryLabel?: string;
  secondaryValue?: string;
  /** Tints the icon badge. */
  tone?: 'brand' | 'live' | 'amber' | 'muted';
};

/**
 * A KPI with no meaningful target (a raw total). A stat tile is the honest
 * pattern here: a bullet chart would need a goal the data does not have.
 */
export function KpiStatCard({
  icon,
  fill = true,
  label,
  value,
  secondaryLabel,
  secondaryValue,
  tone = 'brand',
}: KpiStatCardProps) {
  const { palette } = useAppTheme();
  const labelSize = useScaledFontSize(12, { max: 15 });
  const valueSize = useScaledFontSize(18, { max: 22 });
  const secondarySize = useScaledFontSize(11, { max: 14 });

  const tint =
    tone === 'live'
      ? palette.live
      : tone === 'amber'
        ? palette.amber
        : tone === 'muted'
          ? palette.foregroundMuted
          : palette.brand;

  return (
    <View
      className={`${fill ? 'flex-1' : 'shrink-0'} gap-2 rounded-2xl border border-border bg-card p-4`}
    >
      <View className="flex-row items-center gap-2">
        <View
          className="h-7 w-7 items-center justify-center rounded-lg"
          style={{ backgroundColor: `${tint}1F` }}
        >
          <Ionicons name={icon} size={15} color={tint} />
        </View>
        <Text
          numberOfLines={1}
          style={{ fontSize: labelSize }}
          className="flex-1 font-sans-medium uppercase tracking-wide text-foreground-muted"
        >
          {label}
        </Text>
      </View>

      <Text
        numberOfLines={1}
        style={{ fontSize: valueSize }}
        className="font-mono-semibold text-foreground"
      >
        {value}
      </Text>

      {secondaryLabel && secondaryValue ? (
        <View className="flex-row items-baseline justify-between gap-2">
          <Text
            numberOfLines={1}
            style={{ fontSize: secondarySize }}
            className="font-sans text-foreground-muted"
          >
            {secondaryLabel}
          </Text>
          <Text
            numberOfLines={1}
            style={{ fontSize: secondarySize }}
            className="font-mono text-foreground-muted"
          >
            {secondaryValue}
          </Text>
        </View>
      ) : null}
    </View>
  );
}
