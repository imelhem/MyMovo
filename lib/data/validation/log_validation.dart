// Port of legacy-rn/src/utils/log-validation.ts: plausibility checks run
// before a log is saved. Values are in database units.

enum LogKind {
  fuel,
  expense,
  service,
  reminder,
  reading,
  route,
  checklist,
  income,
}

enum IssueSeverity { error, warning }

const _unset = Object();

class LogDraft {
  const LogDraft({
    required this.kind,
    required this.vehicleId,
    required this.date,
    this.meterUnit,
    this.numericValues = const {},
    this.id,
    this.time,
    this.category,
    this.amount,
    this.quantity,
    this.unitPrice,
    this.odometer,
    this.startOdometer,
    this.distance,
    this.capacity,
    this.endDate,
    this.endTime,
  });

  final LogKind kind;
  final int vehicleId;
  final String? meterUnit;
  final Map<String, num?> numericValues;
  final int? id;
  final String date;
  final String? time;
  final String? category;
  final num? amount;
  final num? quantity;
  final num? unitPrice;
  final num? odometer;
  final num? startOdometer;
  final num? distance;
  final num? capacity;
  final String? endDate;
  final String? endTime;

  /// The legacy object spread: a passed field replaces, null included.
  LogDraft copyWith({
    LogKind? kind,
    int? vehicleId,
    String? date,
    Object? meterUnit = _unset,
    Object? id = _unset,
    Object? time = _unset,
    Object? category = _unset,
    Object? amount = _unset,
    Object? quantity = _unset,
    Object? unitPrice = _unset,
    Object? odometer = _unset,
    Object? startOdometer = _unset,
    Object? distance = _unset,
    Object? capacity = _unset,
    Object? endDate = _unset,
    Object? endTime = _unset,
  }) {
    T pick<T>(Object? v, T current) => identical(v, _unset) ? current : v as T;
    return LogDraft(
      kind: kind ?? this.kind,
      vehicleId: vehicleId ?? this.vehicleId,
      date: date ?? this.date,
      numericValues: numericValues,
      meterUnit: pick(meterUnit, this.meterUnit),
      id: pick(id, this.id),
      time: pick(time, this.time),
      category: pick(category, this.category),
      amount: pick(amount, this.amount),
      quantity: pick(quantity, this.quantity),
      unitPrice: pick(unitPrice, this.unitPrice),
      odometer: pick(odometer, this.odometer),
      startOdometer: pick(startOdometer, this.startOdometer),
      distance: pick(distance, this.distance),
      capacity: pick(capacity, this.capacity),
      endDate: pick(endDate, this.endDate),
      endTime: pick(endTime, this.endTime),
    );
  }

  /// `JSON.stringify(draft)`: unset (null) fields are left out, as legacy
  /// left out `undefined` ones; NaN and infinities become null, as in JS.
  Map<String, Object?> toJson() {
    Object? n(num? v) => v == null || v.isFinite ? v : null;
    return {
      'kind': kind.name,
      'vehicleId': vehicleId,
      'id': ?id,
      'date': date,
      'time': ?time,
      'category': ?category,
      if (numericValues.isNotEmpty)
        'numericValues': {
          for (final e in numericValues.entries) e.key: n(e.value),
        },
      if (amount != null) 'amount': n(amount),
      if (quantity != null) 'quantity': n(quantity),
      if (unitPrice != null) 'unitPrice': n(unitPrice),
      if (odometer != null) 'odometer': n(odometer),
      if (startOdometer != null) 'startOdometer': n(startOdometer),
      if (distance != null) 'distance': n(distance),
      if (capacity != null) 'capacity': n(capacity),
      'endDate': ?endDate,
      'endTime': ?endTime,
      'meterUnit': ?meterUnit,
    };
  }

  num? field(String name) => switch (name) {
    'amount' => amount,
    'quantity' => quantity,
    'unitPrice' => unitPrice,
    'odometer' => odometer,
    'startOdometer' => startOdometer,
    'distance' => distance,
    'capacity' => capacity,
    _ => null,
  };
}

