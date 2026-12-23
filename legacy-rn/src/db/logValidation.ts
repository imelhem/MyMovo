import type { SQLiteDatabase } from 'expo-sqlite';
import { loadActivity } from './activity';
import { loadLogValidationContext } from './logValidationQueries';
import type { LogDraft } from '@/utils/log-validation';
const categories = (values: string[]) =>
  [...values]
    .map((v) => v.trim().toLowerCase())
    .sort()
    .join('|');
export async function loadValidationHistory(
  db: SQLiteDatabase,
  vehicleId: number,
  draft?: LogDraft,
): Promise<LogDraft[]> {
  if (draft && ['fuel', 'expense', 'service'].includes(draft.kind))
    return loadLogValidationContext(db, draft);
  return (await loadActivity(db, vehicleId)).map((item) => {
    switch (item.kind) {
      case 'fuel': {
        const r = item.log;
        const electric = r.chargingKwh != null;
        return {
          kind: item.kind,
          vehicleId,
          id: r.id,
          date: r.date,
          time: r.time,
          category: r.fuelType ?? '',
          amount: r.cost,
          quantity: electric ? r.chargingKwh : r.liters,
          unitPrice: electric
            ? r.chargingKwh
              ? r.cost / r.chargingKwh
              : null
            : r.pricePerLiter,
          odometer: r.odometer,
        };
      }
      case 'expense': {
        const r = item.expense;
        return {
          kind: item.kind,
          vehicleId,
          id: r.id,
          date: r.date,
          time: r.time,
          category: categories(
            r.categories.length ? r.categories : [r.category],
          ),
          amount: r.amount,
          odometer: r.odometer,
        };
      }
      case 'service': {
        const r = item.record;
        return {
          kind: item.kind,
          vehicleId,
          id: r.id,
          date: r.date,
          time: r.time,
          category: categories(
            r.serviceTypes.length ? r.serviceTypes : [r.serviceType],
          ),
          amount: r.totalCost,
          odometer: r.odometer,
        };
      }
      case 'income': {
        const r = item.income;
        return {
          kind: item.kind,
          vehicleId,
          id: r.id,
          date: r.date,
          time: r.time,
          category: r.source,
          amount: r.amount,
          odometer: r.odometer,
        };
      }
      case 'reading':
        return { ...item.reading, kind: item.kind };
      case 'route': {
        const r = item.route;
        return {
          kind: item.kind,
          vehicleId,
          id: r.id,
          date: r.startDate ?? '',
          time: r.startTime,
          endDate: r.endDate,
          endTime: r.endTime,
          category: r.routeType,
          amount: r.total,
          odometer: r.endOdometer,
          startOdometer: r.startOdometer,
          distance: r.distance,
        };
      }
      case 'checklist': {
        const r = item.run;
        return {
          kind: item.kind,
          vehicleId,
          id: r.id,
          date: r.date,
          time: r.time,
          category: String(r.templateId),
        };
      }
      case 'reminder': {
        const r = item.reminder;
        return {
          kind: item.kind,
          vehicleId,
          id: r.id,
          date: r.dueDate ?? '',
          category: `${r.kind}:${r.category ?? r.title}`,
          odometer: r.dueOdometer,
        };
      }
    }
  });
}
