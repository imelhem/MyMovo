import { Platform, Text, View } from 'react-native';
import { useCallback, useEffect, useRef, useState } from 'react';

import { useAppTheme } from '@/context/settings';
import { formatCompact } from '@/utils/format';
import { Svg, Circle, Line, Polyline } from '@/lib/svg';
import { useReducedMotion } from '@/hooks/useReducedMotion';
import { useScaledFontSize } from '@/hooks/useDynamicType';

export type LineChartPoint = {
  x: number;
  y: number;
};

type LineChartProps = {
  points: LineChartPoint[];
  color?: string;
  yUnit?: string;
  xAxisLabels?: { first: string; last: string };
  keyboardNavigation?: boolean;
  showTooltip?: boolean;
};

const VIEW_W = 320;
const VIEW_H = 150;
const PAD_X = 12;
const PAD_Y = 12;

export function LineChart({
  points,
  color,
  yUnit = 'L/100',
  xAxisLabels,
  keyboardNavigation = false,
  showTooltip = true,
}: LineChartProps) {
  const { palette } = useAppTheme();
  const reduceMotion = useReducedMotion();
  const stroke = color ?? palette.teal;

  const focusedIndexRef = useRef(0);
  const chartRef = useRef<View>(null);
  const [tooltipVisible, setTooltipVisible] = useState(false);
  const [tooltipIndex, setTooltipIndex] = useState<number | null>(null);
  const [containerWidth, setContainerWidth] = useState(VIEW_W);

  const handleKeyDown = useCallback(
    (event: KeyboardEvent) => {
      let newIndex = focusedIndexRef.current;
      switch (event.key) {
        case 'ArrowRight':
        case 'ArrowDown':
          event.preventDefault();
          newIndex = Math.min(focusedIndexRef.current + 1, points.length - 1);
          break;
        case 'ArrowLeft':
        case 'ArrowUp':
          event.preventDefault();
          newIndex = Math.max(focusedIndexRef.current - 1, 0);
          break;
        case 'Home':
          event.preventDefault();
          newIndex = 0;
          break;
        case 'End':
          event.preventDefault();
          newIndex = points.length - 1;
          break;
        default:
          return;
      }
      focusedIndexRef.current = newIndex;
      chartRef.current?.focus?.();
    },
    [points.length],
  );

  useEffect(() => {
    // WEB ONLY. React Native sets `global.window = global`, so `window`
    // exists on native — but it has no `addEventListener`, and calling it
    // throws "undefined is not a function" and crashes the release build.
    if (!keyboardNavigation || Platform.OS !== 'web' || typeof window === 'undefined') {
      return;
    }
    if (typeof window.addEventListener !== 'function') {
      return;
    }
    window.addEventListener('keydown', handleKeyDown);
    return () => {
      window.removeEventListener('keydown', handleKeyDown);
    };
  }, [keyboardNavigation, handleKeyDown]);

  if (points.length === 0) {
    return null;
  }

  const xs = points.map((p) => p.x);
  const ys = points.map((p) => p.y);
  const minX = Math.min(...xs);
  const maxX = Math.max(...xs);
  const minY = Math.min(...ys);
  const maxY = Math.max(...ys);

  const spanX = maxX - minX || 1;
  const spanY = maxY - minY || 1;

  const coords = points.map((p) => {
    return {
      px: PAD_X + ((p.x - minX) / spanX) * (VIEW_W - PAD_X * 2),
      py: VIEW_H - PAD_Y - ((p.y - minY) / spanY) * (VIEW_H - PAD_Y * 2),
    };
  });

  const line = coords
    .map((c, i) => {
      return `${i === 0 ? '' : ' '}${c.px},${c.py}`;
    })
    .join(' ');

  const gridYs = [0.25, 0.5, 0.75].map((t) => {
    return PAD_Y + t * (VIEW_H - PAD_Y * 2);
  });
  const last = coords[coords.length - 1];
  const first = coords[0];

  const focusedIndex = focusedIndexRef.current;
  const focusedPoint = points[focusedIndex];
  const tooltipPoint = tooltipIndex !== null ? points[tooltipIndex] : null;
  const tooltipCoord = tooltipIndex !== null ? coords[tooltipIndex] : null;

  const chartDescription = `Line chart with ${points.length} data points. Range: ${minY.toFixed(1)} to ${maxY.toFixed(1)} ${yUnit}.`;

  const focusDescription = focusedPoint
    ? `Focused on data point ${focusedIndex + 1} of ${points.length}. X: ${focusedPoint.x.toFixed(1)}, Y: ${focusedPoint.y.toFixed(1)} ${yUnit}.`
    : '';

  const tooltipDescription = tooltipPoint
    ? `Tooltip for data point ${tooltipIndex! + 1} of ${points.length}. X: ${tooltipPoint.x.toFixed(1)}, Y: ${tooltipPoint.y.toFixed(1)} ${yUnit}.`
    : '';

  /**
   * The SVG scales to the container width, so a pointer position has to be
   * mapped back into the viewBox before it can be compared with a point.
   */
  const pointAtPointer = (elementX: number) => {
    const ratio = containerWidth / VIEW_W;
    const viewX = elementX / ratio;
    let closestIndex = 0;
    let minDist = Infinity;
    coords.forEach((c, i) => {
      const dist = Math.abs(c.px - viewX);
      if (dist < minDist) {
        minDist = dist;
        closestIndex = i;
      }
    });
    return closestIndex;
  };

  /**
   * React Native's `View` does not declare the DOM mouse props, but
   * react-native-web forwards them, so the tooltip works on the web build.
   */
  const webMouseProps = {
    onMouseEnter: () => {
      setTooltipVisible(true);
    },
    onMouseLeave: () => {
      setTooltipVisible(false);
      setTooltipIndex(null);
    },
    onMouseMove: (event: {
      nativeEvent: { locationX: number; pageX: number };
    }) => {
      if (!showTooltip) return;
      setTooltipIndex(pointAtPointer(event.nativeEvent.locationX));
      setTooltipVisible(true);
    },
  } as unknown as React.ComponentProps<typeof View>;

  return (
    <View
      ref={chartRef}
      accessibilityLabel={chartDescription}
      accessibilityRole="image"
      tabIndex={keyboardNavigation ? 0 : -1}
      onFocus={() => {
        focusedIndexRef.current = 0;
      }}
      onLayout={(event) => {
        setContainerWidth(event.nativeEvent.layout.width);
      }}
      onTouchStart={(event) => {
        if (!showTooltip) return;
        setTooltipIndex(pointAtPointer(event.nativeEvent.locationX));
        setTooltipVisible(true);
      }}
      onTouchEnd={() => {
        setTooltipVisible(false);
        setTooltipIndex(null);
      }}
      onTouchCancel={() => {
        setTooltipVisible(false);
        setTooltipIndex(null);
      }}
      {...webMouseProps}
    >
      <Svg
        width="100%"
        height={VIEW_H}
        viewBox={`0 0 ${VIEW_W} ${VIEW_H}`}
      >
        {gridYs.map((gy) => {
          return (
            <Line
              key={gy}
              x1={PAD_X}
              y1={gy}
              x2={VIEW_W - PAD_X}
              y2={gy}
              stroke={palette.border}
              strokeWidth={1}
              strokeDasharray="3 4"
            />
          );
        })}
        <Polyline
          points={line}
          fill="none"
          stroke={stroke}
          strokeWidth={2.5}
          opacity={reduceMotion ? 1 : 1}
        />
        {coords.slice(1, -1).map((c, i) => {
          const isFocused = i === focusedIndex;
          return (
            <Circle
              key={i}
              cx={c.px}
              cy={c.py}
              r={isFocused ? 6 : 3}
              fill={isFocused ? stroke : palette.card}
              stroke={isFocused ? 'transparent' : stroke}
              strokeWidth={isFocused ? 0 : 2}
            />
          );
        })}
        <Circle
          cx={first.px}
          cy={first.py}
          r={focusedIndex === 0 ? 6 : 4}
          fill={stroke}
        />
        <Circle
          cx={last.px}
          cy={last.py}
          r={focusedIndex === points.length - 1 ? 6 : 4}
          fill={stroke}
        />
      </Svg>
      <View className="mt-1 flex-row justify-between">
        <Text
          className="font-sans text-xs text-foreground-muted"
          accessibilityLabel={`Minimum: ${minY >= 10000 ? formatCompact(minY) : minY.toFixed(1)}`}
        >
          {minY >= 10000 ? formatCompact(minY) : minY.toFixed(1)}
        </Text>
        <Text
          className="font-sans text-xs text-foreground-muted"
          accessibilityLabel={`Maximum: ${maxY.toFixed(1)} ${yUnit}`}
        >
          {maxY.toFixed(1)} {yUnit}
        </Text>
      </View>
      {xAxisLabels ? (
        <View className="flex-row justify-between">
          <Text
            className="font-sans text-xs text-foreground-muted"
            accessibilityLabel={`Start: ${xAxisLabels.first}`}
          >
            {xAxisLabels.first}
          </Text>
          <Text
            className="font-sans text-xs text-foreground-muted"
            accessibilityLabel={`End: ${xAxisLabels.last}`}
          >
            {xAxisLabels.last}
          </Text>
        </View>
      ) : null}
      {keyboardNavigation && focusedPoint ? (
        <View
          className="mt-2 p-2 bg-background-elevated rounded-xl border border-border"
          accessibilityLiveRegion="polite"
        >
          <Text
            style={{
              fontSize: useScaledFontSize(11, { max: 14 }),
              fontWeight: '600',
              color: palette.brand,
            }}
            accessibilityLabel={`Focused data point: ${focusDescription}`}
          >
            {focusDescription}
          </Text>
        </View>
      ) : null}
      {showTooltip && tooltipVisible && tooltipPoint && tooltipCoord ? (
        <View
          style={{
            position: 'absolute',
            left: (tooltipCoord.px / VIEW_W) * containerWidth + 10,
            top: (tooltipCoord.py / VIEW_H) * VIEW_H - 50,
            backgroundColor: palette.backgroundElevated,
            borderWidth: 1,
            borderColor: palette.border,
            borderRadius: 8,
            padding: 8,
            paddingHorizontal: 12,
            shadowColor: '#000',
            shadowOffset: { width: 0, height: 2 },
            shadowOpacity: 0.1,
            shadowRadius: 4,
            elevation: 4,
            zIndex: 100,
          }}
          accessibilityLabel={tooltipDescription}
          accessibilityRole="text"
        >
          <Text style={{ fontWeight: '600', color: palette.brand, fontSize: 12 }}>
            {tooltipPoint.x.toFixed(1)}
          </Text>
          <Text style={{ color: palette.foreground, fontSize: 12 }}>
            {tooltipPoint.y.toFixed(1)} {yUnit}
          </Text>
        </View>
      ) : null}
    </View>
  );
}
