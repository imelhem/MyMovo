import * as Notifications from 'expo-notifications';
import { Platform } from 'react-native';

import type { Reminder } from '@/db/reminders';
import { getSettingsSnapshot } from '@/db/settings';

const CHANNEL_ID = 'reminders';

Notifications.setNotificationHandler({
  handleNotification: async () => ({
    shouldShowBanner: true,
    shouldShowList: true,
    shouldPlaySound: true,
    shouldSetBadge: false,
  }),
});

export async function configureNotifications(): Promise<boolean> {
  if (Platform.OS === 'android') {
    await Notifications.setNotificationChannelAsync(CHANNEL_ID, {
      name: 'Maintenance reminders',
      importance: Notifications.AndroidImportance.HIGH,
      vibrationPattern: [0, 250, 250, 250],
      lightColor: '#F2A93B',
    });
  }

  const settings = await Notifications.getPermissionsAsync();
  if (
    settings.granted ||
    settings.ios?.status === Notifications.IosAuthorizationStatus.PROVISIONAL
  ) {
    return true;
  }

  const request = await Notifications.requestPermissionsAsync();
  return (
    request.granted ||
    request.ios?.status === Notifications.IosAuthorizationStatus.PROVISIONAL
  );
}

export async function presentImmediateNotification(
  title: string,
  body: string,
): Promise<string | null> {
  try {
    return await Notifications.scheduleNotificationAsync({
      content: { title, body, sound: 'default' },
      trigger: null,
    });
  } catch {
    return null;
  }
}

/**
 * Schedules a local notification to fire on a reminder's due date, at the
 * configured notification time (default 09:00). Returns the OS notification
 * identifier, or null if none could be scheduled.
 */
export async function scheduleDateReminder(
  reminder: Pick<Reminder, 'dueDate' | 'title'>,
): Promise<string | null> {
  if (!reminder.dueDate) {
    return null;
  }
  const time = getSettingsSnapshot().reminderTime || '09:00';
  const date = new Date(`${reminder.dueDate}T${time}:00`);
  if (Number.isNaN(date.getTime()) || date.getTime() <= Date.now()) {
    return null;
  }
  try {
    return await Notifications.scheduleNotificationAsync({
      content: {
        title: 'Maintenance reminder',
        body: reminder.title,
        sound: 'default',
        data: { reminderId: null, url: '/maintenance' },
      },
      trigger: {
        type: Notifications.SchedulableTriggerInputTypes.DATE,
        date,
        channelId: CHANNEL_ID,
      },
    });
  } catch {
    return null;
  }
}

export async function cancelScheduledNotification(
  identifier: string | null,
): Promise<void> {
  if (!identifier) {
    return;
  }
  try {
    await Notifications.cancelScheduledNotificationAsync(identifier);
  } catch {
    // ignore
  }
}

export async function cancelAllReminderNotifications(): Promise<void> {
  try {
    await Notifications.cancelAllScheduledNotificationsAsync();
  } catch {
    // ignore
  }
}
