import { Text, View } from 'react-native';

import { useAppTheme } from '@/context/settings';
import { formatCompact } from '@/utils/format';

export type BarChartPoint = {
  label: string;
  value: number;
};

type BarChartProps = {
  data: BarChartPoint[];
  color?: string;
  /**
   * Optional second series drawn beside the first, for paired comparisons such
   * as Income vs Expense. Labels are matched by `label`, so both series must
   * cover the same buckets in the same order -- the Reports Center builds them
   * from one `monthBuckets()` call, which guarantees that.
   *
   * Omit it and the component behaves exactly as before (one bar per point).
   */
  compareData?: BarChartPoint[];
  compareColor?: string;
};

const HEIGHT = 140;

export function BarChart({
  data,
  color,
  compareData,
  compareColor,
}: BarChartProps) {
  const { palette } = useAppTheme();
  // No default on the prop: resolve the scheme-correct amber here so callers
  // that pass nothing still get a color that reads on the card.
  const barColor = color ?? palette.amber;
  const paired = Boolean(compareData && compareData.length > 0);
  // Both series share one scale, otherwise the taller series flattens the
  // shorter one and the comparison becomes meaningless.
  const max = Math.max(
    ...data.map((d) => d.value),
    ...(compareData ?? []).map((d) => d.value),
    1,
  );

  const secondColor = compareColor ?? palette.live;

  return (
    <View className="flex-row items-end gap-2">
      {data.map((d, index) => {
        const height = Math.max((d.value / max) * HEIGHT, d.value > 0 ? 6 : 2);
        const other = compareData?.[index];
        const otherHeight =
          other == null
            ? 0
            : Math.max((other.value / max) * HEIGHT, other.value > 0 ? 6 : 2);
        return (
          <View key={d.label} className="flex-1 items-center gap-1.5">
            <View className="flex-row items-end gap-0.5">
              <Text className="font-mono text-[10px] text-foreground-muted">
                {d.value > 0 ? formatCompact(d.value) : ''}
              </Text>
              {paired && other != null && other.value > 0 ? (
                <Text className="font-mono text-[10px] text-foreground-muted">
                  {formatCompact(other.value)}
                </Text>
              ) : null}
            </View>
            <View className="w-full flex-row items-end justify-center gap-0.5">
              {paired ? (
                <>
                  <View
                    className="flex-1 rounded-t-lg"
                    style={{
                      height,
                      backgroundColor: d.value > 0 ? barColor : palette.border,
                    }}
                  />
                  <View
                    className="flex-1 rounded-t-lg"
                    style={{
                      height: otherHeight,
                      backgroundColor:
                        other != null && other.value > 0
                          ? secondColor
                          : palette.border,
                    }}
                  />
                </>
              ) : (
                <View
                  className="w-full rounded-t-lg"
                  style={{
                    height,
                    backgroundColor: d.value > 0 ? barColor : palette.border,
                  }}
                />
              )}
            </View>
            <Text className="font-sans text-xs text-foreground-muted">
              {d.label}
            </Text>
          </View>
        );
      })}
    </View>
  );
}
