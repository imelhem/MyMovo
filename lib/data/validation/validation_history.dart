// Ports of legacy-rn/src/db/logValidation.ts and logValidationQueries.ts:
// the saved records a draft is checked against.
import '../activity/activity.dart';
import '../db/database.dart' show AppDatabase;
import '../sql.dart';
import 'log_validation.dart';

String _categories(List<String> values) =>
    ([for (final v in values) v.trim().toLowerCase()]..sort()).join('|');

/// Legacy `loadValidationHistory`. Fuel, expense and service drafts use the
/// bounded queries; everything else maps the activity timeline.
Future<List<LogDraft>> loadValidationHistory(
  AppDatabase db,
  int vehicleId, [
  LogDraft? draft,
]) async {
  if (draft != null && _comparable.containsKey(draft.kind)) {
    return loadLogValidationContext(db, draft);
  }
  return [
    for (final item in await ActivityRepository(db).load(vehicleId))
      switch (item) {
        FuelItem(:final log) => LogDraft(
          kind: LogKind.fuel,
          vehicleId: vehicleId,
          id: log.id,
          date: log.date,
          time: log.time,
          category: log.fuelType ?? '',
          amount: log.cost,
          quantity: log.chargingKwh ?? log.liters,
          unitPrice: log.chargingKwh != null
              ? (log.chargingKwh != 0 ? log.cost / log.chargingKwh! : null)
              : log.pricePerLiter,
          odometer: log.odometer,
        ),
        ExpenseItemRow(:final expense) => LogDraft(
          kind: LogKind.expense,
          vehicleId: vehicleId,
          id: expense.id,
          date: expense.date,
          time: expense.time,
          category: _categories(
            expense.categories.isNotEmpty
                ? expense.categories
                : [expense.category],
          ),
          amount: expense.amount,
          odometer: expense.odometer,
        ),
        ServiceItem(:final service) => LogDraft(
          kind: LogKind.service,
          vehicleId: vehicleId,
          id: service.id,
          date: service.date,
          time: service.time,
          category: _categories(
            service.serviceTypes.isNotEmpty
                ? service.serviceTypes
                : [service.serviceType],
          ),
          amount: service.totalCost,
          odometer: service.odometer,
        ),
        IncomeItem(:final income) => LogDraft(
          kind: LogKind.income,
          vehicleId: vehicleId,
          id: income.id,
          date: income.date,
          time: income.time,
          category: income.source,
          amount: income.amount,
          odometer: income.odometer,
        ),
        ReadingItem(:final reading) => LogDraft(
          kind: LogKind.reading,
          vehicleId: reading.vehicleId,
          id: reading.id,
          date: reading.date,
          time: reading.time,
          odometer: reading.odometer,
        ),
        RouteItem(:final route) => LogDraft(
          kind: LogKind.route,
          vehicleId: vehicleId,
          id: route.id,
          date: route.startDate ?? '',
          time: route.startTime,
          endDate: route.endDate,
          endTime: route.endTime,
          category: route.routeType.name,
          amount: route.total,
          odometer: route.endOdometer,
          startOdometer: route.startOdometer,
          distance: route.distance,
        ),
        ChecklistItem(:final run) => LogDraft(
          kind: LogKind.checklist,
          vehicleId: vehicleId,
          id: run.id,
          date: run.date,
          time: run.time,
          // JS String(null) is 'null'.
          category: '${run.templateId}',
        ),
        ReminderItem(:final reminder) => LogDraft(
          kind: LogKind.reminder,
          vehicleId: vehicleId,
          id: reminder.id,
          date: reminder.dueDate ?? '',
          category: '${reminder.kind}:${reminder.category ?? reminder.title}',
          odometer: reminder.dueOdometer,
        ),
      },
  ];
}

// Odometer chronology needs six small projections, not timeline labels,
// notes, attachments, drivers, places or item hydration.
const _meters = '''
SELECT 'fuel' kind, id, vehicle_id vehicleId, date, time, odometer FROM fuel_logs WHERE vehicle_id = ? AND odometer IS NOT NULL
UNION ALL SELECT 'expense', id, vehicle_id, date, time, odometer FROM expenses WHERE vehicle_id = ? AND odometer IS NOT NULL
UNION ALL SELECT 'service', id, vehicle_id, date, time, odometer FROM maintenance_records WHERE vehicle_id = ? AND odometer IS NOT NULL
UNION ALL SELECT 'reading', id, vehicle_id, date, time, odometer FROM readings WHERE vehicle_id = ? AND odometer IS NOT NULL
UNION ALL SELECT 'income', id, vehicle_id, date, time, odometer FROM incomes WHERE vehicle_id = ? AND odometer IS NOT NULL
UNION ALL SELECT 'route', id, vehicle_id, COALESCE(end_date, start_date, ''), COALESCE(end_time, start_time), end_odometer FROM routes WHERE vehicle_id = ? AND end_odometer IS NOT NULL''';

