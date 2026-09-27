import { Text, View } from 'react-native';
import { useAppTheme } from '@/context/settings';
import { Svg, Circle, Line, Polyline } from '@/lib/svg';

export type LineChartPoint = {
  x: number;
  y: number;
};

type LineChartProps = {
  points: LineChartPoint[];
  color?: string;
  yUnit?: string;
  xAxisLabels?: { first: string; last: string };
};

const WIDTH = 320;
const HEIGHT = 150;
const PAD_X = 12;
const PAD_Y = 12;

export function LineChart({
  points,
  color,
  yUnit = 'L/100',
  xAxisLabels,
}: LineChartProps) {
  const { palette } = useAppTheme();
  // No default on the prop: resolve the scheme-correct teal here so callers
  // that pass nothing still get a color that reads on the card.
  const stroke = color ?? palette.teal;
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

  const coords = points.map((p) => ({
    px: PAD_X + ((p.x - minX) / spanX) * (WIDTH - PAD_X * 2),
    py: HEIGHT - PAD_Y - ((p.y - minY) / spanY) * (HEIGHT - PAD_Y * 2),
  }));

  const line = coords
    .map((c, i) => `${i === 0 ? '' : ' '}${c.px},${c.py}`)
    .join(' ');

  const gridYs = [0.25, 0.5, 0.75].map((t) => PAD_Y + t * (HEIGHT - PAD_Y * 2));
  const last = coords[coords.length - 1];
  const first = coords[0];

  return (
    <View>
      <Svg width="100%" height={HEIGHT} viewBox={`0 0 ${WIDTH} ${HEIGHT}`}>
        {gridYs.map((gy) => (
          <Line
            key={gy}
            x1={PAD_X}
            y1={gy}
            x2={WIDTH - PAD_X}
            y2={gy}
            stroke={palette.border}
            strokeWidth={1}
            strokeDasharray="3 4"
          />
        ))}
        <Polyline points={line} fill="none" stroke={stroke} strokeWidth={2.5} />
        {coords.slice(1, -1).map((c, i) => (
          <Circle
            key={i}
            cx={c.px}
            cy={c.py}
            r={3}
            fill={palette.card}
            stroke={stroke}
            strokeWidth={2}
          />
        ))}
        <Circle cx={first.px} cy={first.py} r={4} fill={stroke} />
        <Circle cx={last.px} cy={last.py} r={4} fill={stroke} />
      </Svg>
      <View className="mt-1 flex-row justify-between">
        <Text className="font-sans text-xs text-foreground-muted">
          {minY.toFixed(1)}
        </Text>
        <Text className="font-sans text-xs text-foreground-muted">
          {maxY.toFixed(1)} {yUnit}
        </Text>
      </View>
      {xAxisLabels ? (
        <View className="flex-row justify-between">
          <Text className="font-sans text-xs text-foreground-muted">
            {xAxisLabels.first}
          </Text>
          <Text className="font-sans text-xs text-foreground-muted">
            {xAxisLabels.last}
          </Text>
        </View>
      ) : null}
    </View>
  );
}
