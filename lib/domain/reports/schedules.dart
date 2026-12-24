// Port of legacy-rn/src/reports/schedules.ts: what maintenance is due, and
// how often. Schedules are standing plans, so the period never filters them,
// and the derived status is read, never the cached `status` column. The
// average interval is per unit group (a schedule takes its vehicle's unit).
import '../../data/schedules/schedule_engine.dart';
import 'series.dart';
import 'types.dart';

ReportResult buildScheduleReport(ReportDataset dataset) {
  final schedules = dataset.schedules;
  final upcoming = schedules
      .where(
        (s) =>
            s.effectiveStatus == ScheduleStatus.dueSoon ||
            s.effectiveStatus == ScheduleStatus.overdue,
      )
      .length;
  final overdue = schedules
      .where((s) => s.effectiveStatus == ScheduleStatus.overdue)
      .length;
  final interval = breakdown(unitGroups(dataset), (_, vehicleIds) {
    final ids = vehicleIds.toSet();
    return averageInterval([
      for (final s in schedules)
        if (ids.contains(s.vehicleId)) s.schedule.distanceInterval,
    ])?.toDouble();
  }, singleUnit: !dataset.scope.isAll);
  return ReportResult(
    widgets: [
      ReportWidget(
        key: 'upcomingServices',
        kind: MetricKind.count,
        value: upcoming.toDouble(),
      ),
      ReportWidget(
        key: 'overdueServices',
        kind: MetricKind.count,
        value: overdue.toDouble(),
      ),
      ReportWidget(
        key: 'averageMaintenanceInterval',
        kind: MetricKind.distance,
        value: interval.value,
        byUnit: interval.byUnit,
      ),
    ],
    // No honest chart exists for a list of plans (legacy).
    charts: const [],
  );
}
