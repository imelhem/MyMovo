import { formatCompact, formatMoneyCompact } from '@/utils/format';

describe('formatCompact', () => {
  it('matches the specified examples', () => {
    expect(formatCompact(41139675)).toBe('41.1M');
    expect(formatCompact(123309)).toBe('123.3k');
    expect(formatCompact(8909.6)).toBe('8.9k');
  });

  it('keeps the currency symbol outside the compact group', () => {
    expect(formatMoneyCompact(41139675)).toMatch(/41\.1M$/);
    expect(formatMoneyCompact(41139675).startsWith('41')).toBe(false);
  });

  it('groups values below the k threshold instead of compacting', () => {
    expect(formatCompact(0)).toBe('0');
    expect(formatCompact(999)).toBe('999');
    expect(formatCompact(890.9)).toBe('890.9');
  });

  it('drops a trailing .0 and keeps the sign outside the group', () => {
    expect(formatCompact(12000)).toBe('12k');
    expect(formatCompact(-1200)).toBe('-1.2k');
  });

  it('handles billions and non-finite input', () => {
    expect(formatCompact(2_500_000_000)).toBe('2.5B');
    expect(formatCompact(Number.NaN)).toBe('—');
  });
});
