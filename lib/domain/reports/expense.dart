// Port of legacy-rn/src/reports/expense.ts: expense spend, its daily and
// per-distance rates, and the category charts.
import '../../data/logs/expenses.dart';
import 'series.dart';
import 'types.dart';

double? _totalOrNull(List<num> values) => values.isEmpty ? null : sum(values);

double? _ratio(double? numerator, num? denominator) =>
    numerator == null || denominator == null
    ? null
    : divide(numerator, denominator);

String? _categoryOf(Expense e) {
  final primary = e.category.trim();
  if (primary.isNotEmpty) return primary;
  return e.categories.where((c) => c.trim().isNotEmpty).firstOrNull?.trim();
}

ReportResult buildExpenseReport(ReportDataset dataset) {
  final expenses = dataset.expenses;
  final total = _totalOrNull([for (final e in expenses) e.amount]);
  final perDay = _ratio(total, rangeDayCount(dataset.bounds));
  final distances = distancesByVehicle(dataset);
  final perKm = breakdown(
    unitGroups(dataset),
    (_, ids) => _ratio(total, groupDistance(distances, ids)),
    singleUnit: !dataset.scope.isAll,
  );

  final buckets = monthBuckets(dataset.bounds, [
    for (final e in expenses) e.date,
  ]);
  final monthly = <String, double>{};
  for (final e in expenses) {
    final key = monthKey(e.date);
    monthly[key] = (monthly[key] ?? 0) + e.amount;
  }
  final totals = groupTotals(expenses, _categoryOf, (e) => e.amount);

  return ReportResult(
    widgets: [
      ReportWidget(key: 'expenseTotal', kind: MetricKind.money, value: total),
      ReportWidget(key: 'expensePerDay', kind: MetricKind.money, value: perDay),
      ReportWidget(
        key: 'expensePerKm',
        kind: MetricKind.pricePerDistance,
        value: perKm.value,
        byUnit: perKm.byUnit,
      ),
    ],
    charts: [
      BarChartSpec('monthlyExpenseTrend', [
        ChartSeries(
          nameKey: 'reports.series.expense',
          points: [
            for (final key in buckets) (label: key, value: monthly[key] ?? 0),
          ],
        ),
      ]),
      DonutChartSpec('expenseByCategory', [
        for (final s in ranked(totals, totals.length))
          if (s.value > 0) s,
      ]),
      BarChartSpec('topExpenseCategories', [
        ChartSeries(nameKey: 'reports.series.expense', points: ranked(totals)),
      ]),
    ],
  );
}
