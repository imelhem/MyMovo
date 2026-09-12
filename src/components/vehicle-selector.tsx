import Ionicons from '@expo/vector-icons/Ionicons';
import { Pressable, ScrollView, Text, View } from 'react-native';

import { displayName, type Vehicle } from '@/db/vehicles';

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
              color={active ? '#12161A' : '#8A939C'}
            />
            <Text
              className={`text-sm ${
                active
                  ? 'font-sans-medium text-background'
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
                  color={active ? '#12161A' : '#8A939C'}
                />
                <Text
                  className={`font-mono text-xs ${
                    active ? 'text-background' : 'text-foreground-muted'
                  }`}
                >
                  {vehicle.odometer} km
                </Text>
              </View>
            ) : null}
          </Pressable>
        );
      })}
    </ScrollView>
  );
}