import type { ReactNode } from 'react';
import { Text, View } from 'react-native';

import { VehicleDropdown } from '@/components/vehicle-dropdown';
import type { Vehicle } from '@/db/vehicles';

type ScreenHeaderProps = {
  title: string;
  vehicles: Vehicle[];
  selectedId: number | null;
  onSelectVehicle: (id: number) => void;
  /** Optional node before the title (e.g. a back button on pushed screens). */
  leading?: ReactNode;
  /** Optional trailing icon buttons, rendered after the vehicle pill. */
  actions?: ReactNode;
};

/**
 * Dashboard header shared by the garage, reports, reminders and income
 * screens: leading slot, title, vehicle pill, then trailing icon buttons.
 * Callers own the horizontal padding so it can sit inside a padded
 * scroll container or on its own above a list.
 */
export function ScreenHeader({
  title,
  vehicles,
  selectedId,
  onSelectVehicle,
  leading,
  actions,
}: ScreenHeaderProps) {
  return (
    <View className="flex-row items-center gap-2 pb-2 pt-4">
      {leading}
      <Text
        className="flex-1 font-sans-bold text-2xl text-foreground"
        numberOfLines={1}
      >
        {title}
      </Text>
      <VehicleDropdown
        vehicles={vehicles}
        selectedId={selectedId}
        onSelect={onSelectVehicle}
        compact
      />
      {actions}
    </View>
  );
}