class LogIssue {
  const LogIssue(this.code, this.field, this.severity, [this.values]);
  final String code;
  final String field;
  final IssueSeverity severity;
  final Map<String, Object>? values;

  Map<String, Object?> toJson() => {
    'code': code,
    'field': field,
    'severity': severity.name,
    'values': ?values,
  };

  @override
  String toString() => 'LogIssue($code, $field, ${severity.name}, $values)';
}

String _normalized(String? value) => (value ?? '').trim().toLowerCase();

bool _same(num? a, num? b) =>
    a == null ? b == null : b != null && (a - b).abs() < 0.001;

bool _finite(num v) => v.isFinite;

/// Legacy `median` (the sorted middle, or the mean of the two middles).
num median(List<num> values) {
  final sorted = [...values]..sort();
  final middle = sorted.length ~/ 2;
  return sorted.length.isOdd
      ? sorted[middle]
      : (sorted[middle - 1] + sorted[middle]) / 2;
}

/// JS `Array.prototype.sort` is stable; Dart's `List.sort` is not.
List<T> _stableSorted<T>(Iterable<T> items, int Function(T, T) compare) {
  final indexed = items.indexed.toList()
    ..sort((a, b) {
      final c = compare(a.$2, b.$2);
      return c != 0 ? c : a.$1 - b.$1;
    });
  return [for (final (_, item) in indexed) item];
}

String _timestamp(LogDraft row) =>
    '${row.endDate ?? row.date} ${row.endTime ?? row.time ?? '00:00'}';

/// `Date.parse('<date>T12:00:00Z')` in days, or NaN when unparseable.
double _utcNoonDays(String date) {
  final parsed = DateTime.tryParse('${date}T12:00:00Z');
  return parsed == null ? double.nan : parsed.millisecondsSinceEpoch / 86400000;
}

