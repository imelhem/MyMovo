// Port of legacy-rn/src/db/maintenanceScheduleEngine.ts: pure "whichever
// comes first" evaluation. `today` and `odometer` are always passed in.
import '../../core/dates.dart';
import 'schedules.dart';

enum ScheduleStatus {
  normal('normal'),
  dueSoon('due_soon'),
  overdue('overdue');

  const ScheduleStatus(this.stored);
  final String stored;

  static ScheduleStatus parse(String? v) => switch (v) {
    'due_soon' => dueSoon,
    'overdue' => overdue,
    _ => normal,
  };
}

const dueSoonDays = 30;
const dueSoonDistanceRatio = 0.05;
const dueSoonDistanceFloor = 500;
const daysPerScheduleYear = 365;

enum ScheduleTrigger { distance, date, hybrid, none }

bool _positive(num? v) => v != null && v > 0;

ScheduleTrigger scheduleTrigger(num? distanceInterval, num? timeIntervalDays) {
  final d = _positive(distanceInterval);
  final t = _positive(timeIntervalDays);
  if (d && t) return ScheduleTrigger.hybrid;
  if (d) return ScheduleTrigger.distance;
  if (t) return ScheduleTrigger.date;
  return ScheduleTrigger.none;
}

/// ISO date shifted by whole days (UTC arithmetic); unparseable → unchanged.
String addDays(String iso, num days) {
  final base = utcDateMs(iso);
  if (base == null) return iso;
  final d = DateTime.fromMillisecondsSinceEpoch(
    base + (days * 86400000).toInt(),
    isUtc: true,
  );
  return isoDate(d);
}

/// Whole days from `from` to `to`; null if either is unparseable.
int? daysBetween(String from, String to) {
  final a = utcDateMs(from);
  final b = utcDateMs(to);
  if (a == null || b == null) return null;
  return jsRound((b - a) / 86400000);
}

typedef NextDue = ({num? nextDueDistance, String? nextDueDate});

NextDue computeNextDue({
  required num? distanceInterval,
  required num? timeIntervalDays,
  required num? lastDistance,
  required String? lastServiceDate,
  required num fallbackOdometer,
  required String fallbackToday,
}) {
  final base = lastDistance ?? (fallbackOdometer < 0 ? 0 : fallbackOdometer);
  return (
    nextDueDistance: _positive(distanceInterval)
        ? jsRound(base + distanceInterval!)
        : null,
    nextDueDate: _positive(timeIntervalDays)
        ? addDays(lastServiceDate ?? fallbackToday, timeIntervalDays!)
        : null,
  );
}

ScheduleStatus effectiveScheduleStatus({
  required num? distanceInterval,
  required num? timeIntervalDays,
  required num? nextDueDistance,
  required String? nextDueDate,
  required num odometer,
  required String today,
}) {
  if (scheduleTrigger(distanceInterval, timeIntervalDays) ==
      ScheduleTrigger.none) {
    return ScheduleStatus.normal;
  }
  final dueDistance = nextDueDistance != null && _positive(distanceInterval)
      ? nextDueDistance - odometer
      : null;
  final dueDays = nextDueDate != null ? daysBetween(today, nextDueDate) : null;
  if ((dueDistance != null && dueDistance < 0) ||
      (dueDays != null && dueDays < 0)) {
    return ScheduleStatus.overdue;
  }
  final window = [
    dueSoonDistanceFloor,
    (distanceInterval ?? 0) * dueSoonDistanceRatio,
  ].reduce((a, b) => a > b ? a : b);
  if ((dueDistance != null && dueDistance <= window) ||
      (dueDays != null && dueDays <= dueSoonDays)) {
    return ScheduleStatus.dueSoon;
  }
  return ScheduleStatus.normal;
}

/// The smaller runway of the two clocks; null when neither applies.
int? daysUntilDue({
  required num? distanceInterval,
  required num? nextDueDistance,
  required String? nextDueDate,
  required num? lastDistance,
  required String? lastServiceDate,
  required num odometer,
  required String today,
}) {
  final candidates = <int>[];
  if (nextDueDistance != null && _positive(distanceInterval)) {
    final km = nextDueDistance - odometer;
    if (km <= 0) {
      candidates.add(0);
    } else {
      final perDay = estimateKmPerDay(lastDistance, lastServiceDate, today);
      if (perDay != null && perDay > 0) candidates.add((km / perDay).floor());
    }
  }
  if (nextDueDate != null) {
    final days = daysBetween(today, nextDueDate);
    if (days != null) candidates.add(days < 0 ? 0 : days);
  }
  return candidates.isEmpty ? null : candidates.reduce((a, b) => a < b ? a : b);
}

double? estimateKmPerDay(
  num? lastDistance,
  String? lastServiceDate,
  String today,
) {
  if (lastDistance == null ||
      lastServiceDate == null ||
      lastServiceDate.isEmpty ||
      lastDistance <= 0) {
    return null;
  }
  final elapsed = daysBetween(lastServiceDate, today);
  if (elapsed == null || elapsed <= 0) return null;
  return lastDistance / elapsed;
}

