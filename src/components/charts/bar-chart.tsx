import { Text, View } from 'react-native';

import { useAppTheme } from '@/context/settings';

export type BarChartPoint = {
  label: string;
  value: number;
};

type BarChartProps = {
  data: BarChartPoint[];
  color?: string;
};

const HEIGHT = 140;

export function BarChart({ data, color = '#F2A93B' }: BarChartProps) {
  const { palette } = useAppTheme();
  const max = Math.max(...data.map((d) => d.value), 1);

  return (
    <View className="flex-row items-end gap-2">
      {data.map((d) => {
        const height = Math.max((d.value / max) * HEIGHT, d.value > 0 ? 6 : 2);
        return (
          <View key={d.label} className="flex-1 items-center gap-1.5">
            <Text className="font-mono text-[10px] text-foreground-muted">
              {d.value > 0 ? d.value.toFixed(0) : ''}
            </Text>
            <View
              className="w-full rounded-t-lg"
              style={{
                height,
                backgroundColor: d.value > 0 ? color : palette.border,
              }}
            />
            <Text className="font-sans text-xs text-foreground-muted">
              {d.label}
            </Text>
          </View>
        );
      })}
    </View>
  );
}