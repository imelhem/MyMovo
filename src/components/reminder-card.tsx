import Ionicons from '@expo/vector-icons/Ionicons';
import { Pressable, Text, View } from 'react-native';

import type { Reminder } from '@/db/reminders';
import { formatKm } from '@/utils/format';

type Urgency =
  | { severity: 'overdue'; color: string; badge: string }
  | { severity: 'due'; color: string; badge: string }
  | { severity: 'ok'; color: string; badge: string };

const URGENCY: Record<Urgency['severity'], { color: string; label: string }> = {
  overdue: { color: '#E2574C', label: 'Overdue' },
  due: { color: '#F2A93B', label: 'Due soon' },
  ok: { color: '#55D0C2', label: 'On track' },
};

function urgencyOf(
  reminder: Reminder,
  odometer: number | null,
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
    (kmLeft != null && kmLeft <= 500) || (daysLeft != null && daysLeft <= 7);

  const color = isOverdue
    ? URGENCY.overdue.color
    : within
      ? URGENCY.due.color
      : URGENCY.ok.color;

  const badge = kmLeft != null
    ? isOverdue
      ? 'Overdue'
      : `${formatKm(kmLeft)} left`
    : daysLeft != null
      ? isOverdue
        ? 'Overdue'
        : `${daysLeft} days left`
      : 'Next';

  return { severity: isOverdue ? 'overdue' : within ? 'due' : 'ok', color, badge };
}

type ReminderCardProps = {
  reminder: Reminder;
  odometer: number | null;
  onPress: () => void;
  onMarkDone: () => void;
};

export function ReminderCard({
  reminder,
  odometer,
  onPress,
  onMarkDone,
}: ReminderCardProps) {
  const urgency = urgencyOf(reminder, odometer);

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
                <Ionicons name="calendar" size={14} color="#8A939C" />
                <Text className="font-mono text-sm text-foreground-muted">
                  {reminder.dueDate}
                </Text>
              </View>
            ) : null}
            {reminder.dueOdometer != null ? (
              <View className="flex-row items-center gap-1">
                <Ionicons name="speedometer" size={14} color="#8A939C" />
                <Text className="font-mono text-sm text-foreground-muted">
                  {formatKm(reminder.dueOdometer)}
                </Text>
              </View>
            ) : null}
            {reminder.frequencyType && reminder.frequencyValue ? (
              <Text className="font-sans text-sm text-foreground-muted">
                every{' '}
                {reminder.frequencyType === 'km'
                  ? `${reminder.frequencyValue} km`
                  : `${reminder.frequencyValue} days`}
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