typedef ScheduleTemplate = ({
  String key,
  String name,
  String category,
  int? distanceKm,
  int? days,
});

const scheduleTemplates = <ScheduleTemplate>[
  (
    key: 'oil_change',
    name: 'Oil Change',
    category: 'Engine',
    distanceKm: 10000,
    days: 180,
  ),
  (
    key: 'air_filter',
    name: 'Air Filter',
    category: 'Engine',
    distanceKm: 15000,
    days: null,
  ),
  (
    key: 'fuel_filter',
    name: 'Fuel Filter',
    category: 'Engine',
    distanceKm: 20000,
    days: null,
  ),
  (
    key: 'cabin_filter',
    name: 'Cabin Filter',
    category: 'Cabin',
    distanceKm: 15000,
    days: null,
  ),
  (
    key: 'brake_pads',
    name: 'Brake Pads',
    category: 'Brakes',
    distanceKm: 30000,
    days: null,
  ),
  (
    key: 'brake_fluid',
    name: 'Brake Fluid',
    category: 'Brakes',
    distanceKm: null,
    days: 730,
  ),
  (
    key: 'coolant',
    name: 'Coolant',
    category: 'Cooling',
    distanceKm: null,
    days: 730,
  ),
  (
    key: 'transmission_oil',
    name: 'Transmission Oil',
    category: 'Drivetrain',
    distanceKm: 60000,
    days: null,
  ),
  (
    key: 'timing_belt',
    name: 'Timing Belt',
    category: 'Engine',
    distanceKm: 100000,
    days: null,
  ),
  (
    key: 'spark_plugs',
    name: 'Spark Plugs',
    category: 'Engine',
    distanceKm: 50000,
    days: null,
  ),
  (
    key: 'battery',
    name: 'Battery',
    category: 'Electrical',
    distanceKm: null,
    days: 1095,
  ),
  (
    key: 'tire_rotation',
    name: 'Tire Rotation',
    category: 'Tires',
    distanceKm: 10000,
    days: 182,
  ),
  (
    key: 'tire_replacement',
    name: 'Tire Replacement',
    category: 'Tires',
    distanceKm: 40000,
    days: null,
  ),
  (
    key: 'custom',
    name: 'Custom',
    category: 'Other',
    distanceKm: null,
    days: null,
  ),
];

ScheduleTemplate? scheduleTemplate(String key) {
  for (final t in scheduleTemplates) {
    if (t.key == key) return t;
  }
  return null;
}

int? averageInterval(Iterable<num?> values) {
  final usable = [
    for (final v in values)
      if (v != null && v.isFinite && v > 0) v,
  ];
  if (usable.isEmpty) return null;
  return jsRound(usable.reduce((a, b) => a + b) / usable.length);
}

/// A stored schedule with its derived next-due, status and runway.
/// `nextDue*` are recomputed from the last-service anchor, not the row.
class EvaluatedSchedule {
  const EvaluatedSchedule.raw(
    this.schedule, {
    required this.nextDueDistance,
    required this.nextDueDate,
    required this.effectiveStatus,
    required this.daysUntil,
  });

  /// Legacy `evaluateSchedule`.
  factory EvaluatedSchedule(
    MaintenanceSchedule schedule,
    num odometer,
    String today,
  ) {
    final next = computeNextDue(
      distanceInterval: schedule.distanceInterval,
      timeIntervalDays: schedule.timeIntervalDays,
      lastDistance: schedule.lastDistance,
      lastServiceDate: schedule.lastServiceDate,
      fallbackOdometer: odometer,
      fallbackToday: today,
    );
    return EvaluatedSchedule.raw(
      schedule,
      nextDueDistance: next.nextDueDistance,
      nextDueDate: next.nextDueDate,
      effectiveStatus: effectiveScheduleStatus(
        distanceInterval: schedule.distanceInterval,
        timeIntervalDays: schedule.timeIntervalDays,
        nextDueDistance: next.nextDueDistance,
        nextDueDate: next.nextDueDate,
        odometer: odometer,
        today: today,
      ),
      daysUntil: daysUntilDue(
        distanceInterval: schedule.distanceInterval,
        nextDueDistance: next.nextDueDistance,
        nextDueDate: next.nextDueDate,
        lastDistance: schedule.lastDistance,
        lastServiceDate: schedule.lastServiceDate,
        odometer: odometer,
        today: today,
      ),
    );
  }

  final MaintenanceSchedule schedule;
  final num? nextDueDistance;
  final String? nextDueDate;
  final ScheduleStatus effectiveStatus;
  final int? daysUntil;

  int get id => schedule.id;
  int get vehicleId => schedule.vehicleId;
  String get name => schedule.name;
  String get category => schedule.category;
  String? get notes => schedule.notes;
  String? get lastServiceDate => schedule.lastServiceDate;
}
