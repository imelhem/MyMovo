import Ionicons from '@expo/vector-icons/Ionicons';
import { Pressable, ScrollView, Text, View } from 'react-native';

import { displayName, type Vehicle } from '@/db/vehicles';
import { useAppTheme } from '@/context/settings';
import { formatKm } from '@/utils/format';

type VehicleSelectorProps = {
  vehicles: Vehicle[];
  selectedId: number | null;
  onSelect: (id: number) => void;
};

export function VehicleSelector({
  vehicles,
  selectedId,
  onSelect,
}: VehicleSelectorProps) {
  const { palette } = useAppTheme();
  if (vehicles.length === 0) {
    return null;
  }

  return (
    <ScrollView
      horizontal
      showsHorizontalScrollIndicator={false}
      className="flex-grow-0"
      contentContainerClassName="gap-2 px-4 pb-3"
    >
      {vehicles.map((vehicle) => {
        const active = vehicle.id === selectedId;
        return (
          <Pressable
            key={vehicle.id}
            accessibilityRole="button"
            accessibilityState={{ selected: active }}
            onPress={() => onSelect(vehicle.id)}
            className={`flex-row items-center gap-1.5 rounded-full border px-3 py-1.5 ${
              active
                ? 'border-brand bg-brand'
                : 'border-border bg-card'
            }`}
          >
            <Ionicons
              name="car-sport"
              size={14}
              color={active ? palette.onBrand : palette.foregroundMuted}
            />
            <Text
              className={`text-sm ${
                active
                  ? 'font-sans-medium text-on-brand'
                  : 'font-sans-medium text-foreground'
              }`}
            >
              {displayName(vehicle)}
            </Text>
            {vehicle.odometer > 0 ? (
              <View className="flex-row items-center gap-0.5">
                <Ionicons
                  name="speedometer"
                  size={12}
                  color={active ? palette.onBrand : palette.foregroundMuted}
                />
                <Text
                  className={`font-mono text-xs ${
                    active ? 'text-on-brand' : 'text-foreground-muted'
                  }`}
                >
                  {formatKm(vehicle.odometer, vehicle.odometerUnit)}
                </Text>
              </View>
            ) : null}
          </Pressable>
        );
      })}
    </ScrollView>
  );
}