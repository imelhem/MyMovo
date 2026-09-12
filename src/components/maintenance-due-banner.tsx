import Ionicons from '@expo/vector-icons/Ionicons';
import { Pressable, Text, View } from 'react-native';

import type { Reminder } from '@/db/reminders';

const WARNING_KM = 500;

type MaintenanceDueBannerProps = {
  pending: Reminder[];
  onPress: () => void;
};

export function MaintenanceDueBanner({
  pending,
  onPress,
}: MaintenanceDueBannerProps) {
  if (pending.length === 0) {
    return null;
  }

  const title =
    pending.length === 1
      ? `${pending[0].title} due soon`
      : `${pending.length} maintenance tasks due`;
  const distance = pending
    .filter((r) => r.dueOdometer != null)
    .map((r) => r.dueOdometer as number)
    .sort((a, b) => a - b)[0];

  const sub =
    distance != null
      ? `Within ${WARNING_KM} km — nearest at ${distance} km`
      : `Within ${WARNING_KM} km of the service interval`;

  return (
    <Pressable
      accessibilityRole="button"
      onPress={onPress}
      className="flex-row items-center gap-3 rounded-2xl border border-amber/40 bg-amber/10 p-3 active:opacity-80"
    >
      <View className="h-10 w-10 items-center justify-center rounded-full bg-amber/20">
        <Ionicons name="warning" size={20} color="#F2A93B" />
      </View>
      <View className="flex-1">
        <Text className="font-sans-semibold text-base text-foreground">
          {title}
        </Text>
        <Text className="font-sans text-sm text-foreground-muted">{sub}</Text>
      </View>
      <Ionicons name="chevron-forward" size={20} color="#8A939C" />
    </Pressable>
  );
}