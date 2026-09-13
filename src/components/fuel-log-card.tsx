import Ionicons from '@expo/vector-icons/Ionicons';
import { Pressable, Text, View } from 'react-native';

import type { FuelLog } from '@/db/fuelLogs';

type FuelLogCardProps = {
  log: FuelLog;
  onPress: () => void;
};

function fuelTypeIcon(fuelType: string | null): {
  name: keyof typeof Ionicons.glyphMap;
  color: string;
} {
  switch (fuelType) {
    case 'Electric':
      return { name: 'flash', color: '#55D0C2' };
    case 'Diesel':
      return { name: 'water', color: '#8A939C' };
    case 'Hybrid':
      return { name: 'leaf', color: '#55D0C2' };
    case 'LPG':
      return { name: 'flame', color: '#F2A93B' };
    case 'Gasoline':
    default:
      return { name: 'water', color: '#4C9AF2' };
  }
}

export function FuelLogCard({ log, onPress }: FuelLogCardProps) {
  const pricePerLiter =
    log.pricePerLiter != null ? log.pricePerLiter.toFixed(3) : null;
  const icon = fuelTypeIcon(log.fuelType);
  const isCharge = log.fuelType === 'Electric';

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
          {log.station ?? (isCharge ? 'Charging' : 'Fuel stop')}
        </Text>
        <Text className="font-mono text-xs text-foreground-muted">
          {isCharge
            ? 'Electric charge'
            : `${log.fuelType ?? 'Fuel'} · ${log.liters.toFixed(2)} L`}
          {!isCharge && pricePerLiter ? ` · ${pricePerLiter}/L` : ''}
        </Text>
        <Text className="font-mono text-xs text-foreground-muted">
          {log.odometer != null ? `${log.odometer} km · ` : ''}
          {log.date}
          {log.fullTank ? ' · Full tank' : ''}
        </Text>
      </View>
      <Text className="font-mono-semibold text-lg text-foreground">
        {log.cost.toFixed(2)}
      </Text>
    </Pressable>
  );
}