import type { SQLiteDatabase } from 'expo-sqlite';
import { getReminders } from './reminders';
import { getMaintenanceSchedules } from './maintenanceSchedules';
import { reminderScheduleId } from './maintenanceScheduleNotifications';
const key = (title: string) =>
  title
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .toLowerCase()
    .replace(/[^\p{L}\p{N}]/gu, '');
export async function findTaskDuplicate(
  db: SQLiteDatabase,
  vehicleId: number,
  title: string,
) {
  const wanted = key(title);
  if (!wanted) return null;
  const [reminders, schedules] = await Promise.all([
    getReminders(db, vehicleId),
    getMaintenanceSchedules(db, vehicleId),
  ]);
  const schedule = schedules.find((row) => key(row.name) === wanted);
  if (schedule)
    return {
      pathname: '/maintenance-schedule-form' as const,
      params: { id: String(schedule.id) },
    };
  const reminder = reminders.find(
    (row) =>
      row.status !== 'done' &&
      reminderScheduleId(row) == null &&
      key(row.title) === wanted,
  );
  return reminder
    ? {
        pathname: '/reminder-form' as const,
        params: { id: String(reminder.id) },
      }
    : null;
}
