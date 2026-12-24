// Port of legacy-rn/src/reports/income.ts: income, its daily and per-trip
// rates, net after operating costs and driver pay, and the source, driver
// and trip charts.
import '../../data/logs/routes.dart';
import 'series.dart';
import 'types.dart';

/// Label for a driver id the drivers table no longer resolves.
const unresolvedDriver = '—';

double? _totalOrNull(List<num> values) => values.isEmpty ? null : sum(values);

double? _ratio(double? numerator, num? denominator) =>
    numerator == null || denominator == null
    ? null
    : divide(numerator, denominator);

String _effectiveDate(Route r) => r.startDate ?? r.endDate ?? r.createdAt;

ReportResult buildIncomeReport(ReportDataset dataset) {
  final incomes = dataset.incomes;
  final total = _totalOrNull([for (final i in incomes) i.amount]);
  final perDay = _ratio(total, rangeDayCount(dataset.bounds));
  final perTrip = _ratio(total, incomes.where((i) => i.routeId != null).length);
  final operating =
      sum([for (final r in dataset.fuelLogs) r.cost]) +
      sum([for (final r in dataset.expenses) r.amount]) +
      sum([for (final r in dataset.services) r.totalCost]);
  final driverPay = sum([for (final r in dataset.routes) r.driverPay]);
  final net = total == null ? null : total - operating - driverPay;

  final buckets = monthBuckets(dataset.bounds, [
    for (final i in incomes) i.date,
  ]);
  final monthly = <String, double>{};
  for (final i in incomes) {
    final key = monthKey(i.date);
    monthly[key] = (monthly[key] ?? 0) + i.amount;
  }
  final bySource = groupTotals(incomes, (i) {
    final s = i.source.trim();
    return s.isEmpty ? null : s;
  }, (i) => i.amount);
  final names = {for (final d in dataset.drivers) d.id: d.name};
  final byDriver = groupTotals(incomes, (i) {
    if (i.driverId == null) return null;
    final name = (names[i.driverId] ?? '').trim();
    return name.isEmpty ? unresolvedDriver : name;
  }, (i) => i.amount);

  final tripBuckets = monthBuckets(dataset.bounds, [
    for (final r in dataset.routes) _effectiveDate(r),
  ]);
  final routeIncome = <String, double>{};
  final routePay = <String, double>{};
  for (final r in dataset.routes) {
    final key = monthKey(_effectiveDate(r));
    routeIncome[key] = (routeIncome[key] ?? 0) + r.income;
    routePay[key] = (routePay[key] ?? 0) + r.driverPay;
  }

  return ReportResult(
    widgets: [
      ReportWidget(key: 'incomeTotal', kind: MetricKind.money, value: total),
      ReportWidget(key: 'incomePerDay', kind: MetricKind.money, value: perDay),
      ReportWidget(
        key: 'incomePerTrip',
        kind: MetricKind.money,
        value: perTrip,
      ),
      ReportWidget(key: 'netAfterCosts', kind: MetricKind.money, value: net),
    ],
    charts: [
      BarChartSpec('monthlyIncomeTrend', [
        ChartSeries(
          nameKey: 'reports.series.income',
          points: [
            for (final key in buckets) (label: key, value: monthly[key] ?? 0),
          ],
        ),
      ]),
      DonutChartSpec('incomeByCategory', [
        for (final s in ranked(bySource, bySource.length))
          if (s.value > 0) s,
      ]),
      BarChartSpec('driverIncome', [
        ChartSeries(nameKey: 'reports.series.income', points: ranked(byDriver)),
      ]),
      BarChartSpec('tripEconomics', [
        ChartSeries(
          nameKey: 'reports.series.routeIncome',
          points: [
            for (final key in tripBuckets)
              (label: key, value: routeIncome[key] ?? 0),
          ],
        ),
        ChartSeries(
          nameKey: 'reports.series.driverPay',
          points: [
            for (final key in tripBuckets)
              (label: key, value: routePay[key] ?? 0),
          ],
        ),
      ]),
    ],
  );
}
