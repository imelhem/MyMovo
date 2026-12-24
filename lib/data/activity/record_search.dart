// Port of `matchesTimelineItem` from legacy-rn/src/utils/record-filter.ts.
// Legacy flattens the record object; each record's legacy fields are listed
// here explicitly, with the same skips: ids, `*Id`, createdAt, updatedAt,
// attachments, conversionVersion, fillUnitAtWrite, and booleans.
import 'package:unorm_dart/unorm_dart.dart' as unorm;

import '../../app/format.dart' show formatLocaleNumber, jsNumberString;
import 'activity.dart';

/// The translated labels and unit conversions the haystack includes.
class RecordSearchLabels {
  const RecordSearchLabels({
    required this.kind,
    required this.fuelType,
    required this.convertLiters,
    required this.pricePerFillUnit,
  });

  /// `t('maintenance:recordTypes.<kind>')`.
  final String Function(ActivityKind kind) kind;

  /// Legacy `fuelTypeLabel`.
  final String Function(String? fuelType) fuelType;
  final num Function(num liters) convertLiters;
  final num Function(num pricePerLiter) pricePerFillUnit;
}

final _marks = RegExp(r'\p{M}', unicode: true);
final _arabicIndic = RegExp('[\u0660-\u0669]');
final _persian = RegExp('[\u06F0-\u06F9]');

/// Legacy `normalizeSearch`.
String normalizeSearch(String text) => unorm
    .nfkd(text)
    .replaceAll(_marks, '')
    .toLowerCase()
    .replaceAllMapped(_arabicIndic, (m) => '${m[0]!.codeUnitAt(0) - 0x660}')
    .replaceAllMapped(_persian, (m) => '${m[0]!.codeUnitAt(0) - 0x6F0}');

/// Legacy `searchableValues` for one leaf value.
List<String> _values(Object? value) => switch (value) {
  null => const [],
  String s => [s],
  num n => [
    jsNumberString(n),
    n.isFinite ? n.toStringAsFixed(2) : jsNumberString(n),
    formatLocaleNumber(n, 'en', maxFraction: 12),
  ],
  Iterable<Object?> list => [for (final v in list) ..._values(v)],
  _ => const [],
};

/// The record's legacy fields, minus the skipped keys.
List<Object?> _fields(TimelineItem item) => switch (item) {
  FuelItem(:final log) => [
    log.date,
    log.time,
    log.odometer,
    log.fuelType,
    log.liters,
    log.cost,
    log.pricePerLiter,
    log.station,
    log.notes,
    log.chargingKwh,
    log.chargingSpeedKw,
    log.chargingDurationMin,
    log.chargingType?.stored,
    log.chargingStation,
    log.chargingNetwork,
    log.chargingCostPerKwh,
    log.chargingLocation?.name,
    log.batteryCapacityKwh,
  ],
  ExpenseItemRow(:final expense) => [
    expense.date,
    expense.time,
    expense.title,
    expense.category,
    expense.categories,
    for (final i in expense.items) [i.category, i.amount],
    expense.description,
    expense.amount,
    expense.discount,
    expense.odometer,
    expense.paymentMethod,
    expense.notes,
  ],
  ServiceItem(:final service) => [
    service.date,
    service.time,
    service.title,
    service.type.name,
    service.serviceType,
    service.serviceTypes,
    for (final i in service.items) [i.serviceType, i.amount],
    service.description,
    service.cost,
    service.partsCost,
    service.laborCost,
    service.totalCost,
    service.discount,
    service.odometer,
    service.paymentMethod,
    service.notes,
  ],
  ReminderItem(:final reminder) => [
    reminder.title,
    reminder.description,
    reminder.kind,
    reminder.category,
    reminder.dueDate,
    reminder.time,
    reminder.dueOdometer,
    reminder.frequencyType,
    reminder.frequencyValue,
    reminder.periodUnit,
    reminder.periodValue,
    reminder.repeatCount,
    reminder.completedCount,
    reminder.status,
    reminder.lastCompletedAt,
  ],
  ReadingItem(:final reading) => [
    reading.date,
    reading.time,
    reading.odometer,
    reading.notes,
  ],
  RouteItem(:final route) => [
    route.routeType.name,
    route.startDate,
    route.startTime,
    route.startOdometer,
    route.endDate,
    route.endTime,
    route.endOdometer,
    route.distance,
    route.total,
    route.cargoType,
    route.contractor,
    route.unit,
    route.amount,
    route.weight,
    route.volume,
    route.freightValue,
    route.installments,
    route.income,
    route.driverPay,
    route.reason,
    route.notes,
  ],
  ChecklistItem(:final run) => [
    run.templateName,
    run.date,
    run.time,
    run.notes,
    for (final i in run.items) [i.label, i.position],
  ],
  IncomeItem(:final income) => [
    income.date,
    income.time,
    income.source,
    income.description,
    income.amount,
    income.odometer,
    income.paymentMethod,
    income.notes,
  ],
};

String _haystack(TimelineItem item, RecordSearchLabels labels) {
  final parts = [
    ..._values(_fields(item)),
    item.kind.name,
    labels.kind(item.kind),
    item.searchText,
  ];
  if (item case FuelItem(:final log)) {
    parts
      ..add(labels.fuelType(log.fuelType))
      ..addAll(_values(labels.convertLiters(log.liters)))
      ..addAll(
        _values(
          log.pricePerLiter == null
              ? null
              : labels.pricePerFillUnit(log.pricePerLiter!),
        ),
      );
  }
  return normalizeSearch(parts.join(' '));
}

/// Legacy `matchesTimelineItem`: every word of [query] appears somewhere in
/// the record.
bool matchesTimelineItem(
  TimelineItem item,
  String query,
  RecordSearchLabels labels,
) {
  final words = normalizeSearch(query.trim())
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .toList();
  if (words.isEmpty) return true;
  final haystack = _haystack(item, labels);
  return words.every(haystack.contains);
}
