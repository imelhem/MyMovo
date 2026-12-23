import { Platform, View, Text } from 'react-native';
import Animated, {
  useDerivedValue,
  withTiming,
  Easing,
  useAnimatedProps,
} from 'react-native-reanimated';
import { useAppTheme } from '@/context/settings';
import { Svg, Rect, Line } from '@/lib/svg';
import { hexWithAlpha } from '@/lib/theme';
import { useScaledFontSize } from '@/hooks/useDynamicType';
import { useReducedMotion } from '@/hooks/useReducedMotion';

export type BulletStatusTone = 'good' | 'warn' | 'bad';

type BulletChartProps = {
  /** Current performance value */
  value: number;
  /** Target value */
  target: number;
  /**
   * Qualitative band boundaries, ascending: [band-1 end, band-2 end,
   * axis maximum]. The three bands are drawn left to right in that order, so a
   * negative domain (net balance) and a "lower is better" metric both stay
   * geometrically valid.
   */
  ranges: [number, number, number];
  /** Logical width of the chart's coordinate space; it scales to the card. */
  viewWidth?: number;
  /** Chart height */
  height?: number;
  /** Value label suffix */
  valueSuffix?: string;
  /**
   * Formats the value for display. Defaults to one decimal place; pass
   * `formatMoney` (or any formatter) for currency metrics.
   */
  formatValue?: (value: number) => string;
  /** Label for the metric */
  label?: string;
  /**
   * Visible text for each qualitative band, shown as a legend under the chart.
   * Colour is supplementary — the words carry the meaning.
   */
  rangeLabels?: [string, string, string];
  /**
   * Text status shown beside the value. The wording carries the meaning so the
   * state is never communicated by colour alone.
   */
  status?: { label: string; tone: BulletStatusTone };
  /** Unit for target */
  targetLabel?: string;
  /** Animation duration in ms */
  animationDuration?: number;
  /**
   * When true the axis is read right-to-left: the GOOD band is the one at the
   * LOW end of the scale (costs, reminders, defects). Band geometry is
   * unaffected; only the colour assignment is mirrored.
   */
  lowerIsBetter?: boolean;
};

const VIEW_WIDTH = 280;
const DEFAULT_HEIGHT = 34;
const PAD_LEFT = 2;
const PAD_RIGHT = 2;
const PAD_TOP = 6;
const PAD_BOTTOM = 4;

/**
 * Reanimated's `Animated` proxy does not expose react-native-svg primitives,
 * so the animated shapes have to be created explicitly. Module scope, so the
 * wrapper identity is stable across renders.
 */
const AnimatedRect = Animated.createAnimatedComponent(Rect);
const AnimatedLine = Animated.createAnimatedComponent(Line);

