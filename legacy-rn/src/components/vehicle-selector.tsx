import { View } from 'react-native';
import { VehicleDropdown } from '@/components/vehicle-dropdown';
import type { Vehicle } from '@/db/vehicles';

type VehicleSelectorProps = {
  vehicles: Vehicle[];
  selectedId: number | null;
  onSelect: (id: number) => void;
};

export function VehicleSelector(props: VehicleSelectorProps) {
  if (props.vehicles.length === 0) return null;
  return (
    <View className="px-4 pb-3">
      <VehicleDropdown {...props} />
    </View>
  );
}
