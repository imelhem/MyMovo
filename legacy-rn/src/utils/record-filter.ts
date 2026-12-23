import i18n from '@/i18n';
import { activityRecord, type TimelineItem } from '@/db/activity';
import {
  convertLiters,
  convertPricePerFillUnit,
  fuelTypeLabel,
} from '@/utils/format';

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

function normalizeSearch(text: string): string {
  return text
    .normalize('NFKD')
    .replace(/\p{M}/gu, '')
    .toLowerCase()
    .replace(/[٠-٩]/g, (d) => String(d.charCodeAt(0) - 0x660))
    .replace(/[۰-۹]/g, (d) => String(d.charCodeAt(0) - 0x6f0));
}
function searchableValues(value: unknown): string[] {
  if (value == null) return [];
  if (typeof value === 'string') return [value];
  if (typeof value === 'number')
    return [
      String(value),
      Number.isFinite(value) ? value.toFixed(2) : String(value),
      value.toLocaleString('en-US', { maximumFractionDigits: 12 }),
    ];
  if (Array.isArray(value)) return value.flatMap(searchableValues);
  if (typeof value === 'object')
    return Object.entries(value).flatMap(([key, v]) =>
      /^(id|createdAt|updatedAt|attachments|conversionVersion|fillUnitAtWrite)$/.test(
        key,
      ) || key.endsWith('Id')
        ? []
        : searchableValues(v),
    );
  return [];
}
function itemHaystack(item: TimelineItem): string {
  const parts = searchableValues(activityRecord(item));
  parts.push(
    item.kind,
    String(i18n.t(`maintenance:recordTypes.${item.kind}`)),
    item.searchText ?? '',
  );
  if (item.kind === 'fuel')
    parts.push(
      fuelTypeLabel(item.log.fuelType),
      ...searchableValues(convertLiters(item.log.liters)),
      ...searchableValues(
        item.log.pricePerLiter == null
          ? null
          : convertPricePerFillUnit(item.log.pricePerLiter),
      ),
    );
  return normalizeSearch(parts.join(' '));
}
export function matchesTimelineItem(
  item: TimelineItem,
  query: string,
): boolean {
  const words = normalizeSearch(query.trim()).split(/\s+/).filter(Boolean);
  if (!words.length) return true;
  const haystack = itemHaystack(item);
  return words.every((word) => haystack.includes(word));
}
