import { Text, View } from 'react-native';

import { useAppTheme } from '@/context/settings';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import { formatCompact } from '@/utils/format';
import { Circle, G, Svg } from '@/lib/svg';

export type DonutSlice = {
  label: string;
  value: number;
  color: string;
};

type DonutChartProps = {
  data: DonutSlice[];
};

const SIZE = 160;
const STROKE = 26;
const R = (SIZE - STROKE) / 2;
const C = 2 * Math.PI * R;

export function DonutChart({ data }: DonutChartProps) {
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const total = data.reduce((sum, d) => sum + d.value, 0);
  if (total <= 0) {
    return null;
  }

  const segments = data.reduce<
    { d: DonutSlice; dash: number; start: number }[]
  >((acc, d) => {
    const dash = (d.value / total) * C;
    const start =
      acc.length > 0 ? acc[acc.length - 1].start + acc[acc.length - 1].dash : 0;
    acc.push({ d, dash, start });
    return acc;
  }, []);

  return (
    <View className="flex-row items-center gap-5">
      <View style={{ width: SIZE, height: SIZE }}>
        <Svg width="100%" height="100%" viewBox={`0 0 ${SIZE} ${SIZE}`}>
          <Circle
            cx={SIZE / 2}
            cy={SIZE / 2}
            r={R}
            stroke={palette.card}
            strokeWidth={STROKE}
            fill="none"
          />
          {/* One rotation on the parent instead of `rotation`/`origin` on every
              segment.

              react-native-svg's web build turns the `origin` prop into a
              kebab-case `transform-origin` DOM key, which React rejects
              ("Invalid DOM property `transform-origin`"), and it has no
              handling for `rotation` at all -- that is not an SVG attribute, so
              the browser silently dropped it and the donut rendered unrotated.
              A plain `transform` string is valid on web AND parsed by native
              react-native-svg, and it also collapses N transforms into one. */}
          <G transform={`rotate(-90, ${SIZE / 2}, ${SIZE / 2})`}>
            {segments.map(({ d, dash, start }) => (
              <Circle
                key={d.label}
                cx={SIZE / 2}
                cy={SIZE / 2}
                r={R}
                stroke={d.color}
                strokeWidth={STROKE}
                fill="none"
                strokeDasharray={`${Math.max(dash - 2, 0.5)} ${C}`}
                strokeDashoffset={-start}
              />
            ))}
          </G>
        </Svg>
        <View className="absolute inset-0 items-center justify-center">
          <Text className="font-mono-bold text-2xl text-foreground">
            {formatCompact(total)}
          </Text>
          <Text className="font-sans text-xs text-foreground-muted">
            {t('common.expenseCount', { count: total })}
          </Text>
        </View>
      </View>
      <View className="flex-1 gap-2">
        {data.map((d) => (
          <View key={d.label} className="flex-row items-center gap-2">
            <View
              className="h-3 w-3 rounded-full"
              style={{ backgroundColor: d.color }}
            />
            <Text
              className="flex-1 font-sans text-[13px] text-foreground"
              numberOfLines={1}
            >
              {d.label}
            </Text>
            <Text className="font-mono-medium text-[13px] text-foreground-muted">
              {((d.value / total) * 100).toFixed(0)}%
            </Text>
          </View>
        ))}
      </View>
    </View>
  );
}
