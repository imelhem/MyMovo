// Port of legacy-rn/src/reports/service.ts: service spend, its daily rate,
// the preventive / corrective split and cost per service type. A record
// listing several types splits its cost evenly between them.
import '../../data/logs/maintenance.dart';
import 'series.dart';
import 'types.dart';

const unspecifiedServiceType = 'reports.slices.unspecifiedService';

const _kindLabelKeys = {
  MaintenanceKind.preventive: 'reports.slices.preventive',
  MaintenanceKind.corrective: 'reports.slices.corrective',
};

double? _totalOrNull(List<num> values) => values.isEmpty ? null : sum(values);

List<String> _serviceTypesOf(MaintenanceRecord r) {
  final listed = [
    for (final name in r.serviceTypes)
      if (name.trim().isNotEmpty) name.trim(),
  ];
  if (listed.isNotEmpty) return listed;
  final single = r.serviceType.trim();
  return single.isEmpty ? const [] : [single];
}

Map<String, double> _totalsByServiceType(List<MaintenanceRecord> records) {
  final totals = <String, double>{};
  for (final r in records) {
    final types = _serviceTypesOf(r);
    final keys = types.isEmpty ? const [unspecifiedServiceType] : types;
    final share = r.totalCost / keys.length;
    for (final key in keys) {
      totals[key] = (totals[key] ?? 0) + share;
    }
  }
  return totals;
}

/// Cost and count of one kind; null when there are no services at all.
({double cost, int count})? _kindSummary(
  List<MaintenanceRecord> records,
  MaintenanceKind kind,
) {
  if (records.isEmpty) return null;
  final matching = [
    for (final r in records)
      if (r.type == kind) r,
  ];
  return (
    cost: sum([for (final r in matching) r.totalCost]),
    count: matching.length,
  );
}

ReportResult buildServiceReport(ReportDataset dataset) {
  final services = dataset.services;
  final total = _totalOrNull([for (final r in services) r.totalCost]);
  final days = rangeDayCount(dataset.bounds);
  final perDay = total == null || days == null ? null : divide(total, days);
  final preventive = _kindSummary(services, MaintenanceKind.preventive);
  final corrective = _kindSummary(services, MaintenanceKind.corrective);

  final buckets = monthBuckets(dataset.bounds, [
    for (final r in services) r.date,
  ]);
  final monthly = <String, double>{};
  for (final r in services) {
    final key = monthKey(r.date);
    monthly[key] = (monthly[key] ?? 0) + r.totalCost;
  }
  final byType = _totalsByServiceType(services);

  return ReportResult(
    widgets: [
      ReportWidget(
        key: 'serviceCostTotal',
        kind: MetricKind.money,
        value: total,
      ),
      ReportWidget(
        key: 'serviceCostPerDay',
        kind: MetricKind.money,
        value: perDay,
      ),
      ReportWidget(
        key: 'preventiveCost',
        kind: MetricKind.money,
        value: preventive?.cost,
      ),
      ReportWidget(
        key: 'correctiveCost',
        kind: MetricKind.money,
        value: corrective?.cost,
      ),
      ReportWidget(
        key: 'preventiveCount',
        kind: MetricKind.count,
        value: preventive?.count.toDouble(),
      ),
      ReportWidget(
        key: 'correctiveCount',
        kind: MetricKind.count,
        value: corrective?.count.toDouble(),
      ),
    ],
    charts: [
      BarChartSpec('monthlyServiceCost', [
        ChartSeries(
          nameKey: 'reports.series.serviceCost',
          points: [
            for (final key in buckets) (label: key, value: monthly[key] ?? 0),
          ],
        ),
      ]),
      DonutChartSpec('costByServiceType', [
        for (final s in ranked(byType, byType.length))
          if (s.value > 0) s,
      ]),
      DonutChartSpec('serviceKindSplit', [
        for (final kind in _kindLabelKeys.keys)
          if ((_kindSummary(services, kind)?.cost ?? 0) case final cost
              when cost > 0)
            (label: _kindLabelKeys[kind]!, value: cost),
      ]),
    ],
  );
}
