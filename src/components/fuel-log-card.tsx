import Ionicons from '@expo/vector-icons/Ionicons';
import { Pressable, Text, View } from 'react-native';

import type { FuelLog } from '@/db/fuelLogs';
import { useAppTheme, useSettingsSnapshot } from '@/context/settings';
import type { OdometerUnit } from '@/db/settings';
import type { Palette } from '@/lib/theme';
import {
  convertLiters,
  fillUnitSuffix,
  formatKm,
  formatMoney,
} from '@/utils/format';

function fuelTypeIcon(
  fuelType: string | null,
  palette: Palette,
): {
  name: keyof typeof Ionicons.glyphMap;
  color: string;
} {
  switch (fuelType) {
    case 'Electric':
      return { name: 'flash', color: palette.teal };
    case 'Diesel':
      return { name: 'water', color: palette.foregroundMuted };
    case 'Hybrid':
      return { name: 'leaf', color: palette.teal };
    case 'LPG':
      return { name: 'flame', color: palette.brand };
    case 'Gasoline':
    default:
      return { name: 'water', color: '#4C9AF2' };
  }
}

type FuelLogCardProps = {
  log: FuelLog;
  unit?: OdometerUnit;
  onPress: () => void;
};

export function FuelLogCard({ log, unit, onPress }: FuelLogCardProps) {
  useSettingsSnapshot();
  const { palette } = useAppTheme();
  const icon = fuelTypeIcon(log.fuelType, palette);
  const pricePerLiter =
    log.pricePerLiter != null ? log.pricePerLiter.toFixed(3) : null;
  const isCharge = log.fuelType === 'Electric';
  const headline = log.fuelType ?? log.station ?? (isCharge ? 'Charging' : 'Fuel stop');
  const showStation =
    log.station != null && log.fuelType != null && log.station !== log.fuelType
      ? ` · ${log.station}`
      : '';

  return (
    <Pressable
      accessibilityRole="button"
      onPress={onPress}
      className="flex-row items-center gap-3 rounded-2xl border border-border bg-card p-4 active:opacity-80"
    >
      <View
        className="h-11 w-11 items-center justify-center rounded-full"
        style={{ backgroundColor: `${icon.color}1F` }}
      >
        <Ionicons name={icon.name} size={20} color={icon.color} />
      </View>
      <View className="flex-1 gap-0.5">
        <Text className="font-sans-semibold text-base text-foreground">
          {headline}
        </Text>
        <Text className="font-mono text-xs text-foreground-muted">
          {isCharge
            ? `Electric charge${showStation}`
            : `${convertLiters(log.liters).toFixed(2)} ${fillUnitSuffix()}${showStation}`}
          {!isCharge && pricePerLiter ? ` · ${pricePerLiter}/L` : ''}
        </Text>
        <Text className="font-mono text-xs text-foreground-muted">
          {log.odometer != null ? `${formatKm(log.odometer, unit)} · ` : ''}
          {log.date}
          {log.time ? ` · ${log.time}` : ''}
          {log.fullTank ? ' · Full tank' : ''}
        </Text>
      </View>
      <Text className="font-mono-semibold text-lg text-foreground">
        {formatMoney(log.cost)}
      </Text>
    </Pressable>
  );
}