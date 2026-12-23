import { reminderAttentionStatus } from '@/db/attention';
import Ionicons from '@expo/vector-icons/Ionicons';
import { Platform, Pressable, Text, View, type TextStyle } from 'react-native';

import type { Reminder } from '@/db/reminders';
import { type OdometerUnit } from '@/db/settings';
import { useAppTheme } from '@/context/settings';
import type { Palette } from '@/lib/theme';
import { formatKm } from '@/utils/format';
import { mymovoStatusColor } from '@/lib/theme';
import {
  useAppTranslation,
  type AppTranslation,
} from '@/i18n/useAppTranslation';

type Urgency = {
  severity: 'overdue' | 'due' | 'ok';
  color: string;
  label: string;
  badge: string;
};

function labelFor(
  severity: Urgency['severity'],
  t: AppTranslation['t'],
): string {
  switch (severity) {
    case 'overdue':
      return t('maintenance.status.overdue');
    case 'due':
      return t('maintenance.status.dueSoon');
    case 'ok':
      return t('maintenance.status.onTrack');
  }
}

function urgencyOf(
  reminder: Reminder,
  odometer: number | null,
  palette: Palette,
  t: AppTranslation['t'],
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
  const sharedStatus = reminderAttentionStatus(reminder, odometer, unit);
  const severity: Urgency['severity'] =
    sharedStatus === 'overdue'
      ? 'overdue'
      : sharedStatus === 'soon'
        ? 'due'
        : 'ok';
  const color =
    severity === 'overdue'
      ? mymovoStatusColor('error', palette)
      : severity === 'due'
        ? mymovoStatusColor('warning', palette)
        : mymovoStatusColor('online', palette);

  const overdueLabel = t('maintenance.status.overdue');
  const badge =
    kmLeft != null
      ? isOverdue
        ? overdueLabel
        : t('maintenance.card.kmLeft', { distance: formatKm(kmLeft, unit) })
      : daysLeft != null
        ? isOverdue
          ? overdueLabel
          : t('maintenance.card.daysLeft', { count: daysLeft })
        : t('maintenance.card.next');

  return { severity, color, label: labelFor(severity, t), badge };
}

type ReminderCardProps = {
  reminder: Reminder;
  odometer: number | null;
  unit?: OdometerUnit;
  onPress: () => void;
  onLog?: () => void;
  /** Optional explicit delete action; when omitted no delete button renders. */
  onDelete?: () => void;
  deleteLabel?: string;
};

export function ReminderCard({
  reminder,
  odometer,
  unit,
  onPress,
  onLog,
  onDelete,
  deleteLabel,
}: ReminderCardProps) {
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const urgency = urgencyOf(reminder, odometer, palette, t, unit);

  return (
    <View className="flex-row overflow-hidden rounded-2xl border border-border bg-card">
      <View style={{ width: 4, backgroundColor: urgency.color }} />
      <View className="flex-1 p-4">
        <Pressable accessibilityRole="button" onPress={onPress}>
          <View className="flex-row items-center justify-between gap-2">
            <Text
              style={
                Platform.OS === 'web'
                  ? ({ overflowWrap: 'anywhere' } as TextStyle)
                  : undefined
              }
              className="flex-1 font-sans-semibold text-base text-foreground"
            >
              {reminder.title}
            </Text>
            <View
              className="rounded-full px-2 py-0.5"
              style={{ backgroundColor: `${urgency.color}1F` }}
            >
              <Text
                className="font-mono-semibold text-[11px]"
                style={{ color: palette.foreground }}
              >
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
                <Ionicons
                  name="calendar"
                  size={14}
                  color={palette.foregroundMuted}
                />
                <Text className="font-mono text-sm text-foreground-muted">
                  {reminder.dueDate}
                  {reminder.time ? ` · ${reminder.time}` : ''}
                </Text>
              </View>
            ) : null}
            {reminder.dueOdometer != null ? (
              <View className="flex-row items-center gap-1">
                <Ionicons
                  name="speedometer"
                  size={14}
                  color={palette.foregroundMuted}
                />
                <Text className="font-mono text-sm text-foreground-muted">
                  {formatKm(reminder.dueOdometer, unit)}
                </Text>
              </View>
            ) : null}
            {reminder.frequencyType && reminder.frequencyValue ? (
              <Text className="font-sans text-sm text-foreground-muted">
                {reminder.frequencyType === 'km'
                  ? t('maintenance.card.everyKm', {
                      distance: formatKm(reminder.frequencyValue, unit),
                    })
                  : t('maintenance.card.everyDays', {
                      count: reminder.frequencyValue,
                    })}
              </Text>
            ) : null}
          </View>
        </Pressable>
        {onLog ? (
          <Pressable
            accessibilityRole="button"
            accessibilityLabel={t('maintenance.card.logReminder', {
              title: reminder.title,
            })}
            onPress={onLog}
            className="mt-3 items-center rounded-xl border border-teal/40 bg-teal/10 py-2.5 active:opacity-80"
          >
            <Text
              style={{ color: palette.brand }}
              className="font-sans-semibold text-sm"
            >
              {t('maintenance.card.openForm')}
            </Text>
          </Pressable>
        ) : null}
      </View>
    </View>
  );
}
