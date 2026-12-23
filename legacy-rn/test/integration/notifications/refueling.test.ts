import { beforeEach, afterEach, expect, it, jest } from '@jest/globals';
import * as Notifications from 'expo-notifications';
import { migratedDatabase } from '../../support/factory';
import {
  closeTestDatabase,
  type TestDatabase,
} from '../../support/sqlite-adapter';
import { saveSettings } from '@/db/settings';
import {
  refuelingReminderDate,
  syncRefuelingNotifications,
} from '@/services/refueling-notifications';
import { cancelAllReminderNotifications } from '@/services/notifications';

jest.mock('react-native/Libraries/Utilities/Platform', () => ({
  __esModule: true,
  default: {
    OS: 'android',
    select: (s: Record<string, unknown>) => s.android ?? s.default,
  },
}));
jest.mock('@/i18n', () => ({
  __esModule: true,
  default: { language: 'en', t: (s: string) => s },
}));
jest.mock('expo-notifications', () => ({
  getAllScheduledNotificationsAsync: jest.fn(async () => []),
  getPermissionsAsync: jest.fn(async () => ({ granted: true })),
  scheduleNotificationAsync: jest.fn(async () => 'notification-id'),
  cancelScheduledNotificationAsync: jest.fn(async () => {}),
  setNotificationHandler: jest.fn(),
  SchedulableTriggerInputTypes: { DATE: 'date' },
  IosAuthorizationStatus: { PROVISIONAL: 3 },
}));
let db: TestDatabase;
beforeEach(async () => {
  jest.useFakeTimers();
  jest.setSystemTime(new Date('2026-10-29T08:00:00'));
  jest.clearAllMocks();
  db = await migratedDatabase();
  await db.runAsync(
    "INSERT INTO vehicles (make, model, fuel_type, created_at) VALUES ('Toyota', 'Corolla', 'Gasoline', '2026-10-28 12:00:00')",
  );
});
afterEach(() => {
  closeTestDatabase(db);
  jest.useRealTimers();
});

it('schedules seven local calendar days later at the preferred time, including vehicles with no logs', async () => {
  await saveSettings(db, { reminderTime: '10:30' });
  await syncRefuelingNotifications(db);
  expect(Notifications.scheduleNotificationAsync).toHaveBeenCalledWith(
    expect.objectContaining({
      identifier: 'refueling-inactivity:1',
      trigger: expect.objectContaining({
        date: new Date('2026-11-04T10:30:00'),
      }),
    }),
  );
});
it('uses the latest refueling, not a later DEF or charging entry', async () => {
  await db.runAsync(
    "INSERT INTO fuel_logs (vehicle_id, date, fuel_type, liters, cost) VALUES (1, '2026-10-27', 'Gasoline', 20, 30), (1, '2026-10-28', 'DEF', 2, 5), (1, '2026-10-29', 'Electric', 10, 5)",
  );
  await syncRefuelingNotifications(db);
  expect(Notifications.scheduleNotificationAsync).toHaveBeenCalledWith(
    expect.objectContaining({
      trigger: expect.objectContaining({
        date: new Date('2026-11-03T09:00:00'),
      }),
    }),
  );
});
it('does not duplicate a scheduled or delivered reminder and resets after a new log', async () => {
  await syncRefuelingNotifications(db);
  await syncRefuelingNotifications(db);
  expect(Notifications.scheduleNotificationAsync).toHaveBeenCalledTimes(1);
  await db.runAsync(
    "INSERT INTO fuel_logs (vehicle_id, date, liters, cost) VALUES (1, '2026-10-29', 20, 30)",
  );
  await syncRefuelingNotifications(db);
  expect(Notifications.scheduleNotificationAsync).toHaveBeenCalledTimes(2);
  expect(Notifications.scheduleNotificationAsync).toHaveBeenLastCalledWith(
    expect.objectContaining({
      trigger: expect.objectContaining({
        date: new Date('2026-11-05T09:00:00'),
      }),
    }),
  );
});
it('cancels pending alerts when switched off and schedules again when enabled', async () => {
  await syncRefuelingNotifications(db);
  jest
    .mocked(Notifications.getAllScheduledNotificationsAsync)
    .mockResolvedValueOnce([
      { identifier: 'refueling-inactivity:1' },
    ] as Notifications.NotificationRequest[]);
  await saveSettings(db, { reminderRefueling: false });
  await syncRefuelingNotifications(db);
  expect(Notifications.cancelScheduledNotificationAsync).toHaveBeenCalledWith(
    'refueling-inactivity:1',
  );
  await saveSettings(db, { reminderRefueling: true });
  await syncRefuelingNotifications(db);
  expect(Notifications.scheduleNotificationAsync).toHaveBeenCalledTimes(2);
});
it('does not schedule for inactive or electric vehicles', async () => {
  await db.runAsync('UPDATE vehicles SET is_active = 0 WHERE id = 1');
  await db.runAsync(
    "INSERT INTO vehicles (make, model, fuel_type) VALUES ('Tesla', '3', 'Electric')",
  );
  await syncRefuelingNotifications(db);
  expect(Notifications.scheduleNotificationAsync).not.toHaveBeenCalled();
});
it('does not mark an alert scheduled when permission is denied or scheduling fails', async () => {
  jest
    .mocked(Notifications.getPermissionsAsync)
    .mockResolvedValueOnce({
      granted: false,
    } as Notifications.NotificationPermissionsStatus);
  await syncRefuelingNotifications(db);
  expect(Notifications.scheduleNotificationAsync).not.toHaveBeenCalled();
  jest
    .mocked(Notifications.scheduleNotificationAsync)
    .mockRejectedValueOnce(new Error('OS scheduling failed'));
  await expect(syncRefuelingNotifications(db)).rejects.toThrow(
    'OS scheduling failed',
  );
  await syncRefuelingNotifications(db);
  expect(Notifications.scheduleNotificationAsync).toHaveBeenCalledTimes(2);
});
it('reconciles overlapping calls without creating duplicates', async () => {
  await Promise.all([
    syncRefuelingNotifications(db),
    syncRefuelingNotifications(db),
  ]);
  expect(Notifications.scheduleNotificationAsync).toHaveBeenCalledTimes(1);
});
it('moves overdue alerts to the next preferred time instead of scheduling in the past', () => {
  expect(
    refuelingReminderDate(
      '2026-09-01',
      '09:00',
      new Date('2026-10-29T08:00:00'),
    ),
  ).toEqual(new Date('2026-10-29T09:00:00'));
  expect(
    refuelingReminderDate(
      '2026-09-01',
      '09:00',
      new Date('2026-10-29T10:00:00'),
    ),
  ).toEqual(new Date('2026-10-30T09:00:00'));
});
it('maintenance reconciliation preserves refueling schedules', async () => {
  jest
    .mocked(Notifications.getAllScheduledNotificationsAsync)
    .mockResolvedValueOnce([
      { identifier: 'refueling-inactivity:1' },
      { identifier: 'maintenance-id' },
    ] as Notifications.NotificationRequest[]);
  await cancelAllReminderNotifications();
  expect(Notifications.cancelScheduledNotificationAsync).toHaveBeenCalledTimes(
    1,
  );
  expect(Notifications.cancelScheduledNotificationAsync).toHaveBeenCalledWith(
    'maintenance-id',
  );
});
