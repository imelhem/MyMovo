import { withLogTransaction } from '@/db/logTransaction';
import { completeSafetyCheck } from '@/db/safetyChecks';
import { reminderScheduleId } from '@/db/maintenanceScheduleNotifications';
import { completeMaintenanceSchedule } from '@/db/maintenanceSchedules';
import type { SQLiteDatabase } from 'expo-sqlite';
import {
  completeReminder,
  getReminderById,
  updateReminder,
  type Reminder,
} from '@/db/reminders';

export function reminderLogRoute(
  reminder: Pick<Reminder, 'id' | 'vehicleId' | 'kind'>,
) {
  return {
    pathname:
      reminder.kind === 'expense'
        ? ('/expense-form' as const)
        : ('/maintenance-form' as const),
    params: {
      reminderId: String(reminder.id),
      vehicleId: String(reminder.vehicleId),
    },
  };
}

/** A failed record write or completion rolls back both changes. */
export async function createLogAndCompleteReminder<
  T extends { id: number; vehicleId: number },
>(
  db: SQLiteDatabase,
  link: {
    reminderId: number | null;
    vehicleId: number;
    odometer: number | null;
    date?: string;
    /** The user explicitly chose to add a log to a completed reminder. */
    allowCompleted?: boolean;
    /** Completion being logged, captured when the form opened. */
    completionCount?: number | null;
  },
  createLog: (tx: SQLiteDatabase) => Promise<T | null>,
): Promise<void> {
  async function save(db: SQLiteDatabase) {
    let linkedReminder: Reminder | null = null;
    let completionCount = 0;
    if (link.reminderId != null) {
      const reminder = await getReminderById(db, link.reminderId);
      linkedReminder = reminder;
      if (
        !reminder ||
        (reminder.status === 'done' && !link.allowCompleted) ||
        reminder.vehicleId !== link.vehicleId
      ) {
        throw new Error(
          !reminder
            ? 'Reminder no longer exists'
            : reminder.status === 'done'
              ? 'Reminder is already completed'
              : `Reminder vehicle mismatch (${reminder.vehicleId} vs ${link.vehicleId})`,
        );
      }
      completionCount =
        link.completionCount ??
        reminder.completedCount + (reminder.status === 'done' ? 0 : 1);
      // Lazy, additive schema upgrade also supports an already-open logging
      // form after an app update. One record may be attached per completion.
      await db.execAsync(`CREATE TABLE IF NOT EXISTS reminder_log_links (
        reminder_id INTEGER NOT NULL REFERENCES reminders(id) ON DELETE CASCADE,
        completed_count INTEGER NOT NULL,
        expense_id INTEGER REFERENCES expenses(id) ON DELETE CASCADE,
        maintenance_id INTEGER REFERENCES maintenance_records(id) ON DELETE CASCADE,
        CHECK ((expense_id IS NULL) != (maintenance_id IS NULL)),
        PRIMARY KEY (reminder_id, completed_count)
      )`);
      const attached = await db.getFirstAsync<{ reminder_id: number }>(
        'SELECT reminder_id FROM reminder_log_links WHERE reminder_id = ? AND completed_count = ?',
        reminder.id,
        completionCount,
      );
      if (attached) return;
      if (
        completionCount !==
        reminder.completedCount + (reminder.status === 'done' ? 0 : 1)
      ) {
        throw new Error('Reminder changed while this log was open');
      }
    }
    const record = await createLog(db);
    if (!record || record.vehicleId !== link.vehicleId)
      throw new Error('Log could not be saved');
    if (link.reminderId != null && linkedReminder?.status !== 'done') {
      const completed = await completeReminder(db, link.reminderId, {
        odometer: link.odometer,
      });
      if (!completed) throw new Error('Reminder could not be completed');
      await completeSafetyCheck(db, link.reminderId, link.date);
      const scheduleId = linkedReminder
        ? reminderScheduleId(linkedReminder)
        : null;
      if (scheduleId != null) {
        const schedule = await completeMaintenanceSchedule(
          db,
          scheduleId,
          link.odometer,
          link.date,
        );
        if (!schedule || schedule.vehicleId !== link.vehicleId)
          throw new Error('Schedule could not be completed');
        await updateReminder(db, link.reminderId, { status: 'done' });
      }
    }
    if (link.reminderId != null) {
      await db.runAsync(
        'INSERT INTO reminder_log_links (reminder_id, completed_count, expense_id, maintenance_id) VALUES (?, ?, ?, ?)',
        link.reminderId,
        completionCount,
        'category' in record ? record.id : null,
        'category' in record ? null : record.id,
      );
    }
  }
  await withLogTransaction(db, save);
}
