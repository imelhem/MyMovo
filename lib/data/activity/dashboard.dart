// Ports of legacy-rn/src/utils/dashboard-efficiency.ts, activity-spend.ts
// and the date-range half of record-filter.ts.
import '../../core/dates.dart';
import '../logs/fuel_logs.dart';
import 'activity.dart';

typedef EfficiencySample = ({
  int id,
  bool electric,
  num quantity,
  num distance,
  double value,
});

typedef EfficiencySummary = ({
  List<EfficiencySample> samples,
  EfficiencySample? latest,
  double? average,
});

class _MeterState {
  num? meter;
  num pending = 0;
}

/// Legacy `dashboardEfficiency`: consumption between meter readings, never
/// mixing vehicles or energy types. Liquid values are L/100km; electric
/// values are distance per kWh.
EfficiencySummary dashboardEfficiency(
  List<FuelLog> logs, {
  String unit = 'km',
  bool fullTankFuel = false,
}) {
  final samples = <EfficiencySample>[];
  final states = <String, _MeterState>{};
  final sorted = [...logs]
    ..sort((a, b) {
      var c = a.date.compareTo(b.date);
      if (c == 0) c = (a.time ?? '00:00').compareTo(b.time ?? '00:00');
      return c != 0 ? c : a.id.compareTo(b.id);
    });
  final miles = unit == 'mi' ? 1.609344 : 1;
  for (final log in sorted) {
    final electric = log.chargingKwh != null || log.fuelType == 'Electric';
    final num? quantity = electric ? log.chargingKwh : log.liters;
    final key =
        '${log.vehicleId}:${electric ? 'electric' : (log.fuelType ?? 'fuel')}';
    final state = states.putIfAbsent(key, _MeterState.new);
    final meter = log.odometer;
    // An unknown quantity breaks coverage instead of undercounting.
    if (quantity == null || !quantity.isFinite || quantity <= 0) {
      state
        ..meter = null
        ..pending = 0;
      continue;
    }
    if (state.meter != null) state.pending += quantity;
    if (meter == null || !meter.isFinite || meter < 0) continue;
    if (fullTankFuel && !electric && !log.fullTank) continue;
    final last = state.meter;
    if (last != null && meter > last && unit != 'hours') {
      final distance = meter - last;
      samples.add((
        id: log.id,
        electric: electric,
        quantity: state.pending,
        distance: distance,
        value: electric
            ? distance / state.pending
            : state.pending * 100 / (distance * miles),
      ));
    }
    state
      ..meter = meter
      ..pending = 0;
  }
  final latest = samples.lastOrNull;
  final comparable = samples.where((s) => s.electric == latest?.electric);
  final quantity = comparable.fold<num>(0, (s, e) => s + e.quantity);
  final distance = comparable.fold<num>(0, (s, e) => s + e.distance);
  return (
    samples: samples,
    latest: latest,
    average: quantity > 0 && distance > 0
        ? (latest?.electric ?? false)
              ? distance / quantity
              : quantity * 100 / (distance * miles)
        : null,
  );
}

/// Legacy `activitySpend`: fuel, expenses and services.
num activitySpend(Iterable<TimelineItem> items) => items.fold<num>(
  0,
  (sum, item) =>
      sum +
      switch (item) {
        FuelItem(:final log) => log.cost,
        ExpenseItemRow(:final expense) => expense.amount,
        ServiceItem(:final service) => service.totalCost,
        _ => 0,
      },
);

/// Legacy `RangeKey`.
enum RangeKey {
  all,
  today,
  week,
  currentMonth,
  prevMonth,
  last3,
  last6,
  lastYear,
  currentYear,
  custom,
}

String _two(int v) => v.toString().padLeft(2, '0');

/// Legacy `oneYearAgoISO`. JS `setFullYear(y - 1)` on 29 Feb gives 1 Mar.
String oneYearAgoIso([DateTime? now]) {
  final d = now ?? DateTime.now();
  return isoDate(DateTime(d.year - 1, d.month, d.day));
}

/// Legacy `rangeBounds`: inclusive local dates, or null for all time or an
/// incomplete custom range.
({String from, String to})? rangeBounds(
  RangeKey range,
  String customStart,
  String customEnd, [
  DateTime? now,
]) {
  final today = now ?? DateTime.now();
  final todayStr = isoDate(today);
  switch (range) {
    case RangeKey.all:
      return null;
    case RangeKey.today:
      return (from: todayStr, to: todayStr);
    case RangeKey.week:
      // Monday-based.
      final offset = (today.weekday - 1) % 7;
      return (
        from: isoDate(DateTime(today.year, today.month, today.day - offset)),
        to: todayStr,
      );
    case RangeKey.currentMonth:
      return (from: '${today.year}-${_two(today.month)}-01', to: todayStr);
    case RangeKey.prevMonth:
      final first = DateTime(today.year, today.month - 1);
      final prefix = '${first.year}-${_two(first.month)}';
      final lastDay = DateTime(first.year, first.month + 1, 0).day;
      return (from: '$prefix-01', to: '$prefix-${_two(lastDay)}');
    case RangeKey.last3:
    case RangeKey.last6:
      final back = range == RangeKey.last3 ? 90 : 180;
      return (
        from: isoDate(DateTime(today.year, today.month, today.day - back)),
        to: todayStr,
      );
    case RangeKey.lastYear:
      return (from: '${today.year - 1}-01-01', to: '${today.year - 1}-12-31');
    case RangeKey.currentYear:
      return (from: '${today.year}-01-01', to: todayStr);
    case RangeKey.custom:
      final iso = RegExp(r'^\d{4}-\d{2}-\d{2}$');
      final valid =
          iso.hasMatch(customStart) &&
          iso.hasMatch(customEnd) &&
          customStart.compareTo(customEnd) <= 0;
      return valid ? (from: customStart, to: customEnd) : null;
  }
}
