// Port of legacy-rn/src/db/incomes.ts.
import 'package:drift/drift.dart' show QueryRow, Variable;

import '../db/database.dart' show AppDatabase;
import '../sql.dart';
import '../vehicles/vehicles.dart';

class Income {
  const Income({
    required this.id,
    required this.vehicleId,
    required this.date,
    required this.time,
    required this.source,
    required this.description,
    required this.amount,
    required this.routeId,
    required this.driverId,
    required this.odometer,
    required this.paymentMethod,
    required this.notes,
    required this.attachments,
    required this.createdAt,
  });

  factory Income.fromRow(QueryRow r) {
    final d = r.data;
    return Income(
      id: d['id'] as int,
      vehicleId: d['vehicle_id'] as int,
      date: d['date'] as String,
      time: d['time'] as String?,
      source: d['source'] as String? ?? 'Other',
      description: d['description'] as String?,
      amount: d['amount'] as num? ?? 0,
      routeId: d['route_id'] as int?,
      driverId: d['driver_id'] as int?,
      odometer: d['odometer'] as num?,
      paymentMethod: d['payment_method'] as String?,
      notes: d['notes'] as String?,
      attachments: d['attachments'] as String?,
      createdAt: d['created_at'] as String,
    );
  }

  final int id;
  final int vehicleId;
  final String date;
  final String? time;
  final String source;
  final String? description;
  final num amount;
  final int? routeId;
  final int? driverId;
  final num? odometer;
  final String? paymentMethod;
  final String? notes;
  final String? attachments;
  final String createdAt;
}

class IncomeInput {
  const IncomeInput({
    required this.vehicleId,
    required this.date,
    required this.source,
    required this.amount,
    this.time,
    this.description,
    this.routeId,
    this.driverId,
    this.odometer,
    this.paymentMethod,
    this.notes,
    this.attachments,
  });

  final int vehicleId;
  final String date;
  final String? time;
  final String source;
  final String? description;
  final num amount;
  final int? routeId;
  final int? driverId;
  final num? odometer;
  final String? paymentMethod;
  final String? notes;
  final String? attachments;

  List<Object?> get _columns {
    String? trimOrNull(String? s) {
      final t = s?.trim();
      return t == null || t.isEmpty ? null : t;
    }

    return [
      vehicleId,
      date,
      time,
      source.trim().isEmpty ? 'Other' : source.trim(),
      trimOrNull(description),
      amount,
      routeId,
      driverId,
      odometer,
      trimOrNull(paymentMethod),
      trimOrNull(notes),
      attachments,
    ];
  }
}

class IncomeRepository {
  IncomeRepository(this._db) : _vehicles = VehicleRepository(_db);
  final AppDatabase _db;
  final VehicleRepository _vehicles;

  Future<List<Income>> list(int? vehicleId, {DateBounds? bounds}) async {
    final rows = await _db
        .customSelect(
          'SELECT * FROM incomes WHERE (? IS NULL OR vehicle_id = ?) AND (? IS NULL OR date BETWEEN ? AND ?) ORDER BY date DESC, id DESC',
          variables: sqlArgs([
            vehicleId,
            vehicleId,
            bounds?.from,
            bounds?.from,
            bounds?.to,
          ]),
        )
        .get();
    return rows.map(Income.fromRow).toList();
  }

  Future<Income?> byId(int id) async {
    final row = await _db
        .customSelect(
          'SELECT * FROM incomes WHERE id = ?',
          variables: [Variable.withInt(id)],
        )
        .getSingleOrNull();
    return row == null ? null : Income.fromRow(row);
  }

  Future<List<Income>> byRoute(int routeId) async {
    final rows = await _db
        .customSelect(
          'SELECT * FROM incomes WHERE route_id = ? ORDER BY date DESC, id DESC',
          variables: [Variable.withInt(routeId)],
        )
        .get();
    return rows.map(Income.fromRow).toList();
  }

  /// Syncs the odometer only when the income carries a reading (legacy).
  Future<Income?> create(IncomeInput input) async {
    final id = await _db.customInsert(
      '''INSERT INTO incomes
           (vehicle_id, date, time, source, description, amount, route_id, driver_id, odometer, payment_method, notes, attachments)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)''',
      variables: sqlArgs(input._columns),
    );
    if (input.odometer != null) await _vehicles.syncOdometer(input.vehicleId);
    return byId(id);
  }

  Future<Income?> update(int id, IncomeInput input) async {
    if (await byId(id) == null) return null;
    await _db.customUpdate('''UPDATE incomes
         SET vehicle_id = ?, date = ?, time = ?, source = ?, description = ?, amount = ?, route_id = ?,
             driver_id = ?, odometer = ?, payment_method = ?, notes = ?, attachments = ?
         WHERE id = ?''', variables: sqlArgs([...input._columns, id]));
    await _vehicles.syncOdometer(input.vehicleId);
    return byId(id);
  }

  Future<void> delete(int id) async {
    final income = await byId(id);
    await _db.customStatement('DELETE FROM incomes WHERE id = ?', [id]);
    if (income != null) await _vehicles.syncOdometer(income.vehicleId);
  }
}

typedef IncomeTotals = ({
  num total,
  int count,
  num? perTrip,
  List<({String source, num total})> bySource,
  List<({int driverId, num total, int count})> byDriver,
});

/// Legacy `summarizeIncomes`. Groups sort by total, highest first; ties keep
/// first-seen order (JS sort is stable, Dart's isn't, hence the index).
IncomeTotals summarizeIncomes(List<Income> incomes) {
  num total = 0;
  final bySource = <String, num>{};
  final byDriver = <int, ({num total, int count})>{};
  for (final i in incomes) {
    total += i.amount;
    bySource[i.source] = (bySource[i.source] ?? 0) + i.amount;
    if (i.driverId case final d?) {
      final e = byDriver[d] ?? (total: 0, count: 0);
      byDriver[d] = (total: e.total + i.amount, count: e.count + 1);
    }
  }
  final trips = incomes.where((i) => i.routeId != null).length;
  List<T> stableByTotal<T>(List<T> list, num Function(T) totalOf) {
    final indexed = list.indexed.toList()
      ..sort((a, b) {
        final c = totalOf(b.$2).compareTo(totalOf(a.$2));
        return c != 0 ? c : a.$1.compareTo(b.$1);
      });
    return [for (final e in indexed) e.$2];
  }

  return (
    total: total,
    count: incomes.length,
    perTrip: trips > 0 ? total / trips : null,
    bySource: stableByTotal([
      for (final MapEntry(:key, :value) in bySource.entries)
        (source: key, total: value),
    ], (e) => e.total),
    byDriver: stableByTotal([
      for (final MapEntry(:key, :value) in byDriver.entries)
        (driverId: key, total: value.total, count: value.count),
    ], (e) => e.total),
  );
}
