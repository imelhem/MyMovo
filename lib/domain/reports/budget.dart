// The Overview's budget card (App UI design; legacy had no budget): one
// monthly amount, compared with a report period's total cost.
import 'types.dart';

/// Calendar months the report period spans, a part month counting whole.
/// All time runs from the oldest cost record to [today]; with none, one.
int budgetMonths(ReportDataset dataset, DateTime today) {
  var from = dataset.bounds?.from;
  final to = dataset.bounds?.to ?? _iso(today);
  if (from == null) {
    final dates = [
      for (final r in dataset.fuelLogs) r.date,
      for (final r in dataset.expenses) r.date,
      for (final r in dataset.services) r.date,
    ]..sort();
    from = dates.firstOrNull;
  }
  if (from == null) return 1;
  final a = DateTime.tryParse(from), b = DateTime.tryParse(to);
  if (a == null || b == null) return 1;
  final months = (b.year - a.year) * 12 + b.month - a.month + 1;
  return months < 1 ? 1 : months;
}

/// Spending against a budget: what is left (negative when over) and the
/// share used, which can pass 1.
({num left, double used}) budgetUse({
  required num budget,
  required num spent,
}) => (left: budget - spent, used: budget <= 0 ? 0 : spent / budget);

String _iso(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';