const _comparable = {
  LogKind.fuel: '''SELECT 'fuel' kind, id, vehicle_id vehicleId, date, time,
    lower(trim(COALESCE(fuel_type, ''))) category, cost amount,
    COALESCE(charging_kwh, liters) quantity,
    CASE WHEN charging_kwh IS NOT NULL THEN cost / NULLIF(charging_kwh, 0) ELSE price_per_liter END unitPrice,
    odometer FROM fuel_logs WHERE vehicle_id = ?''',
  LogKind.expense:
      '''SELECT 'expense' kind, e.id, e.vehicle_id vehicleId, e.date, e.time,
    (SELECT group_concat(name, '|') FROM (
      SELECT lower(trim(COALESCE(NULLIF(e.category, ''), 'Other'))) name
      UNION SELECT lower(trim(category)) FROM expense_items WHERE expense_id = e.id
      ORDER BY name)) category,
    e.amount, NULL quantity, NULL unitPrice, e.odometer FROM expenses e WHERE e.vehicle_id = ?''',
  LogKind.service:
      '''SELECT 'service' kind, e.id, e.vehicle_id vehicleId, e.date, e.time,
    (SELECT group_concat(name, '|') FROM (
      SELECT lower(trim(COALESCE(NULLIF(e.service_type, ''), NULLIF(e.type, ''), 'Other'))) name
      UNION SELECT lower(trim(service_type)) FROM maintenance_items WHERE maintenance_id = e.id
      ORDER BY name)) category,
    CASE WHEN total_cost >= 0 THEN total_cost ELSE COALESCE(parts_cost, 0) + COALESCE(labor_cost, 0) END amount,
    NULL quantity, NULL unitPrice, e.odometer FROM maintenance_records e WHERE e.vehicle_id = ?''',
};

LogDraft _row(Map<String, Object?> d) => LogDraft(
  kind: LogKind.values.byName(d['kind']! as String),
  vehicleId: d['vehicleId']! as int,
  id: d['id'] as int?,
  date: d['date'] as String? ?? '',
  time: d['time'] as String?,
  category: d['category'] as String?,
  amount: d['amount'] as num?,
  quantity: d['quantity'] as num?,
  unitPrice: d['unitPrice'] as num?,
  odometer: d['odometer'] as num?,
);

/// Legacy `loadLogValidationContext`: at most 13 rows (ten recent
/// comparables, one duplicate and two odometer neighbours).
Future<List<LogDraft>> loadLogValidationContext(
  AppDatabase db,
  LogDraft draft,
) async {
  final source = _comparable[draft.kind];
  if (source == null) {
    throw ArgumentError('Unsupported bounded validation kind');
  }
  final stamp = '${draft.date} ${draft.time ?? '00:00'}';
  final category = (draft.category ?? '').trim().toLowerCase();
  final prefix =
      'WITH candidates AS ($source) SELECT * FROM candidates WHERE (? IS NULL OR id != ?) AND category = ?';
  Future<List<LogDraft>> all(String sql, List<Object?> args) async => [
    for (final r in await db.customSelect(sql, variables: sqlArgs(args)).get())
      _row(r.data),
  ];
  Future<List<LogDraft>> neighbour(String op) => all(
    '''WITH meter_history AS ($_meters) SELECT * FROM meter_history
       WHERE NOT (kind = ? AND id = ?) AND date || ' ' || COALESCE(time, '00:00') $op ?
       ORDER BY date ${op == '<' ? 'DESC' : 'ASC'}, COALESCE(time, '00:00') ${op == '<' ? 'DESC' : 'ASC'}, id DESC, kind ASC LIMIT 1''',
    [
      ...List.filled(6, draft.vehicleId),
      draft.kind.name,
      draft.id ?? -1,
      stamp,
    ],
  );
  final results = await Future.wait([
    all(
      "$prefix AND date || ' ' || COALESCE(time, '00:00') <= ? ORDER BY date DESC, COALESCE(time, '00:00') DESC, id DESC LIMIT 10",
      [draft.vehicleId, draft.id, draft.id, category, stamp],
    ),
    all(
      '''$prefix AND date = ?
      AND ((amount IS NULL AND ? IS NULL) OR abs(amount - ?) < 0.001)
      AND ((quantity IS NULL AND ? IS NULL) OR abs(quantity - ?) < 0.001)
      AND ((odometer IS NULL AND ? IS NULL) OR abs(odometer - ?) < 0.001) LIMIT 1''',
      [
        draft.vehicleId,
        draft.id,
        draft.id,
        category,
        draft.date,
        draft.amount,
        draft.amount,
        draft.quantity,
        draft.quantity,
        draft.odometer,
        draft.odometer,
      ],
    ),
    neighbour('<'),
    neighbour('>'),
  ]);
  // Meter projections must not overwrite richer comparable rows.
  final unique = <String, LogDraft>{};
  for (final row in results.expand((rows) => rows)) {
    unique.putIfAbsent('${row.kind.name}:${row.id}', () => row);
  }
  return unique.values.toList();
}
