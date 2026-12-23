/**
 * Locale-aware formatting utilities. All output follows the active UI
 * language (`en` / `ar` / `ru`) via `Intl`; underlying stored values
 * (numbers, ISO dates, currency codes) are never mutated.
 */
import { getAppLanguage } from './index';
import { getCurrentLanguage } from './languageService';
import { localeTagFor } from './types';

function activeTag(): string {
  try {
    return localeTagFor(getAppLanguage());
  } catch {
    return localeTagFor(getCurrentLanguage());
  }
}

export function getActiveLocaleTag(): string {
  return activeTag();
}

/**
 * Latin digits in every language, including Arabic. The locale tag already
 * carries the `-u-nu-latn` extension, but runtimes with older ICU ignore
 * that extension, so the numbering system is also passed explicitly.
 */
export const LATIN_DIGITS = { numberingSystem: 'latn' } as const;

export function formatNumber(
  value: number,
  options?: Intl.NumberFormatOptions,
): string {
  if (!Number.isFinite(value)) {
    return '—';
  }
  try {
    return new Intl.NumberFormat(activeTag(), {
      ...LATIN_DIGITS,
      maximumFractionDigits: 2,
      ...options,
    }).format(value);
  } catch {
    return String(value);
  }
}

export function formatInteger(value: number): string {
  return formatNumber(value, { maximumFractionDigits: 0 });
}

export function formatCurrency(
  value: number,
  currencyCode = 'USD',
  options?: { decimals?: number },
): string {
  const decimals = options?.decimals ?? 2;
  try {
    return new Intl.NumberFormat(activeTag(), {
      ...LATIN_DIGITS,
      style: 'currency',
      currency: currencyCode,
      minimumFractionDigits: decimals,
      maximumFractionDigits: decimals,
    }).format(value);
  } catch {
    return `${currencyCode} ${formatNumber(value, {
      minimumFractionDigits: decimals,
      maximumFractionDigits: decimals,
    })}`;
  }
}

export function formatDate(
  value: Date | string,
  options?: Intl.DateTimeFormatOptions,
): string {
  const date = value instanceof Date ? value : new Date(value);
  if (Number.isNaN(date.getTime())) {
    return typeof value === 'string' ? value : '';
  }
  try {
    return new Intl.DateTimeFormat(activeTag(), {
      ...LATIN_DIGITS,
      year: 'numeric',
      month: 'short',
      day: 'numeric',
      ...options,
    }).format(date);
  } catch {
    return date.toDateString();
  }
}

export function formatTime(
  value: Date | string,
  options?: Intl.DateTimeFormatOptions,
): string {
  let date: Date;
  if (value instanceof Date) {
    date = value;
  } else if (/^\d{2}:\d{2}$/.test(value.trim())) {
    const [h, m] = value.trim().split(':').map(Number);
    date = new Date();
    date.setHours(h, m, 0, 0);
  } else {
    date = new Date(value);
  }
  if (Number.isNaN(date.getTime())) {
    return typeof value === 'string' ? value : '';
  }
  try {
    return new Intl.DateTimeFormat(activeTag(), {
      ...LATIN_DIGITS,
      hour: '2-digit',
      minute: '2-digit',
      ...options,
    }).format(date);
  } catch {
    return date.toTimeString().slice(0, 5);
  }
}

const DIVISIONS: { amount: number; unit: Intl.RelativeTimeFormatUnit }[] = [
  { amount: 60, unit: 'second' },
  { amount: 60, unit: 'minute' },
  { amount: 24, unit: 'hour' },
  { amount: 7, unit: 'day' },
  { amount: 4.34524, unit: 'week' },
  { amount: 12, unit: 'month' },
  { amount: Number.POSITIVE_INFINITY, unit: 'year' },
];

export function formatRelativeTime(value: Date | string | number): string {
  const target =
    value instanceof Date
      ? value.getTime()
      : typeof value === 'number'
        ? value
        : new Date(value).getTime();
  if (!Number.isFinite(target)) {
    return '';
  }
  let duration = (target - Date.now()) / 1000;
  try {
    for (const division of DIVISIONS) {
      if (Math.abs(duration) < division.amount) {
        return new Intl.RelativeTimeFormat(activeTag(), {
          numeric: 'auto',
        }).format(Math.round(duration), division.unit);
      }
      duration /= division.amount;
    }
  } catch {
    // Fall through to ISO fallback.
  }
  return new Date(target).toDateString();
}
