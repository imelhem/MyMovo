// Port of legacy-rn/src/reports/series.ts: shared pure helpers for the
// report modules. Distance and rate metrics are always produced per unit
// group, never blended.
import 'types.dart';

// ------------------------------------------------------------------ scope

/// The vehicle ids a scope covers.
List<int> scopedVehicleIds(ReportDataset dataset) => dataset.scope.isAll
    ? [for (final v in dataset.vehicles) v.id]
    : [dataset.scope.vehicleId!];

/// The measurement unit of a vehicle, or null if it is not in the dataset.
OdometerUnit? unitOf(ReportDataset dataset, int vehicleId) =>
    dataset.vehicles.where((v) => v.id == vehicleId).firstOrNull?.odometerUnit;

typedef UnitGroup = ({OdometerUnit unit, List<int> vehicleIds});

/// The scoped vehicles grouped by unit, in km, mi, hours order; only units
/// present in scope.
List<UnitGroup> unitGroups(ReportDataset dataset) {
  final byUnit = <OdometerUnit, List<int>>{};
  for (final id in scopedVehicleIds(dataset)) {
    final unit = unitOf(dataset, id);
    if (unit == null) continue;
    (byUnit[unit] ??= []).add(id);
  }
  return [
    for (final unit in OdometerUnit.values)
      if (byUnit[unit] case final ids?) (unit: unit, vehicleIds: ids),
  ];
}

/// A per-unit breakdown from a per-unit calculator. With [singleUnit] and one
/// group the result is a plain value without `byUnit`.
({double? value, List<UnitBreakdown>? byUnit}) breakdown(
  List<UnitGroup> groups,
  double? Function(OdometerUnit unit, List<int> vehicleIds) calculate, {
  required bool singleUnit,
}) {
  final computed = [
    for (final g in groups)
      UnitBreakdown(
        unit: g.unit,
        vehicleCount: g.vehicleIds.length,
        value: calculate(g.unit, g.vehicleIds),
      ),
  ];
  if (singleUnit && computed.length == 1) {
    return (value: computed.single.value, byUnit: null);
  }
  if (computed.length != 1) return (value: null, byUnit: computed);
  return (value: computed.single.value, byUnit: computed);
}

// ----------------------------------------------------------------- months

/// `YYYY-MM` for an ISO date string.
String monthKey(String iso) => iso.substring(0, 7);

String _two(int v) => v.toString().padLeft(2, '0');

/// Every `YYYY-MM` bucket a report renders, in order. A bounded range is
/// padded with empty months; an unbounded one spans the observed dates.
/// At most the last [cap] months.
List<String> monthBuckets(
  DateBounds? bounds,
  Iterable<String?> observed, [
  int cap = 24,
]) {
  final keys = <String>{};
  void push(String? iso) {
    if (iso == null || iso.length < 7) return;
    keys.add(monthKey(iso));
  }

  if (bounds != null) {
    var year = int.parse(bounds.from.substring(0, 4));
    var month = int.parse(bounds.from.substring(5, 7));
    final endYear = int.parse(bounds.to.substring(0, 4));
    final endMonth = int.parse(bounds.to.substring(5, 7));
    while (year < endYear || (year == endYear && month <= endMonth)) {
      push('$year-${_two(month)}-01');
      month += 1;
      if (month > 12) {
        month = 1;
        year += 1;
      }
    }
  } else {
    observed.forEach(push);
  }
  final sorted = keys.toList()..sort();
  return sorted.sublist(sorted.length > cap ? sorted.length - cap : 0);
}

// ------------------------------------------------------------- predicates

/// Inclusive ISO date containment.
bool inRange(String? iso, DateBounds? bounds) {
  if (bounds == null) return true;
  if (iso == null || iso.length < 10) return false;
  final day = iso.substring(0, 10);
  return day.compareTo(bounds.from) >= 0 && day.compareTo(bounds.to) <= 0;
}

/// True when any of [values] is a date inside [bounds].
bool inRangeCoalesce(Iterable<String?> values, DateBounds? bounds) {
  if (bounds == null) return true;
  for (final value in values) {
    if (value != null && value.length >= 10) {
      final day = value.substring(0, 10);
      if (day.compareTo(bounds.from) >= 0 && day.compareTo(bounds.to) <= 0) {
        return true;
      }
    }
  }
  return false;
}

// ----------------------------------------------------------------- totals

double sum(Iterable<num> values) =>
    values.fold(0.0, (total, value) => total + value);

/// Sum that ignores null and non-finite values.
double sumDefined(Iterable<num?> values) => sum([
  for (final v in values)
    if (v != null && v.isFinite) v,
]);

