import type { TimelineItem } from '@/db/activity';
/** All financial outflows, independently of the displayed feed page. */
export function activitySpend(items: TimelineItem[]): number {
  return items.reduce(
    (sum, item) =>
      sum +
      (item.kind === 'fuel'
        ? item.log.cost
        : item.kind === 'expense'
          ? item.expense.amount
          : item.kind === 'service'
            ? item.record.totalCost
            : 0),
    0,
  );
}
