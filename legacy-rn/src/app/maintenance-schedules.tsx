import { Redirect, useLocalSearchParams } from 'expo-router';

/** Existing links now open the single Reminders & Services workspace. */
export default function MaintenanceSchedulesScreen() {
  const params = useLocalSearchParams<{ vehicleId?: string }>();
  return (
    <Redirect
      href={{
        pathname: '/maintenance/reminders',
        params: params.vehicleId ? { vehicleId: params.vehicleId } : {},
      }}
    />
  );
}