/// Groups records into label → total, skipping blank labels. Insertion
/// order is first appearance, as JS `Map`.
Map<String, double> groupTotals<T>(
  Iterable<T> records,
  String? Function(T record) label,
  num Function(T record) value,
) {
  final totals = <String, double>{};
  for (final record in records) {
    final key = label(record);
    if (key == null || key.trim().isEmpty) continue;
    totals[key] = (totals[key] ?? 0) + value(record);
  }
  return totals;
}

/// Descending by total, ties by label.
///
/// Legacy broke ties with `localeCompare`; this uses code-unit order, which
/// agrees for the ASCII labels reports group by.
List<Slice> ranked(Map<String, double> totals, [int limit = 6]) {
  final entries = stableSorted(totals.entries, (a, b) {
    final byValue = b.value.compareTo(a.value);
    return byValue != 0 ? byValue : a.key.compareTo(b.key);
  });
  return [for (final e in entries.take(limit)) (label: e.key, value: e.value)];
}

/// Mean of the finite values, or null when there are none.
double? mean(Iterable<num> values) {
  final usable = [
    for (final v in values)
      if (v.isFinite) v,
  ];
  return usable.isEmpty ? null : sum(usable) / usable.length;
}

/// Division that yields null instead of Infinity or NaN.
double? divide(num numerator, num denominator) {
  if (!numerator.isFinite || !denominator.isFinite || denominator == 0) {
    return null;
  }
  final result = numerator / denominator;
  return result.isFinite ? result : null;
}

/// Whole days from [from] to [to] (UTC calendar days).
int? daysBetween(String? from, String? to) {
  if (from == null || to == null || from.length < 10 || to.length < 10) {
    return null;
  }
  final a = DateTime.tryParse('${from.substring(0, 10)}T00:00:00Z');
  final b = DateTime.tryParse('${to.substring(0, 10)}T00:00:00Z');
  if (a == null || b == null) return null;
  return (b.difference(a).inMilliseconds / 86400000).round();
}

/// Inclusive day count of a bounded range.
int? rangeDayCount(DateBounds? bounds) {
  if (bounds == null) return null;
  final days = daysBetween(bounds.from, bounds.to);
  return days == null ? null : days + 1;
}

/// Forward distances between consecutive odometer values.
List<double> consecutiveDistances(List<num> values) => [
  for (var i = 1; i < values.length; i++)
    if (values[i] - values[i - 1] > 0) (values[i] - values[i - 1]).toDouble(),
];

/// A stable sort, as JS `Array.prototype.sort` (Dart's `List.sort` is not
/// guaranteed stable): equal elements keep their input order.
List<T> stableSorted<T>(Iterable<T> items, int Function(T a, T b) compare) {
  final indexed = items.indexed.toList()
    ..sort((a, b) {
      final c = compare(a.$2, b.$2);
      return c != 0 ? c : a.$1 - b.$1;
    });
  return [for (final e in indexed) e.$2];
}

/// Ascending by ISO date, ties by id.
List<T> byDateAsc<T>(
  Iterable<T> records,
  String Function(T) date,
  int Function(T) id,
) => stableSorted(records, (a, b) {
  final c = date(a).compareTo(date(b));
  return c != 0 ? c : id(a) - id(b);
});

String scopeLabel(VehicleScope scope) =>
    scope.isAll ? 'all' : '${scope.vehicleId}';

// --------------------------------------------------------------- odometer
// Shared by the General and Expense reports (legacy repeated it in each).

double? _totalOrNullS(List<num> values) => values.isEmpty ? null : sum(values);

/// Every odometer reading in the dataset, ordered by date, then source
/// (reading, fuel, expense, service), then id.
typedef OdometerSample = ({
  int vehicleId,
  String date,
  int rank,
  int id,
  num value,
});

List<OdometerSample> odometerSamples(ReportDataset d) {
  final samples = <OdometerSample>[];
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

Map<int, List<double>> distancesByVehicle(ReportDataset d) {
  final perVehicle = <int, List<OdometerSample>>{};
  for (final s in odometerSamples(d)) {
    (perVehicle[s.vehicleId] ??= []).add(s);
  }
  return {
    for (final e in perVehicle.entries)
      e.key: consecutiveDistances([
        for (final s in byDateAsc(e.value, (s) => s.date, (s) => s.id)) s.value,
      ]),
  };
}

double? groupDistance(Map<int, List<double>> distances, List<int> ids) =>
    _totalOrNullS([for (final id in ids) ...?distances[id]]);
