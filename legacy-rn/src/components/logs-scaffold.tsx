import type { ReactNode } from 'react';
import { View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';

import { Fab } from '@/components/fab';
import {
  SegmentControl,
  type SegmentValue,
} from '@/components/segment-control';
import { VehicleSelector } from '@/components/vehicle-selector';
import type { Vehicle } from '@/db/vehicles';

type LogsScaffoldProps = {
  segment: SegmentValue;
  onSegmentChange: (value: SegmentValue) => void;
  onAdd: () => void;
  vehicles: Vehicle[];
  selectedVehicleId: number | null;
  onVehicleSelect: (id: number) => void;
  children: ReactNode;
};

export function LogsScaffold({
  segment,
  onSegmentChange,
  onAdd,
  vehicles,
  selectedVehicleId,
  onVehicleSelect,
  children,
}: LogsScaffoldProps) {
  return (
    <SafeAreaView edges={['top', 'bottom']} className="flex-1 bg-background">
      <View className="px-4 pb-2 pt-4">
        <SegmentControl value={segment} onChange={onSegmentChange} />
      </View>
      <VehicleSelector
        vehicles={vehicles}
        selectedId={selectedVehicleId}
        onSelect={onVehicleSelect}
      />
      {children}
      <Fab onPress={onAdd} />
    </SafeAreaView>
  );
}
