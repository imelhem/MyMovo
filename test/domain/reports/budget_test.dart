// The budget card's arithmetic: months a period spans and what is left.
import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/domain/reports/budget.dart';

import 'fixtures.dart';

void main() {
  final today = DateTime(2026, 12, 27);

  test('a period counts each calendar month it touches', () {
    expect(budgetMonths(dataset(), today), 3);
    expect(
      budgetMonths(
        dataset(bounds: (from: '2026-12-01', to: '2026-12-27')),
        today,
      ),
      1,
    );
    expect(
      budgetMonths(
        dataset(bounds: (from: '2025-11-20', to: '2026-02-03')),
        today,
      ),
      4,
    );
  });

  test('all time runs from the oldest cost to today, or one month', () {
    expect(budgetMonths(dataset(allBounds: true), today), 1);
    expect(
      budgetMonths(
        dataset(
          allBounds: true,
          expenses: [expense(date: '2026-10-05'), expense(id: 2)],
        ),
        today,
      ),
      12,
    );
  });

  test('what is left goes negative over budget', () {
    expect(budgetUse(budget: 200, spent: 177.73).left, closeTo(22.27, 1e-9));
    expect(budgetUse(budget: 200, spent: 250).left, -50);
    expect(budgetUse(budget: 200, spent: 250).used, 1.25);
    expect(budgetUse(budget: 0, spent: 5).used, 0);
  });
}
