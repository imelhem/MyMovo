// Port of legacy-rn/src/reports/general.ts: balance, totals, distance and
// cost per distance, plus the month charts and the odometer trend.
import 'series.dart';
import 'types.dart';

double? _totalOrNull(List<num> values) => values.isEmpty ? null : sum(values);

double? _ratio(double? numerator, double? denominator) =>
    numerator == null || denominator == null
    ? null
    : divide(numerator, denominator);

typedef _Sample = ({int vehicleId, String date, int rank, int id, num value});

/// Every odometer reading in the dataset, ordered by date, then source
/// (reading, fuel, expense, service), then id.
List<_Sample> _odometerSamples(ReportDataset d) {
  final samples = <_Sample>[];
  void push(int vehicleId, String date, int rank, int id, num? value) {
    if (value != null && value.isFinite) {
      samples.add((
        vehicleId: vehicleId,
        date: date,
        rank: rank,
        id: id,
        value: value,
      ));
    }
  }

  for (final r in d.readings) {
    push(r.vehicleId, r.date, 0, r.id, r.odometer);
  }
  for (final r in d.fuelLogs) {
    push(r.vehicleId, r.date, 1, r.id, r.odometer);
  }
  for (final r in d.expenses) {
    push(r.vehicleId, r.date, 2, r.id, r.odometer);
  }
  for (final r in d.services) {
    push(r.vehicleId, r.date, 3, r.id, r.odometer);
  }
  return stableSorted(samples, (a, b) {
    if (a.date != b.date) return a.date.compareTo(b.date);
    final byRank = a.rank - b.rank;
    return byRank != 0 ? byRank : a.id - b.id;
  });
}

Map<int, List<double>> _distancesByVehicle(ReportDataset d) {
  final perVehicle = <int, List<_Sample>>{};
  for (final s in _odometerSamples(d)) {
    (perVehicle[s.vehicleId] ??= []).add(s);
  }
  return {
    for (final e in perVehicle.entries)
      e.key: consecutiveDistances([
        for (final s in byDateAsc(e.value, (s) => s.date, (s) => s.id)) s.value,
      ]),
  };
}

double? _groupDistance(Map<int, List<double>> distances, List<int> ids) =>
    _totalOrNull([for (final id in ids) ...?distances[id]]);

List<LinePoint> _odometerTrend(ReportDataset d) {
  final ids = scopedVehicleIds(d);
  if (ids.length != 1) return const [];
  final samples = stableSorted(
    _odometerSamples(d).where((s) => s.vehicleId == ids.single),
    (a, b) => a.date.compareTo(b.date),
  );
  if (samples.isEmpty) return const [];
  final first = samples.first.date;
  return [
    for (final (i, s) in samples.indexed)
      (x: (daysBetween(first, s.date) ?? i).toDouble(), y: s.value.toDouble()),
  ];
}

ReportResult buildGeneralReport(ReportDataset dataset) {
  final fuelTotal = _totalOrNull([for (final r in dataset.fuelLogs) r.cost]);
  final expenseTotal = _totalOrNull([
    for (final r in dataset.expenses) r.amount,
  ]);
  final serviceTotal = _totalOrNull([
    for (final r in dataset.services) r.totalCost,
  ]);
  final incomeTotal = _totalOrNull([for (final r in dataset.incomes) r.amount]);
  final costTotal = _totalOrNull([?fuelTotal, ?expenseTotal, ?serviceTotal]);
  final balance = incomeTotal == null && costTotal == null
      ? null
      : (incomeTotal ?? 0) - (costTotal ?? 0);

  final groups = unitGroups(dataset);
  final distances = _distancesByVehicle(dataset);
  final single = !dataset.scope.isAll;
  final distance = breakdown(
    groups,
    (_, ids) => _groupDistance(distances, ids),
    singleUnit: single,
  );
  final perDistance = breakdown(
    groups,
    (_, ids) => _ratio(costTotal, _groupDistance(distances, ids)),
    singleUnit: single,
  );

  final buckets = monthBuckets(dataset.bounds, [
    for (final r in dataset.fuelLogs) r.date,
    for (final r in dataset.expenses) r.date,
    for (final r in dataset.services) r.date,
    for (final r in dataset.incomes) r.date,
  ]);
  final monthlyCost = <String, double>{};
  final monthlyIncome = <String, double>{};
  void add(Map<String, double> map, String date, num amount) {
    final key = monthKey(date);
    map[key] = (map[key] ?? 0) + amount;
  }

  for (final r in dataset.fuelLogs) {
    add(monthlyCost, r.date, r.cost);
  }
  for (final r in dataset.expenses) {
    add(monthlyCost, r.date, r.amount);
  }
  for (final r in dataset.services) {
    add(monthlyCost, r.date, r.totalCost);
  }
  for (final r in dataset.incomes) {
    add(monthlyIncome, r.date, r.amount);
  }
  List<BarPoint> points(Map<String, double> map) => [
    for (final key in buckets) (label: key, value: map[key] ?? 0),
  ];

  return ReportResult(
    widgets: [
      ReportWidget(key: 'balance', kind: MetricKind.money, value: balance),
      ReportWidget(
        key: 'incomeTotal',
        kind: MetricKind.money,
        value: incomeTotal,
      ),
      ReportWidget(
        key: 'expenseTotal',
        kind: MetricKind.money,
        value: expenseTotal,
      ),
      ReportWidget(key: 'costTotal', kind: MetricKind.money, value: costTotal),
      ReportWidget(
        key: 'distanceTotal',
        kind: MetricKind.distance,
        value: distance.value,
        byUnit: distance.byUnit,
      ),
      ReportWidget(
        key: 'avgCostPerDistance',
        kind: MetricKind.pricePerDistance,
        value: perDistance.value,
        byUnit: perDistance.byUnit,
      ),
    ],
    charts: [
      BarChartSpec('incomeVsExpense', [
        ChartSeries(
          nameKey: 'reports.series.income',
          points: points(monthlyIncome),
        ),
        ChartSeries(
          nameKey: 'reports.series.cost',
          points: points(monthlyCost),
        ),
      ]),
      DonutChartSpec('costDistribution', [
        for (final s in <Slice>[
          (label: 'reports.slices.fuel', value: fuelTotal ?? 0),
          (label: 'reports.slices.expense', value: expenseTotal ?? 0),
          (label: 'reports.slices.service', value: serviceTotal ?? 0),
        ])
          if (s.value > 0) s,
      ]),
      BarChartSpec('monthlyCostTrend', [
        ChartSeries(
          nameKey: 'reports.series.cost',
          points: points(monthlyCost),
        ),
      ]),
      LineChartSpec('odometerTrend', _odometerTrend(dataset)),
    ],
  );
}