/// Legacy `checkLog`. [today] is an ISO date.
List<LogIssue> checkLog(LogDraft draft, List<LogDraft> history, String today) {
  final issues = <LogIssue>[];
  void add(
    String code,
    String field, [
    IssueSeverity severity = IssueSeverity.warning,
    Map<String, Object>? values,
  ]) => issues.add(LogIssue(code, field, severity, values));

  if ((draft.kind == LogKind.service || draft.kind == LogKind.expense) &&
      draft.amount == 0) {
    add('zeroCost', 'amount');
  }
  for (final field in const [
    'amount',
    'quantity',
    'unitPrice',
    'odometer',
    'startOdometer',
    'distance',
    'capacity',
  ]) {
    final value = draft.field(field);
    if (value != null &&
        (!_finite(value) ||
            value < 0 ||
            (const ['quantity', 'unitPrice', 'capacity'].contains(field) &&
                value == 0))) {
      add('invalidNumber', field, IssueSeverity.error);
    }
  }
  for (final MapEntry(:key, :value) in draft.numericValues.entries) {
    if (value != null && (!_finite(value) || value < 0)) {
      add('invalidNumber', key, IssueSeverity.error);
    }
  }
  if (draft.kind == LogKind.route &&
      draft.startOdometer != null &&
      draft.odometer != null &&
      draft.odometer! <= draft.startOdometer!) {
    add('endBeforeStart', 'odometer', IssueSeverity.error);
  }
  // Future dates are expected for reminders.
  if (draft.kind != LogKind.reminder &&
      (draft.date.compareTo(today) > 0 ||
          (draft.endDate ?? '').compareTo(today) > 0)) {
    add('futureDate', 'date');
  }
  final others = history
      .where(
        (row) =>
            row.vehicleId == draft.vehicleId &&
            !(row.kind == draft.kind && draft.id != null && row.id == draft.id),
      )
      .toList();
  final comparable = others
      .where(
        (row) =>
            row.kind == draft.kind &&
            _normalized(row.category) == _normalized(draft.category),
      )
      .toList();
  final draftAt = _timestamp(draft);
  final recent = _stableSorted(
    comparable.where((row) => _timestamp(row).compareTo(draftAt) <= 0),
    (a, b) => _timestamp(b).compareTo(_timestamp(a)),
  ).take(10).toList();
  for (final field in const ['amount', 'quantity', 'unitPrice', 'distance']) {
    final values = [
      for (final row in recent)
        if (row.field(field) case final v? when _finite(v) && v > 0) v,
    ];
    final value = draft.field(field);
    if (value == null || value <= 0 || values.length < 5) continue;
    final usual = median(values);
    if (value > usual * 2 || value < usual / 2) {
      add('unusualValue', field, IssueSeverity.warning, {
        'value': value,
        'usual': usual,
        'count': values.length,
      });
    }
  }
  if (comparable.any(
    (row) =>
        row.date == draft.date &&
        _same(row.amount, draft.amount) &&
        _same(row.quantity, draft.quantity) &&
        _same(row.odometer, draft.odometer) &&
        _same(row.distance, draft.distance),
  )) {
    add('duplicate', 'record');
  }
  if (draft.quantity != null &&
      draft.capacity != null &&
      draft.quantity! > draft.capacity!) {
    add('capacity', 'quantity', IssueSeverity.warning, {
      'value': draft.quantity!,
      'capacity': draft.capacity!,
    });
  }
  final odometer = draft.odometer;
  if (odometer != null && _finite(odometer) && draft.kind != LogKind.reminder) {
    final readings = others
        .where((row) => row.kind != LogKind.reminder && row.odometer != null)
        .toList();
    final previous = _stableSorted(
      readings.where((row) => _timestamp(row).compareTo(draftAt) < 0),
      (a, b) => _timestamp(b).compareTo(_timestamp(a)),
    ).firstOrNull;
    final next = _stableSorted(
      readings.where((row) => _timestamp(row).compareTo(draftAt) > 0),
      (a, b) => _timestamp(a).compareTo(_timestamp(b)),
    ).firstOrNull;
    if ((previous?.odometer != null && odometer < previous!.odometer!) ||
        (next?.odometer != null && odometer > next!.odometer!)) {
      add('odometerOrder', 'odometer');
    }
    if (previous?.odometer case final before?) {
      final gap =
          _utcNoonDays(draft.endDate ?? draft.date) -
          _utcNoonDays(previous!.endDate ?? previous.date);
      // Math.max(1, NaN) is NaN in JS, and NaN never exceeds a limit.
      final days = gap.isNaN ? double.nan : (gap < 1 ? 1.0 : gap);
      final limit = draft.meterUnit == 'hours'
          ? 24
          : draft.meterUnit == 'mi'
          ? 950
          : 1500;
      // Broad warning only: unusual work patterns can be explicitly accepted.
      if ((odometer - before) / days > limit) {
        add('largeMileage', 'odometer', IssueSeverity.warning, {
          'limit': limit,
        });
      }
    }
  }
  if (draft.kind == LogKind.route &&
      draft.distance != null &&
      (draft.endDate ?? '').isNotEmpty &&
      (draft.time ?? '').isNotEmpty &&
      (draft.endTime ?? '').isNotEmpty) {
    // `Date.parse` without a zone reads local time, as DateTime.tryParse does.
    final end = DateTime.tryParse('${draft.endDate}T${draft.endTime}');
    final start = DateTime.tryParse('${draft.date}T${draft.time}');
    if (end != null && start != null) {
      final hours = end.difference(start).inMilliseconds / 3600000;
      final limit = draft.meterUnit == 'mi' ? 112 : 180;
      if (draft.meterUnit != 'hours' &&
          hours > 0 &&
          draft.distance! / hours > limit) {
        add('tripSpeed', 'distance', IssueSeverity.warning, {'limit': limit});
      }
    }
  }
  return issues;
}