export function BulletChart({
  value,
  target,
  ranges,
  viewWidth = VIEW_WIDTH,
  height = DEFAULT_HEIGHT,
  valueSuffix = '',
  formatValue,
  label,
  rangeLabels,
  status,
  targetLabel = 'Target',
  animationDuration = 800,
  lowerIsBetter = false,
}: BulletChartProps) {
  const { palette } = useAppTheme();
  const reduceMotion = useReducedMotion();

  // Dynamic Type scaled font sizes
  const labelSize = useScaledFontSize(12, { max: 15 });
  const valueSize = useScaledFontSize(15, { max: 19 });
  const detailSize = useScaledFontSize(10, { max: 13 });
  const legendSize = useScaledFontSize(9, { max: 12 });

  // Ascending band boundaries: the first two are the band edges, the third is
  // the axis maximum. Sorting keeps the geometry valid no matter how the caller
  // ordered them.
  const bounds = [...ranges].sort((a, b) => a - b) as [number, number, number];
  const [bandOneEnd, bandTwoEnd, axisMax] = bounds;

  // The axis has to contain the value, the target and every band edge.
  const axisMin = Math.min(bandOneEnd, value, target);
  const axisMaxValue = Math.max(bandTwoEnd, axisMax, value, target);
  const axisSpan = axisMaxValue - axisMin || 1;

  const trackLeft = PAD_LEFT;
  const trackRight = viewWidth - PAD_RIGHT;
  const trackWidth = trackRight - trackLeft;

  const scaleX = (input: number) =>
    trackLeft + ((input - axisMin) / axisSpan) * trackWidth;

  const rangeColors = lowerIsBetter
    ? [
        hexWithAlpha(palette.live, 0.32),   // Good (low end)
        hexWithAlpha(palette.amber, 0.32),  // Satisfactory
        hexWithAlpha(palette.danger, 0.32), // Poor (high end)
      ]
    : [
        hexWithAlpha(palette.danger, 0.32), // Poor (low end)
        hexWithAlpha(palette.amber, 0.32),  // Satisfactory
        hexWithAlpha(palette.live, 0.32),  // Good (high end)
      ];

  const valueX = scaleX(value);
  const targetX = scaleX(target);

  // Band edges on the track, clamped so no band can render with a negative width.
  const bandOneStart = scaleX(axisMin);
  const bandOneWidth = Math.max(0, scaleX(bandOneEnd) - bandOneStart);
  const bandTwoWidth = Math.max(0, scaleX(bandTwoEnd) - scaleX(bandOneEnd));
  const bandThreeWidth = Math.max(0, trackRight - scaleX(bandTwoEnd));

  const statusColor =
    status?.tone === 'good'
      ? palette.live
      : status?.tone === 'bad'
        ? palette.danger
        : palette.amber;

  const displayValue = formatValue
    ? formatValue(value)
    : `${value.toFixed(1)}${valueSuffix}`;
  const displayTarget = formatValue
    ? formatValue(target)
    : `${target}${valueSuffix}`;

  // Animate on mount
  const animatedWidthDerived = useDerivedValue(() => {
    if (reduceMotion) {
      return Math.max(0, valueX - trackLeft);
    }
    return withTiming(Math.max(0, valueX - trackLeft), {
      duration: animationDuration,
      easing: Easing.out(Easing.cubic),
    });
  });

  const animatedTargetOpacityDerived = useDerivedValue(() => {
    if (reduceMotion) {
      return 1;
    }
    return withTiming(1, {
      duration: animationDuration / 2,
      easing: Easing.out(Easing.quad),
    });
  });

  const animatedBarProps = useAnimatedProps(() => ({
    width: animatedWidthDerived.value,
  }));

  const animatedTargetProps = useAnimatedProps(() => ({
    opacity: animatedTargetOpacityDerived.value,
  }));

  // Accessible description: the number, the target and the status in words.
  const chartDescription = [
    `Bullet chart for ${label || 'metric'}.`,
    `Current value: ${displayValue}.`,
    `Target: ${displayTarget}.`,
    status ? `Status: ${status.label}.` : '',
    rangeLabels
      ? `Bands: ${rangeLabels[0]}, ${rangeLabels[1]}, ${rangeLabels[2]}.`
      : '',
  ]
    .filter(Boolean)
    .join(' ');

  return (
    <View accessibilityLabel={chartDescription} accessibilityRole="image">
      {label ? (
        <Text
          style={{
            fontSize: labelSize,
            fontWeight: '600',
            color: palette.foreground,
          }}
        >
          {label}
        </Text>
      ) : null}

      {/* The chart scales to the card width, so it can never overflow. */}
      <Svg
        width="100%"
        height={height}
        viewBox={`0 0 ${viewWidth} ${height}`}
      >
        {/* Qualitative ranges */}
        <Rect
          x={bandOneStart}
          y={PAD_TOP}
          width={bandOneWidth}
          height={height - PAD_TOP - PAD_BOTTOM}
          fill={rangeColors[0]}
        />
        <Rect
          x={scaleX(bandOneEnd)}
          y={PAD_TOP}
          width={bandTwoWidth}
          height={height - PAD_TOP - PAD_BOTTOM}
          fill={rangeColors[1]}
        />
        <Rect
          x={scaleX(bandTwoEnd)}
          y={PAD_TOP}
          width={bandThreeWidth}
          height={height - PAD_TOP - PAD_BOTTOM}
          fill={rangeColors[2]}
        />

        {/* Target marker: a solid 3px rule, per the bullet-chart spec. */}
        <AnimatedLine
          animatedProps={animatedTargetProps}
          x1={targetX}
          y1={PAD_TOP - 3}
          x2={targetX}
          y2={height - PAD_BOTTOM + 3}
          stroke={palette.foreground}
          strokeWidth={3}
        />

        {/* Actual value bar - animated */}
        <AnimatedRect
          x={trackLeft}
          y={PAD_TOP + 5}
          height={height - PAD_TOP - PAD_BOTTOM - 10}
          fill={palette.brand}
          rx={3}
          animatedProps={animatedBarProps}
        />

        {/* Current value marker */}
        <Line
          x1={valueX}
          y1={PAD_TOP - 3}
          x2={valueX}
          y2={height - PAD_BOTTOM + 3}
          stroke={palette.brand}
          strokeWidth={3}
        />
      </Svg>

      {/* Value, status and target — all as text, so nothing depends on colour. */}
      <View className="mt-1 flex-row items-baseline justify-between gap-2">
        <Text
          numberOfLines={1}
          style={{
            fontSize: valueSize,
            fontWeight: '700',
            color: palette.foreground,
            flexShrink: 1,
          }}
        >
          {displayValue}
        </Text>
        {status ? (
          <Text
            numberOfLines={1}
            style={{
              fontSize: detailSize,
              fontWeight: '700',
              color: statusColor,
            }}
          >
            {status.label}
          </Text>
        ) : null}
      </View>

      <View className="flex-row items-center justify-between gap-2">
        <Text
          numberOfLines={1}
          style={{
            fontSize: detailSize,
            color: palette.foregroundMuted,
            flexShrink: 1,
          }}
        >
          {targetLabel}: {displayTarget}
        </Text>
      </View>

      {/* Band legend. A legend row never overlaps, whatever the card width. */}
      {rangeLabels ? (
        <View
          className="mt-1 flex-row items-start gap-2"
          {...(Platform.OS === 'web'
            ? {}
            : {
                accessibilityElementsHidden: true,
                importantForAccessibility: 'no-hide-descendants',
              })}
        >
          {rangeLabels.map((text, index) => {
            return (
              <View key={`${text}-${index}`} className="flex-1 flex-row items-start gap-1">
                <View
                  className="mt-0.5 h-2 w-2 rounded-full"
                  style={{ backgroundColor: rangeColors[index] }}
                />
                <Text
                  numberOfLines={2}
                  style={{
                    fontSize: legendSize,
                    lineHeight: legendSize + 2,
                    color: palette.foregroundMuted,
                    flexShrink: 1,
                  }}
                >
                  {text}
                </Text>
              </View>
            );
          })}
        </View>
      ) : null}
    </View>
  );
}
