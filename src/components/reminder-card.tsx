import Ionicons from '@expo/vector-icons/Ionicons';
import { Pressable, Text, View } from 'react-native';

import type { Reminder } from '@/db/reminders';
import { getSettingsSnapshot, type OdometerUnit } from '@/db/settings';
import { useAppTheme } from '@/context/settings';
import type { Palette } from '@/lib/theme';
import { formatKm } from '@/utils/format';
import { vehicoStatusColor } from '@/lib/theme';

type Urgency = {
  severity: 'overdue' | 'due' | 'ok';
  color: string;
  label: string;
  badge: string;
};

function labelFor(severity: Urgency['severity']): string {
  switch (severity) {
    case 'overdue':
      return 'Overdue';
    case 'due':
      return 'Due soon';
    case 'ok':
      return 'On track';
  }
}

function urgencyOf(
  reminder: Reminder,
  odometer: number | null,
  palette: Palette,
  unit?: OdometerUnit,
): Urgency {
  const today = new Date().toISOString().slice(0, 10);
  const kmLeft =
    reminder.dueOdometer != null && odometer != null
      ? reminder.dueOdometer - odometer
      : null;
  const daysLeft =
    reminder.dueDate != null
      ? Math.round(
          (new Date(reminder.dueDate).getTime() - new Date(today).getTime()) /
            (24 * 60 * 60 * 1000),
        )
      : null;

  const isOverdue =
    reminder.status === 'overdue' ||
    (kmLeft != null && kmLeft <= 0) ||
    (daysLeft != null && daysLeft < 0);
  const within =
    (kmLeft != null && kmLeft <= getSettingsSnapshot().reminderAdvanceKm) ||
    (daysLeft != null && daysLeft <= 7);

  const severity: Urgency['severity'] = isOverdue
    ? 'overdue'
    : within
      ? 'due'
      : 'ok';
  const color =
    severity === 'overdue'
      ? vehicoStatusColor('error')
      : severity === 'due'
        ? vehicoStatusColor('warning')
        : vehicoStatusColor('online');

  const badge =
    kmLeft != null
      ? isOverdue
        ? 'Overdue'
        : `${formatKm(kmLeft, unit)} left`
      : daysLeft != null
        ? isOverdue
          ? 'Overdue'
          : `${daysLeft} days left`
        : 'Next';

  return { severity, color, label: labelFor(severity), badge };
}

type ReminderCardProps = {
  reminder: Reminder;
  odometer: number | null;
  unit?: OdometerUnit;
  onPress: () => void;
  onMarkDone: () => void;
};

export function ReminderCard({
  reminder,
  odometer,
  unit,
  onPress,
  onMarkDone,
}: ReminderCardProps) {
  const { palette } = useAppTheme();
  const urgency = urgencyOf(reminder, odometer, palette, unit);

  return (
    <View
      className="flex-row overflow-hidden rounded-2xl border border-border bg-card"
    >
      <View style={{ width: 4, backgroundColor: urgency.color }} />
      <View className="flex-1 p-4">
        <Pressable accessibilityRole="button" onPress={onPress}>
          <View className="flex-row items-center justify-between gap-2">
            <Text className="flex-1 font-sans-semibold text-base text-foreground">
              {reminder.title}
            </Text>
            <View
              className="rounded-full px-2 py-0.5"
              style={{ backgroundColor: `${urgency.color}1F` }}
            >
              <Text className="font-mono-semibold text-[11px]" style={{ color: urgency.color }}>
                {urgency.badge}
              </Text>
            </View>
          </View>
          {reminder.description ? (
            <Text className="mt-1 font-sans text-sm text-foreground-muted">
              {reminder.description}
            </Text>
          ) : null}
          <View className="mt-2 flex-row flex-wrap gap-x-4 gap-y-1">
            {reminder.dueDate ? (
              <View className="flex-row items-center gap-1">
                <Ionicons name="calendar" size={14} color={palette.foregroundMuted} />
                <Text className="font-mono text-sm text-foreground-muted">
                  {reminder.dueDate}
                  {reminder.time ? ` · ${reminder.time}` : ''}
                </Text>
              </View>
            ) : null}
            {reminder.dueOdometer != null ? (
              <View className="flex-row items-center gap-1">
                <Ionicons name="speedometer" size={14} color={palette.foregroundMuted} />
                <Text className="font-mono text-sm text-foreground-muted">
                  {formatKm(reminder.dueOdometer, unit)}
                </Text>
              </View>
            ) : null}
            {reminder.frequencyType && reminder.frequencyValue ? (
              <Text className="font-sans text-sm text-foreground-muted">
                every{' '}
                {reminder.frequencyType === 'km'
                  ? `every ${formatKm(reminder.frequencyValue, unit)}`
                  : `every ${reminder.frequencyValue} days`}
              </Text>
            ) : null}
          </View>
        </Pressable>
        <Pressable
          accessibilityRole="button"
          onPress={onMarkDone}
          className="mt-3 items-center rounded-xl border border-teal/40 bg-teal/10 py-2.5 active:opacity-80"
        >
          <Text className="font-sans-semibold text-sm text-teal">
            Mark as done
          </Text>
        </Pressable>
      </View>
    </View>
  );
}