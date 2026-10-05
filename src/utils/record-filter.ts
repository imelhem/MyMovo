import type { TimelineItem } from '@/components/record-timeline';

export type RangeKey =
  | 'all'
  | 'today'
  | 'week'
  | 'currentMonth'
  | 'prevMonth'
  | 'last3'
  | 'last6'
  | 'lastYear'
  | 'currentYear'
  | 'custom';

export const RANGE_OPTIONS: { key: RangeKey; label: string }[] = [
  { key: 'all', label: 'All time' },
  { key: 'today', label: 'Today' },
  { key: 'week', label: 'This week' },
  { key: 'currentMonth', label: 'Current month' },
  { key: 'prevMonth', label: 'Previous month' },
  { key: 'last3', label: 'Last 3 months' },
  { key: 'last6', label: 'Last 6 months' },
  { key: 'lastYear', label: 'Last year' },
  { key: 'currentYear', label: 'Current year' },
  { key: 'custom', label: 'Custom range' },
];

export function toISODateLocal(d: Date): string {
  const month = String(d.getMonth() + 1).padStart(2, '0');
  const day = String(d.getDate()).padStart(2, '0');
  return `${d.getFullYear()}-${month}-${day}`;
}

export function oneYearAgoISO(): string {
  const d = new Date();
  d.setFullYear(d.getFullYear() - 1);
  return toISODateLocal(d);
}

function shiftMonths(
  year: number,
  month: number,
  offset: number,
): { year: number; month: number } {
  const d = new Date(year, month + offset, 1);
  return { year: d.getFullYear(), month: d.getMonth() };
}

/**
 * Inclusive [from, to] ISO bounds for a search time range, or null for
 * "all time" (or an incomplete custom range).
 */
export function rangeBounds(
  range: RangeKey,
  customStart: string,
  customEnd: string,
): { from: string; to: string } | null {
  const today = new Date();
  const todayISO = toISODateLocal(today);
  switch (range) {
    case 'all':
      return null;
    case 'today':
      return { from: todayISO, to: todayISO };
    case 'week': {
      // Monday-based week. `getDay()` is 0 for Sunday, so shift by 1 before
      // subtracting to land on the preceding Monday.
      const monday = new Date(today);
      const offset = (today.getDay() + 6) % 7;
      monday.setDate(today.getDate() - offset);
      return { from: toISODateLocal(monday), to: todayISO };
    }
    case 'currentMonth':
      return {
        from: `${today.getFullYear()}-${String(today.getMonth() + 1).padStart(2, '0')}-01`,
        to: todayISO,
      };
    case 'prevMonth': {
      const { year, month } = shiftMonths(
        today.getFullYear(),
        today.getMonth(),
        -1,
      );
      const prefix = `${year}-${String(month + 1).padStart(2, '0')}`;
      const lastDay = new Date(year, month + 1, 0).getDate();
      return {
        from: `${prefix}-01`,
        to: `${prefix}-${String(lastDay).padStart(2, '0')}`,
      };
    }
    case 'last3':
    case 'last6': {
      const d = new Date(today);
      d.setDate(d.getDate() - (range === 'last3' ? 90 : 180));
      return { from: toISODateLocal(d), to: todayISO };
    }
    case 'lastYear': {
      const year = today.getFullYear() - 1;
      return { from: `${year}-01-01`, to: `${year}-12-31` };
    }
    case 'currentYear':
      return { from: `${today.getFullYear()}-01-01`, to: todayISO };
    case 'custom': {
      const valid =
        /^\d{4}-\d{2}-\d{2}$/.test(customStart) &&
        /^\d{4}-\d{2}-\d{2}$/.test(customEnd) &&
        customStart <= customEnd;
      return valid ? { from: customStart, to: customEnd } : null;
    }
  }
}

function itemHaystack(item: TimelineItem): string {
  const parts: (string | number | null | undefined)[] = [];
  if (item.kind === 'fuel') {
    const log = item.log;
    parts.push(
      log.station,
      log.fuelType,
      log.date,
      log.time,
      log.cost,
      log.odometer,
      log.liters,
      log.notes,
    );
  } else if (item.kind === 'expense') {
    const expense = item.expense;
    parts.push(
      expense.title,
      ...expense.categories,
      expense.description,
      expense.amount,
      expense.date,
      expense.time,
      expense.paymentMethod,
      expense.odometer,
      expense.notes,
    );
  } else if (item.kind === 'service') {
    const record = item.record;
    parts.push(
      record.title,
      ...record.serviceTypes,
      record.description,
      record.totalCost,
      record.date,
      record.time,
      record.paymentMethod,
      record.odometer,
      record.notes,
    );
  } else {
    const run = item.run;
    parts.push(
      run.templateName,
      run.date,
      run.time,
      run.notes,
      ...run.items.map((i) => i.label),
    );
  }
  return parts
    .filter((p) => p != null && String(p).trim() !== '')
    .join(' ')
    .toLowerCase();
}

export function matchesTimelineItem(
  item: TimelineItem,
  query: string,
): boolean {
  const q = query.trim().toLowerCase();
  if (q === '') {
    return true;
  }
  return q.split(/\s+/).every((word) => itemHaystack(item).includes(word));
}
