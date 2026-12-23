import {
  activityDate,
  activityDateTime,
  type TimelineItem,
} from '@/db/activity';
export type MonthlyRecap = {
  month: string;
  spend: number;
  income: number;
  distance: number | null;
  efficiency: number | null;
  change: number | null;
};
export function monthlyRecaps(
  items: TimelineItem[],
  today: string,
  unit = 'km',
): Map<string, MonthlyRecap> {
  const sorted = [...items].sort((a, b) =>
    activityDateTime(a).localeCompare(activityDateTime(b)),
  );
  const result = new Map<string, MonthlyRecap>();
  const meters: Record<string, number[]> = {};
  let previousMeter: number | null = null;
  const fuelTotals: Record<string, { liters: number; distance: number }> = {};
  let anchor: number | null = null;
  let pending = 0;
  let fuelType: string | null = null;
  for (const item of sorted) {
    const month = activityDate(item).slice(0, 7);
    if (!/^\d{4}-\d{2}$/.test(month)) continue;
    if (!result.has(month))
      result.set(month, {
        month,
        spend: 0,
        income: 0,
        distance: null,
        efficiency: null,
        change: null,
      });
    const recap = result.get(month)!;
    const readings: number[] = [];
    switch (item.kind) {
      case 'fuel': {
        const r = item.log;
        recap.spend += r.cost;
        if (r.odometer != null) readings.push(r.odometer);
        if (r.liters <= 0 || r.chargingKwh != null) break;
        if (fuelType !== r.fuelType) {
          anchor = null;
          pending = 0;
          fuelType = r.fuelType;
        }
        if (anchor != null) pending += r.liters;
        if (r.fullTank && r.odometer != null) {
          if (anchor != null && r.odometer > anchor) {
            const totals = (fuelTotals[month] ??= { liters: 0, distance: 0 });
            totals.liters += pending;
            totals.distance += r.odometer - anchor;
          }
          anchor = r.odometer;
          pending = 0;
        }
        break;
      }
      case 'expense':
        recap.spend += item.expense.amount;
        if (item.expense.odometer != null) readings.push(item.expense.odometer);
        break;
      case 'service':
        recap.spend += item.record.totalCost;
        if (item.record.odometer != null) readings.push(item.record.odometer);
        break;
      case 'income':
        recap.income += item.income.amount;
        if (item.income.odometer != null) readings.push(item.income.odometer);
        break;
      case 'reading':
        readings.push(item.reading.odometer);
        break;
      case 'route':
        if (item.route.startOdometer != null)
          readings.push(item.route.startOdometer);
        if (item.route.endOdometer != null)
          readings.push(item.route.endOdometer);
        break;
    }
    for (const reading of readings.filter(Number.isFinite)) {
      if (!meters[month])
        meters[month] = previousMeter == null ? [] : [previousMeter];
      meters[month].push(reading);
      previousMeter = reading;
    }
  }
  for (const [month, recap] of result) {
    const values = meters[month] ?? [];
    // A decreasing meter means the interval is unreliable; do not invent distance.
    if (
      values.length > 1 &&
      values.every((v, i) => i === 0 || v >= values[i - 1])
    )
      recap.distance = values.at(-1)! - values[0];
    const totals = fuelTotals[month];
    if (totals && totals.distance > 0 && unit !== 'hours')
      recap.efficiency =
        (totals.liters * 100) /
        (totals.distance * (unit === 'mi' ? 1.609344 : 1));
  }
  for (const [month, recap] of result) {
    const d = new Date(`${month}-01T12:00:00Z`);
    d.setUTCMonth(d.getUTCMonth() - 1);
    const prev = result.get(d.toISOString().slice(0, 7));
    if (
      recap.efficiency != null &&
      prev?.efficiency != null &&
      prev.efficiency > 0
    )
      recap.change =
        ((recap.efficiency - prev.efficiency) / prev.efficiency) * 100;
  }
  return new Map([...result].filter(([month]) => month < today.slice(0, 7)));
}
