import { reminderScheduleId } from '@/db/maintenanceScheduleNotifications';
import type { SQLiteDatabase } from 'expo-sqlite';
import { getDrivers } from '@/db/drivers';
import { getVehicleById } from '@/db/vehicles';
import { getFuelLogs, deleteFuelLog, type FuelLog } from '@/db/fuelLogs';
import { getExpenses, deleteExpense, type Expense } from '@/db/expenses';
import {
  getMaintenanceRecords,
  deleteMaintenance,
  type MaintenanceRecord,
} from '@/db/maintenance';
import { getReminders, deleteReminder, type Reminder } from '@/db/reminders';
import { getReadings, deleteReading, type Reading } from '@/db/readings';
import { getRoutes, deleteRoute, type Route } from '@/db/routes';
import {
  getChecklistRuns,
  deleteChecklistRun,
  type ChecklistRun,
} from '@/db/checklists';
import { getIncomes, deleteIncome, type Income } from '@/db/incomes';

export type TimelineItem = (
  | { kind: 'fuel'; log: FuelLog }
  | { kind: 'expense'; expense: Expense }
  | { kind: 'service'; record: MaintenanceRecord }
  | { kind: 'reminder'; reminder: Reminder }
  | { kind: 'reading'; reading: Reading }
  | { kind: 'route'; route: Route }
  | { kind: 'checklist'; run: ChecklistRun }
  | { kind: 'income'; income: Income }
) & { searchText?: string };
export const ACTIVITY_KINDS = [
  'fuel',
  'expense',
  'service',
  'reminder',
  'reading',
  'route',
  'checklist',
  'income',
] as const;
export function activityRecord(item: TimelineItem) {
  switch (item.kind) {
    case 'fuel':
      return item.log;
    case 'expense':
      return item.expense;
    case 'service':
      return item.record;
    case 'reminder':
      return item.reminder;
    case 'reading':
      return item.reading;
    case 'route':
      return item.route;
    case 'checklist':
      return item.run;
    case 'income':
      return item.income;
  }
}
export const activityId = (item: TimelineItem) => activityRecord(item).id;
function localCreationTime(raw: string): string {
  const iso = raw.replace(' ', 'T');
  const date = new Date(/(?:Z|[+-]\d{2}:?\d{2})$/i.test(iso) ? iso : `${iso}Z`);
  if (Number.isNaN(date.getTime())) return raw.replace('T', ' ').slice(0, 19);
  const pad = (value: number) => String(value).padStart(2, '0');
  return `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())} ${pad(date.getHours())}:${pad(date.getMinutes())}:${pad(date.getSeconds())}`;
}
export function activityDateTime(item: TimelineItem): string {
  switch (item.kind) {
    case 'fuel':
      return `${item.log.date} ${item.log.time ?? '00:00'}`;
    case 'expense':
      return `${item.expense.date} ${item.expense.time ?? '00:00'}`;
    case 'service':
      return `${item.record.date} ${item.record.time ?? '00:00'}`;
    // A reminder's activity happened when it was created, not on its future due date.
    case 'reminder':
      return localCreationTime(item.reminder.createdAt);
    case 'reading':
      return `${item.reading.date} ${item.reading.time ?? '00:00'}`;
    case 'route':
      return `${item.route.endDate ?? item.route.startDate ?? localCreationTime(item.route.createdAt).slice(0, 10)} ${item.route.endTime ?? item.route.startTime ?? '00:00'}`;
    case 'checklist':
      return `${item.run.date} ${item.run.time ?? '00:00'}`;
    case 'income':
      return `${item.income.date} ${item.income.time ?? '00:00'}`;
  }
}
export const activityDate = (item: TimelineItem) =>
  activityDateTime(item).slice(0, 10);
