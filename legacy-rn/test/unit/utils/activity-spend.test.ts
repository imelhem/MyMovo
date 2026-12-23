import { expect, it } from '@jest/globals';
import { activitySpend } from '@/utils/activity-spend';
import type { TimelineItem } from '@/db/activity';
it('includes fuel, expenses and services while excluding income and reminders', () => {
  const items = [
    { kind: 'fuel', log: { cost: 10 } },
    { kind: 'expense', expense: { amount: 20 } },
    { kind: 'service', record: { totalCost: 30 } },
    { kind: 'income', income: { amount: 100 } },
    { kind: 'reminder', reminder: {} },
  ] as TimelineItem[];
  expect(activitySpend(items)).toBe(60);
});
it('totals all matching records instead of the first twelve displayed', () => {
  const items = Array.from({ length: 20 }, () => ({
    kind: 'expense',
    expense: { amount: 5 },
  })) as TimelineItem[];
  expect(activitySpend(items)).toBe(100);
});
