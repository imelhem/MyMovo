// Port of legacy-rn/src/reports/route.ts: route distance, income, driver pay
// and net, the per-distance rates, and the monthly, driver and route-type
// charts. Distances are per unit group.
import '../../data/logs/routes.dart';
import 'series.dart';
import 'types.dart';

const _routeTypeLabelKeys = {
  RouteType.trip: 'reports.slices.trip',
  RouteType.freight: 'reports.slices.freight',
};

const unattributedDriver = 'reports.slices.unattributedDriver';

double? _totalOrNull(List<num> values) => values.isEmpty ? null : sum(values);

double? _ratio(double? numerator, num? denominator) =>
    numerator == null || denominator == null
    ? null
    : divide(numerator, denominator);

/// The recorded distance, else the odometer delta; null when neither is
/// positive.
double? _distanceOf(Route r) {
  if (r.distance.isFinite && r.distance > 0) return r.distance.toDouble();
  final start = r.startOdometer, end = r.endOdometer;
  if (start == null || end == null) return null;
  final delta = end - start;
  return delta > 0 ? delta.toDouble() : null;
}

typedef _Sample = ({
  int vehicleId,
  String date,
  double? distance,
  double income,
  double driverPay,
  RouteType routeType,
  int? driverId,
});

ReportResult buildRouteReport(ReportDataset dataset) {
  final samples = <_Sample>[
    for (final r in dataset.routes)
      (
        vehicleId: r.vehicleId,
        date: r.startDate ?? r.endDate ?? r.createdAt,
        distance: _distanceOf(r),
        income: r.income.toDouble(),
        driverPay: r.driverPay.toDouble(),
        routeType: r.routeType,
        driverId: r.driverId,
      ),
  ];
  final groups = unitGroups(dataset);
  final single = !dataset.scope.isAll;
  final incomeTotal = _totalOrNull([for (final s in samples) s.income]);
  final payTotal = _totalOrNull([for (final s in samples) s.driverPay]);
  final netTotal = _totalOrNull([
    for (final s in samples) s.income - s.driverPay,
  ]);
  final costTotal = _totalOrNull([
    ?_totalOrNull([for (final r in dataset.fuelLogs) r.cost]),
    ?_totalOrNull([for (final r in dataset.expenses) r.amount]),
    ?_totalOrNull([for (final r in dataset.services) r.totalCost]),
  ]);

  double? groupDistance(List<int> ids) => _totalOrNull([
    for (final s in samples)
      if (ids.contains(s.vehicleId)) ?s.distance,
  ]);
  int? groupCount(List<int> ids) {
    final n = samples.where((s) => ids.contains(s.vehicleId)).length;
    return n == 0 ? null : n;
  }

  ReportWidget perUnit(
    String key,
    MetricKind kind,
    double? Function(List<int> ids) calculate,
  ) {
    final b = breakdown(groups, (_, ids) => calculate(ids), singleUnit: single);
    return ReportWidget(key: key, kind: kind, value: b.value, byUnit: b.byUnit);
  }

  final buckets = monthBuckets(dataset.bounds, [
    for (final s in samples) s.date,
  ]);
  final distance = <String, double>{};
  final income = <String, double>{};
  final pay = <String, double>{};
  void add(Map<String, double> map, String key, double amount) =>
      map[key] = (map[key] ?? 0) + amount;
  for (final s in samples) {
    final key = monthKey(s.date);
    if (s.distance case final d?) add(distance, key, d);
    add(income, key, s.income);
    add(pay, key, s.driverPay);
  }
  List<BarPoint> monthly(Map<String, double> m) => [
    for (final key in buckets) (label: key, value: m[key] ?? 0),
  ];
  final byDriver = groupTotals(
    samples,
    (s) => s.driverId == null ? unattributedDriver : '${s.driverId}',
    (s) => s.income,
  );
  final byType = groupTotals(
    samples,
    (s) => _routeTypeLabelKeys[s.routeType],
    (s) => s.income,
  );

  return ReportResult(
    widgets: [
      perUnit('routeDistanceTotal', MetricKind.distance, groupDistance),
      ReportWidget(
        key: 'routeCount',
        kind: MetricKind.count,
        value: samples.isEmpty ? null : samples.length.toDouble(),
      ),
      perUnit(
        'avgDistancePerRoute',
        MetricKind.distance,
        (ids) => _ratio(groupDistance(ids), groupCount(ids)),
      ),
      ReportWidget(
        key: 'routeIncomeTotal',
        kind: MetricKind.money,
        value: incomeTotal,
      ),
      ReportWidget(
        key: 'routeDriverPayTotal',
        kind: MetricKind.money,
        value: payTotal,
      ),
      ReportWidget(
        key: 'routeNetTotal',
        kind: MetricKind.money,
        value: netTotal,
      ),
      perUnit(
        'routeIncomePerDistance',
        MetricKind.pricePerDistance,
        (ids) => _ratio(incomeTotal, groupDistance(ids)),
      ),
      perUnit(
        'routeCostPerDistance',
        MetricKind.pricePerDistance,
        (ids) => _ratio(costTotal, groupDistance(ids)),
      ),
    ],
    charts: [
      BarChartSpec('monthlyRouteDistance', [
        ChartSeries(
          nameKey: 'reports.series.routeDistance',
          points: monthly(distance),
        ),
      ]),
      BarChartSpec('monthlyRouteIncomeVsPay', [
        ChartSeries(
          nameKey: 'reports.series.routeIncome',
          points: monthly(income),
        ),
        ChartSeries(nameKey: 'reports.series.driverPay', points: monthly(pay)),
      ]),
      BarChartSpec('driverContribution', [
        ChartSeries(
          nameKey: 'reports.series.routeIncome',
          points: ranked(byDriver),
        ),
      ]),
      DonutChartSpec('routeTypeDistribution', [
        for (final s in ranked(byType, byType.length))
          if (s.value > 0) s,
      ]),
    ],
  );
}