export function activityEditRoute(item: TimelineItem) {
  const id = String(activityId(item));
  switch (item.kind) {
    case 'fuel':
      return { pathname: '/fuel-log-form' as const, params: { id } };
    case 'expense':
      return { pathname: '/expense-form' as const, params: { id } };
    case 'service':
      return { pathname: '/maintenance-form' as const, params: { id } };
    case 'reminder':
      return { pathname: '/reminder-form' as const, params: { id } };
    case 'reading':
      return { pathname: '/reading-form' as const, params: { id } };
    case 'route':
      return { pathname: '/route-form' as const, params: { id } };
    case 'checklist':
      return { pathname: '/checklist-run' as const, params: { runId: id } };
    case 'income':
      return { pathname: '/income-form' as const, params: { id } };
  }
}
export const activityViewRoute = (item: TimelineItem) =>
  item.kind === 'reminder'
    ? {
        pathname: '/maintenance/reminders' as const,
        params: {
          reminderId: String(item.reminder.id),
          vehicleId: String(item.reminder.vehicleId),
        },
      }
    : {
        pathname: '/log-view' as const,
        params: { kind: item.kind, id: String(activityId(item)) },
      };
export async function deleteActivity(db: SQLiteDatabase, item: TimelineItem) {
  const id = activityId(item);
  switch (item.kind) {
    case 'fuel':
      return deleteFuelLog(db, id);
    case 'expense':
      return deleteExpense(db, id);
    case 'service':
      return deleteMaintenance(db, id);
    case 'reminder':
      return deleteReminder(db, id);
    case 'reading':
      return deleteReading(db, id);
    case 'route':
      return deleteRoute(db, id);
    case 'checklist':
      return deleteChecklistRun(db, id);
    case 'income':
      return deleteIncome(db, id);
  }
}
export async function loadActivity(
  db: SQLiteDatabase,
  vehicleId: number,
): Promise<TimelineItem[]> {
  const [fuel, expense, service, reminder, reading, route, checklist, income] =
    await Promise.all([
      getFuelLogs(db, vehicleId),
      getExpenses(db, vehicleId),
      getMaintenanceRecords(db, vehicleId),
      getReminders(db, vehicleId),
      getReadings(db, vehicleId),
      getRoutes(db, vehicleId),
      getChecklistRuns(db, vehicleId),
      getIncomes(db, vehicleId),
    ]);
  const [drivers, places, vehicle] = await Promise.all([
    getDrivers(db),
    db.getAllAsync<{ id: number; name: string }>(
      'SELECT id, name FROM data_lists',
    ),
    getVehicleById(db, vehicleId),
  ]);
  const driverNames = new Map(
    drivers.map((driver) => [driver.id, driver.name]),
  );
  const placeNames = new Map(places.map((place) => [place.id, place.name]));
  const items: TimelineItem[] = [
    ...fuel.map((log) => ({ kind: 'fuel' as const, log })),
    ...expense.map((expense) => ({ kind: 'expense' as const, expense })),
    ...service.map((record) => ({ kind: 'service' as const, record })),
    ...reminder
      .filter((row) => reminderScheduleId(row) == null)
      .map((reminder) => ({ kind: 'reminder' as const, reminder })),
    ...reading.map((reading) => ({ kind: 'reading' as const, reading })),
    ...route.map((route) => ({ kind: 'route' as const, route })),
    ...checklist.map((run) => ({ kind: 'checklist' as const, run })),
    ...income.map((income) => ({ kind: 'income' as const, income })),
  ];
  return items
    .map((item) => {
      const record = activityRecord(item);
      const related = [
        vehicle?.name,
        vehicle?.make,
        vehicle?.model,
        vehicle?.plate,
      ];
      if ('driverId' in record && record.driverId != null)
        related.push(driverNames.get(record.driverId));
      for (const field of [
        'locationId',
        'originPlaceId',
        'destPlaceId',
      ] as const) {
        if (field in record) {
          const id = (record as unknown as Record<string, unknown>)[field];
          if (typeof id === 'number') related.push(placeNames.get(id));
        }
      }
      return { ...item, searchText: related.filter(Boolean).join(' ') };
    })
    .sort(
      (a, b) =>
        activityDateTime(b).localeCompare(activityDateTime(a)) ||
        activityId(b) - activityId(a) ||
        a.kind.localeCompare(b.kind),
    );
}
