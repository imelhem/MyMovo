/**
 * Reports Center — shared tile metric presentation.
 *
 * Extracted so `StatTile` (carousel) and `SummaryCard` (grid) cannot drift:
 * they render the same figures for different tabs, and two copies of a
 * formatter is exactly how a KPI ends up showing `ILS 41,139,675` in one tab
 * and `ILS 41.1M` in another.
 *
 * Formatting only. No value is derived, rounded for storage, or recalculated.
 */
import {
  formatCompact,
  formatEfficiency,
  formatKm,
  formatMoney,
  formatMoneyCompact,
} from '@/utils/format';

import type { MetricKind, UnitBreakdown } from '@/reports/types';

/** Hard floor for any KPI tile. Below this, titles break between characters. */
export const MIN_CARD = 180;
export const MAX_CARD = 240;
export const GAP = 12;
export const SCREEN_PADDING = 32;

export function unitSuffix(unit: UnitBreakdown['unit']): string {
  if (unit === 'hours') return 'hrs';
  if (unit === 'volume') return 'L';
  return unit;
}

/** Full-precision text, revealed on tap. */
export function fullValue(
  kind: MetricKind,
  value: number,
  unit?: string,
): string {
  if (!Number.isFinite(value)) return '—';
  switch (kind) {
    case 'money':
      return formatMoney(value);
    case 'distance':
      return formatKm(value, unit === 'mi' ? 'mi' : 'km');
    case 'electricConsumption':
      return `${formatCompact(value)} kWh/100 ${unit === 'mi' ? 'mi' : 'km'}`;
    case 'efficiency':
      return formatEfficiency(value);
    case 'pricePerVolume':
      return `${formatMoney(value)}/${unit ?? 'L'}`;
    case 'pricePerDistance':
      return `${formatMoney(value)}/${unit ?? 'km'}`;
    default:
      return formatCompact(value);
  }
}

/** Tile-sized text: compact magnitude so it cannot overflow a narrow card. */
export function compactValue(
  kind: MetricKind,
  value: number,
  unit?: string,
): string {
  if (!Number.isFinite(value)) return '—';
  switch (kind) {
    case 'money':
      return formatMoneyCompact(value);
    case 'distance':
      return unit === 'hours'
        ? `${formatCompact(value)} hrs`
        : `${formatCompact(value)} ${unit ?? 'km'}`;
    case 'electricConsumption':
      return `${formatCompact(value)} kWh/100 ${unit === 'mi' ? 'mi' : 'km'}`;
    case 'efficiency':
      return formatEfficiency(value);
    case 'pricePerVolume':
      return `${formatMoneyCompact(value)}/${unit ?? 'L'}`;
    case 'pricePerDistance':
      return `${formatMoneyCompact(value)}/${unit ?? 'km'}`;
    default:
      return formatCompact(value);
  }
}
