import * as Notifications from 'expo-notifications';
import { Platform } from 'react-native';
import type { SQLiteDatabase } from 'expo-sqlite';

import {
  getActiveReminders,
  isReminderDue,
  setReminderNotified,
  type Reminder,
} from '@/db/reminders';
import { getSettingsSnapshot } from '@/db/settings';
import { getVehicles } from '@/db/vehicles';
import { formatKm } from '@/utils/format';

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
 * reminder's own exact time when set, otherwise the configured notification
 * time (default 09:00). Returns the OS notification identifier, or null if
 * none could be scheduled.
 */
export async function scheduleDateReminder(
  reminder: Pick<Reminder, 'dueDate' | 'time' | 'title'>,
): Promise<string | null> {
  if (!reminder.dueDate) {
    return null;
  }
  const ownTime =
    reminder.time != null && /^\d{2}:\d{2}$/.test(reminder.time.trim())
      ? reminder.time.trim()
      : null;
  const time = ownTime ?? getSettingsSnapshot().reminderTime ?? '09:00';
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
    const scheduled = await Notifications.getAllScheduledNotificationsAsync();
    for (const item of scheduled) {
      if (!item.identifier.startsWith('refueling-inactivity:')) {
        await Notifications.cancelScheduledNotificationAsync(item.identifier);
      }
    }
  } catch {
    // ignore
  }
}

function dueBody(
  reminder: Reminder,
  odometerUnit?: 'km' | 'mi' | 'hours',
): string {
  const parts: string[] = [];
  if (reminder.category) {
    parts.push(reminder.category);
  }
  if (reminder.dueDate) {
    parts.push(
      reminder.dueDate + (reminder.time ? ` at ${reminder.time}` : ''),
    );
  }
  if (reminder.dueOdometer != null) {
    parts.push(`odometer ${formatKm(reminder.dueOdometer, odometerUnit)}`);
  }
  if (reminder.description) {
    parts.push(reminder.description);
  }
  return parts.join(' · ') || 'Reminder is due';
}

/**
 * Presents immediate notifications for reminders that just became due and
 * marks them notified so each fires once. Covers odometer-based reminders
 * and anything missed while the app was closed.
 */
export async function notifyNewlyDueReminders(
  db: SQLiteDatabase,
): Promise<void> {
  try {
    const vehicles = await getVehicles(db);
    for (const vehicle of vehicles) {
      const active = await getActiveReminders(db, vehicle.id);
      for (const reminder of active) {
        if (reminder.notified || !isReminderDue(reminder, vehicle.odometer)) {
          continue;
        }
        await presentImmediateNotification(
          reminder.title,
          dueBody(reminder, vehicle.odometerUnit),
        );
        await setReminderNotified(db, reminder.id, true);
      }
    }
  } catch {
    // never break the UI over notifications
  }
}

/**
 * Rebuilds exact-time OS schedules for all future date-based reminders
 * (each at its own time, else the Settings default). Call after any
 * reminder change and on foreground return.
 */
export async function syncReminderNotifications(
  db: SQLiteDatabase,
): Promise<void> {
  try {
    await cancelAllReminderNotifications();
    const vehicles = await getVehicles(db);
    for (const vehicle of vehicles) {
      const active = await getActiveReminders(db, vehicle.id);
      for (const reminder of active) {
        await scheduleDateReminder(reminder);
      }
    }
  } catch {
    // never break the UI over notifications
  }
}
