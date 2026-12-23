import type { SQLiteDatabase } from 'expo-sqlite';
import type { LogDraft } from '@/utils/log-validation';

// Odometer chronology needs six small projections, not timeline labels, notes,
// attachments, drivers, places or item hydration.
const meters = `
SELECT 'fuel' kind, id, vehicle_id vehicleId, date, time, odometer FROM fuel_logs WHERE vehicle_id = ? AND odometer IS NOT NULL
UNION ALL SELECT 'expense', id, vehicle_id, date, time, odometer FROM expenses WHERE vehicle_id = ? AND odometer IS NOT NULL
UNION ALL SELECT 'service', id, vehicle_id, date, time, odometer FROM maintenance_records WHERE vehicle_id = ? AND odometer IS NOT NULL
UNION ALL SELECT 'reading', id, vehicle_id, date, time, odometer FROM readings WHERE vehicle_id = ? AND odometer IS NOT NULL
UNION ALL SELECT 'income', id, vehicle_id, date, time, odometer FROM incomes WHERE vehicle_id = ? AND odometer IS NOT NULL
UNION ALL SELECT 'route', id, vehicle_id, COALESCE(end_date, start_date, ''), COALESCE(end_time, start_time), end_odometer FROM routes WHERE vehicle_id = ? AND end_odometer IS NOT NULL`;

const comparable = {
  fuel: `SELECT 'fuel' kind, id, vehicle_id vehicleId, date, time,
    lower(trim(COALESCE(fuel_type, ''))) category, cost amount,
    COALESCE(charging_kwh, liters) quantity,
    CASE WHEN charging_kwh IS NOT NULL THEN cost / NULLIF(charging_kwh, 0) ELSE price_per_liter END unitPrice,
    odometer FROM fuel_logs WHERE vehicle_id = ?`,
  expense: `SELECT 'expense' kind, e.id, e.vehicle_id vehicleId, e.date, e.time,
    (SELECT group_concat(name, '|') FROM (
      SELECT lower(trim(COALESCE(NULLIF(e.category, ''), 'Other'))) name
      UNION SELECT lower(trim(category)) FROM expense_items WHERE expense_id = e.id
      ORDER BY name)) category,
    e.amount, NULL quantity, NULL unitPrice, e.odometer FROM expenses e WHERE e.vehicle_id = ?`,
  service: `SELECT 'service' kind, e.id, e.vehicle_id vehicleId, e.date, e.time,
    (SELECT group_concat(name, '|') FROM (
      SELECT lower(trim(COALESCE(NULLIF(e.service_type, ''), NULLIF(e.type, ''), 'Other'))) name
      UNION SELECT lower(trim(service_type)) FROM maintenance_items WHERE maintenance_id = e.id
      ORDER BY name)) category,
    CASE WHEN total_cost >= 0 THEN total_cost ELSE COALESCE(parts_cost, 0) + COALESCE(labor_cost, 0) END amount,
    NULL quantity, NULL unitPrice, e.odometer FROM maintenance_records e WHERE e.vehicle_id = ?`,
};

/** At most 13 rows: ten recent comparables, one duplicate and two neighbours. */
export async function loadLogValidationContext(
  db: SQLiteDatabase,
  draft: LogDraft,
): Promise<LogDraft[]> {
  const source = comparable[draft.kind as keyof typeof comparable];
  if (!source) throw new Error('Unsupported bounded validation kind');
  const stamp = `${draft.date} ${draft.time ?? '00:00'}`;
  const category = (draft.category ?? '').trim().toLowerCase();
  const prefix = `WITH candidates AS (${source}) SELECT * FROM candidates WHERE (? IS NULL OR id != ?) AND category = ?`;
  const [recent, duplicate, previous, next] = await Promise.all([
    db.getAllAsync<LogDraft>(
      `${prefix} AND date || ' ' || COALESCE(time, '00:00') <= ? ORDER BY date DESC, COALESCE(time, '00:00') DESC, id DESC LIMIT 10`,
      draft.vehicleId,
      draft.id ?? null,
      draft.id ?? null,
      category,
      stamp,
    ),
    db.getAllAsync<LogDraft>(
      `${prefix} AND date = ?
      AND ((amount IS NULL AND ? IS NULL) OR abs(amount - ?) < 0.001)
      AND ((quantity IS NULL AND ? IS NULL) OR abs(quantity - ?) < 0.001)
      AND ((odometer IS NULL AND ? IS NULL) OR abs(odometer - ?) < 0.001) LIMIT 1`,
      draft.vehicleId,
      draft.id ?? null,
      draft.id ?? null,
      category,
      draft.date,
      draft.amount ?? null,
      draft.amount ?? null,
      draft.quantity ?? null,
      draft.quantity ?? null,
      draft.odometer ?? null,
      draft.odometer ?? null,
    ),
    ...(['<', '>'] as const).map((operator) =>
      db.getAllAsync<LogDraft>(
        `WITH meter_history AS (${meters}) SELECT * FROM meter_history
       WHERE NOT (kind = ? AND id = ?) AND date || ' ' || COALESCE(time, '00:00') ${operator} ?
       ORDER BY date ${operator === '<' ? 'DESC' : 'ASC'}, COALESCE(time, '00:00') ${operator === '<' ? 'DESC' : 'ASC'}, id DESC, kind ASC LIMIT 1`,
        ...Array(6).fill(draft.vehicleId),
        draft.kind,
        draft.id ?? -1,
        stamp,
      ),
    ),
  ]);
  const unique = new Map<string, LogDraft>();
  for (const row of [...recent, ...duplicate, ...previous, ...next]) {
    const key = `${row.kind}:${row.id}`;
    // Meter projections must not overwrite richer comparable rows.
    if (!unique.has(key)) unique.set(key, row);
  }
  return [...unique.values()];
}
