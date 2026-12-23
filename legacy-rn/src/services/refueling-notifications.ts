import * as Notifications from 'expo-notifications';
import type { SQLiteDatabase } from 'expo-sqlite';
import { Platform } from 'react-native';
import { getSettingsSnapshot } from '@/db/settings';
import i18n from '@/i18n';

export const REFUELING_NOTIFICATION_PREFIX = 'refueling-inactivity:';
export const REFUELING_INACTIVITY_DAYS = 7;
const STATE_PREFIX = 'refueling_notification:';

/** Calendar days in local time, including daylight-saving changes. */
export function refuelingReminderDate(
  anchor: string,
  time: string,
  now: Date,
): Date {
  const [year, month, day] = anchor.slice(0, 10).split('-').map(Number);
  const [hour, minute] = /^([01]\d|2[0-3]):[0-5]\d$/.test(time)
    ? time.split(':').map(Number)
    : [9, 0];
  const due = new Date(
    year,
    month - 1,
    day + REFUELING_INACTIVITY_DAYS,
    hour,
    minute,
  );
  if (due <= now) {
    due.setFullYear(now.getFullYear(), now.getMonth(), now.getDate());
    if (due <= now) due.setDate(due.getDate() + 1);
  }
  return due;
}

// Route changes and foreground events can overlap; reconcile one at a time.
let pending: Promise<void> = Promise.resolve();
export function syncRefuelingNotifications(db: SQLiteDatabase): Promise<void> {
  const next = pending.catch(() => {}).then(() => reconcile(db));
  pending = next;
  return next;
}

async function reconcile(db: SQLiteDatabase): Promise<void> {
  if (Platform.OS === 'web') return;
  const settings = getSettingsSnapshot();
  const vehicles = settings.reminderRefueling
    ? await db.getAllAsync<{
        id: number;
        name: string | null;
        make: string;
        model: string;
        anchor: string;
      }>(`SELECT v.id, v.name, v.make, v.model,
       COALESCE((SELECT MAX(f.date) FROM fuel_logs f WHERE f.vehicle_id = v.id
         AND LOWER(COALESCE(f.fuel_type, '')) NOT IN ('electric', 'def')), v.created_at) AS anchor
      FROM vehicles v WHERE v.is_active = 1
        AND LOWER(COALESCE(v.fuel_type, '')) NOT IN ('electric', 'def')`)
    : [];
  const desired = new Set(
    vehicles.map((v) => REFUELING_NOTIFICATION_PREFIX + v.id),
  );
  const scheduled = await Notifications.getAllScheduledNotificationsAsync();
  for (const item of scheduled) {
    if (
      item.identifier.startsWith(REFUELING_NOTIFICATION_PREFIX) &&
      !desired.has(item.identifier)
    ) {
      await Notifications.cancelScheduledNotificationAsync(item.identifier);
    }
  }
  const states = await db.getAllAsync<{ key: string; value: string }>(
    'SELECT key, value FROM app_settings WHERE key LIKE ?',
    STATE_PREFIX + '%',
  );
  for (const state of states) {
    if (
      !desired.has(
        REFUELING_NOTIFICATION_PREFIX + state.key.slice(STATE_PREFIX.length),
      )
    ) {
      await db.runAsync('DELETE FROM app_settings WHERE key = ?', state.key);
    }
  }
  if (!vehicles.length) return;
  const permission = await Notifications.getPermissionsAsync();
  if (
    !permission.granted &&
    permission.ios?.status !== Notifications.IosAuthorizationStatus.PROVISIONAL
  )
    return;
  const now = new Date();
  for (const vehicle of vehicles) {
    const key = STATE_PREFIX + vehicle.id;
    const name =
      vehicle.name?.trim() || `${vehicle.make} ${vehicle.model}`.trim();
    const signature = JSON.stringify([
      vehicle.anchor,
      settings.reminderTime,
      i18n.language,
      name,
    ]);
    // Keep a delivered reminder acknowledged until the anchor changes. Otherwise
    // every screen visit after delivery would schedule the same reminder again.
    if (states.some((s) => s.key === key && s.value === signature)) continue;
    const date = refuelingReminderDate(
      vehicle.anchor,
      settings.reminderTime,
      now,
    );
    if (!Number.isFinite(date.getTime())) continue;
    const identifier = REFUELING_NOTIFICATION_PREFIX + vehicle.id;
    await Notifications.cancelScheduledNotificationAsync(identifier);
    await Notifications.scheduleNotificationAsync({
      identifier,
      content: {
        title: i18n.t('settings:remindersSection.refuelingTitle'),
        body: i18n.t('settings:remindersSection.refuelingBody', {
          vehicle: name,
          days: REFUELING_INACTIVITY_DAYS,
        }),
        sound: 'default',
        data: {
          vehicleId: vehicle.id,
          url: `/fuel-log-form?vehicleId=${vehicle.id}`,
        },
      },
      trigger: {
        type: Notifications.SchedulableTriggerInputTypes.DATE,
        date,
        channelId: 'reminders',
      },
    });
    await db.runAsync(
      'INSERT OR REPLACE INTO app_settings (key, value) VALUES (?, ?)',
      key,
      signature,
    );
  }
}
