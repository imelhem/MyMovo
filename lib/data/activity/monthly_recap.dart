// Port of legacy-rn/src/utils/monthly-recap.ts: per-month spend, income,
// recorded distance and full-tank fuel consumption for the timeline.
import 'activity.dart';

class MonthlyRecap {
  MonthlyRecap(this.month);

  final String month;
  num spend = 0;
  num income = 0;
  num? distance;

  /// L/100km over full-tank intervals; null without one.
  double? efficiency;

  /// Percent change in [efficiency] from the previous month.
  double? change;
}

/// Completed months only (before [today]'s month), oldest first.
Map<String, MonthlyRecap> monthlyRecaps(
  List<TimelineItem> items,
  String today, {
  String unit = 'km',
}) {
  final sorted = items.indexed.toList()
    ..sort((a, b) {
      final c = a.$2.dateTime.compareTo(b.$2.dateTime);
      return c != 0 ? c : a.$1.compareTo(b.$1);
    });
  final result = <String, MonthlyRecap>{};
  final meters = <String, List<num>>{};
  num? previousMeter;
  final fuelTotals = <String, ({num liters, num distance})>{};
  num? anchor;
  num pending = 0;
  String? fuelType;
  final monthPattern = RegExp(r'^\d{4}-\d{2}$');

  for (final (_, item) in sorted) {
    final month = item.date.substring(0, 7);
    if (!monthPattern.hasMatch(month)) continue;
    final recap = result.putIfAbsent(month, () => MonthlyRecap(month));
    final readings = <num>[];
    switch (item) {
      case FuelItem(:final log):
        recap.spend += log.cost;
        if (log.odometer != null) readings.add(log.odometer!);
        if (log.liters <= 0 || log.chargingKwh != null) break;
        if (fuelType != log.fuelType) {
          anchor = null;
          pending = 0;
          fuelType = log.fuelType;
        }
        if (anchor != null) pending += log.liters;
        if (log.fullTank && log.odometer != null) {
          final odo = log.odometer!;
          if (anchor != null && odo > anchor) {
            final t = fuelTotals[month] ?? (liters: 0, distance: 0);
            fuelTotals[month] = (
              liters: t.liters + pending,
              distance: t.distance + (odo - anchor),
            );
          }
          anchor = odo;
          pending = 0;
        }
      case ExpenseItemRow(:final expense):
        recap.spend += expense.amount;
        if (expense.odometer != null) readings.add(expense.odometer!);
      case ServiceItem(:final service):
        recap.spend += service.totalCost;
        if (service.odometer != null) readings.add(service.odometer!);
      case IncomeItem(:final income):
        recap.income += income.amount;
        if (income.odometer != null) readings.add(income.odometer!);
      case ReadingItem(:final reading):
        readings.add(reading.odometer);
      case RouteItem(:final route):
        if (route.startOdometer != null) readings.add(route.startOdometer!);
        if (route.endOdometer != null) readings.add(route.endOdometer!);
      case ReminderItem() || ChecklistItem():
        break;
    }
    for (final r in readings.where((r) => r.isFinite)) {
      meters.putIfAbsent(
        month,
        () => previousMeter == null ? [] : [previousMeter],
      );
      meters[month]!.add(r);
      previousMeter = r;
    }
  }

  final miles = unit == 'mi' ? 1.609344 : 1;
  for (final recap in result.values) {
    final values = meters[recap.month] ?? const <num>[];
    // A decreasing meter makes the interval unreliable: no distance.
    var rising = true;
    for (var i = 1; i < values.length; i++) {
      if (values[i] < values[i - 1]) rising = false;
    }
    if (values.length > 1 && rising) {
      recap.distance = values.last - values.first;
    }
    final totals = fuelTotals[recap.month];
    if (totals != null && totals.distance > 0 && unit != 'hours') {
      recap.efficiency = totals.liters * 100 / (totals.distance * miles);
    }
  }
  for (final recap in result.values) {
    final y = int.parse(recap.month.substring(0, 4));
    final m = int.parse(recap.month.substring(5, 7));
    final prevDate = DateTime.utc(y, m - 1);
    final prev =
        result['${prevDate.year.toString().padLeft(4, '0')}-${prevDate.month.toString().padLeft(2, '0')}'];
    final pe = prev?.efficiency;
    if (recap.efficiency != null && pe != null && pe > 0) {
      recap.change = (recap.efficiency! - pe) / pe * 100;
    }
  }
  final current = today.substring(0, 7);
  return {
    for (final e in result.entries)
      if (e.key.compareTo(current) < 0) e.key: e.value,
  };
}
