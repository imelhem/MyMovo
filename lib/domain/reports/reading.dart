// Port of legacy-rn/src/reports/reading.ts: odometer readings, their spread,
// the distance and days between them, and the trend charts. Odometer figures
// are per unit group.
import 'dart:math' as math;

import '../../data/logs/readings.dart';
import 'series.dart';
import 'types.dart';

List<Reading> _ordered(Iterable<Reading> rows) =>
    byDateAsc(rows, (r) => r.date, (r) => r.id);

typedef _Interval = ({String endDate, int endId, int days});

List<_Interval> _intervalsOf(List<Reading> rows) {
  final o = _ordered(rows);
  return [
    for (var i = 1; i < o.length; i++)
      if (daysBetween(o[i - 1].date, o[i].date) case final d? when d > 0)
        (endDate: o[i].date, endId: o[i].id, days: d),
  ];
}

double? _latestChangeOf(List<Reading> rows) {
  if (rows.length < 2) return null;
  final o = _ordered(rows);
  return (o.last.odometer - o[o.length - 2].odometer).toDouble();
}

ReportResult buildReadingReport(ReportDataset dataset) {
  final perVehicle = <int, List<Reading>>{};
  for (final r in dataset.readings) {
    (perVehicle[r.vehicleId] ??= []).add(r);
  }
  perVehicle.updateAll((_, rows) => _ordered(rows));
  final groups = unitGroups(dataset);
  final single = !dataset.scope.isAll;
  List<Reading> rowsFor(List<int> ids) => _ordered([
    for (final id in ids)
      for (final r in perVehicle[id] ?? const <Reading>[])
        if (r.odometer.isFinite) r,
  ]);
  ({double? value, List<UnitBreakdown>? byUnit}) perUnit(
    double? Function(List<int> ids) calculate,
  ) => breakdown(groups, (_, ids) => calculate(ids), singleUnit: single);

  final latest = perUnit((ids) => rowsFor(ids).lastOrNull?.odometer.toDouble());
  double? extreme(List<int> ids, num Function(num, num) pick) {
    final values = [for (final r in rowsFor(ids)) r.odometer];
    return values.isEmpty ? null : values.reduce(pick).toDouble();
  }

  final minReading = perUnit((ids) => extreme(ids, math.min));
  final maxReading = perUnit((ids) => extreme(ids, math.max));
  final perInterval = perUnit(
    (ids) => mean([
      for (final id in ids)
        ...consecutiveDistances([
          for (final r in perVehicle[id] ?? const <Reading>[]) r.odometer,
        ]),
    ]),
  );
  final change = perUnit(
    (ids) => mean([
      for (final id in ids)
        ?_latestChangeOf(perVehicle[id] ?? const <Reading>[]),
    ]),
  );
  final pooled = [
    for (final id in scopedVehicleIds(dataset))
      ..._intervalsOf(perVehicle[id] ?? const <Reading>[]),
  ];
  final avgDays = mean([for (final i in pooled) i.days]);

  ReportWidget distance(
    String key,
    ({double? value, List<UnitBreakdown>? byUnit}) b,
  ) => ReportWidget(
    key: key,
    kind: MetricKind.distance,
    value: b.value,
    byUnit: b.byUnit,
  );

  // Reading trend: single vehicle only.
  final ids = scopedVehicleIds(dataset);
  final trendRows = ids.length != 1
      ? const <Reading>[]
      : _ordered(
          dataset.readings.where(
            (r) => r.vehicleId == ids.single && r.odometer.isFinite,
          ),
        );
  final firstTrend = trendRows.firstOrNull?.date;

  final firstDate = _ordered(dataset.readings).firstOrNull?.date;
  final ordered = stableSorted(pooled, (a, b) {
    final c = a.endDate.compareTo(b.endDate);
    return c != 0 ? c : a.endId - b.endId;
  });
  final observed = [for (final r in dataset.readings) r.date];
  final buckets = monthBuckets(dataset.bounds, observed);
  final counts = <String, double>{};
  for (final date in observed) {
    final key = monthKey(date);
    counts[key] = (counts[key] ?? 0) + 1;
  }

  return ReportResult(
    widgets: [
      ReportWidget(
        key: 'readingCount',
        kind: MetricKind.count,
        value: dataset.readings.isEmpty
            ? null
            : dataset.readings.length.toDouble(),
      ),
      distance('latestReading', latest),
      ReportWidget(
        key: 'avgIntervalDays',
        kind: MetricKind.days,
        value: avgDays,
      ),
      distance('distancePerInterval', perInterval),
      distance('minReading', minReading),
      distance('maxReading', maxReading),
      distance('changeVsPrevious', change),
    ],
    charts: [
      LineChartSpec('readingTrend', [
        for (final (i, r) in trendRows.indexed)
          (
            x: (daysBetween(firstTrend, r.date) ?? i).toDouble(),
            y: r.odometer.toDouble(),
          ),
      ]),
      BarChartSpec('readingsPerMonth', [
        ChartSeries(
          nameKey: 'reports.series.readings',
          points: [
            for (final key in buckets) (label: key, value: counts[key] ?? 0),
          ],
        ),
      ]),
      LineChartSpec('intervalTrend', [
        for (final (i, e) in ordered.indexed)
          (
            x:
                ((firstDate == null
                            ? null
                            : daysBetween(firstDate, e.endDate)) ??
                        i)
                    .toDouble(),
            y: e.days.toDouble(),
          ),
      ]),
    ],
  );
}
