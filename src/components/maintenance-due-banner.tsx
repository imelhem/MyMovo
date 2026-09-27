import Ionicons from '@expo/vector-icons/Ionicons';
import { Pressable, Text, View } from 'react-native';

import type { Reminder } from '@/db/reminders';
import type { OdometerUnit } from '@/db/settings';
import { getSettingsSnapshot } from '@/db/settings';
import { useAppTheme } from '@/context/settings';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import { formatKm, odometerUnitSuffix } from '@/utils/format';
import { mymovoStatusColor } from '@/lib/theme';

type MaintenanceDueBannerProps = {
  pending: Reminder[];
  unit?: OdometerUnit;
  onPress: () => void;
};

export function MaintenanceDueBanner({
  pending,
  unit,
  onPress,
}: MaintenanceDueBannerProps) {
  const { palette } = useAppTheme();
  const { t, isRTL } = useAppTranslation();
  const warningKm = getSettingsSnapshot().reminderAdvanceKm;
  if (pending.length === 0) {
    return null;
  }

  const title =
    pending.length === 1
      ? t('maintenance.banner.dueSoon', { title: pending[0].title })
      : t('maintenance.banner.tasksDue', { count: pending.length });
  const distance = pending
    .filter((r) => r.dueOdometer != null)
    .map((r) => r.dueOdometer as number)
    .sort((a, b) => a - b)[0];

  const sub =
    distance != null
      ? t('maintenance.banner.nearestAt', {
          distance: `${warningKm} ${odometerUnitSuffix(unit)}`,
          value: formatKm(distance, unit),
        })
      : t('maintenance.banner.withinInterval', {
          distance: `${warningKm} ${odometerUnitSuffix(unit)}`,
        });

  return (
    <Pressable
      accessibilityRole="button"
      onPress={onPress}
      className="flex-row items-center gap-3 rounded-2xl border p-3 active:opacity-80"
      style={{
        backgroundColor: `${palette.amber}1F`,
        borderColor: `${palette.amber}66`,
      }}
    >
      <View
        className="h-10 w-10 items-center justify-center rounded-full"
        style={{ backgroundColor: `${palette.amber}33` }}
      >
        <Ionicons
          name="warning"
          size={20}
          color={mymovoStatusColor('warning', palette)}
        />
      </View>
      <View className="flex-1">
        <Text className="font-sans-semibold text-base text-foreground">
          {title}
        </Text>
        <Text className="font-sans text-sm text-foreground-muted">{sub}</Text>
      </View>
      <Ionicons
        name={isRTL ? 'chevron-back' : 'chevron-forward'}
        size={20}
        color={palette.foregroundMuted}
      />
    </Pressable>
  );
}
