// Port of legacy-rn/src/db/routes.ts.
import 'package:drift/drift.dart' show QueryRow, Variable;

import '../db/database.dart' show AppDatabase;
import '../sql.dart';

enum RouteType {
  trip,
  freight;

  /// Anything but 'freight' is a trip (legacy).
  static RouteType parse(String? v) => v == 'freight' ? freight : trip;
}

class Route {
  const Route({
    required this.id,
    required this.vehicleId,
    required this.routeType,
    required this.originPlaceId,
    required this.startDate,
    required this.startTime,
    required this.startOdometer,
    required this.destPlaceId,
    required this.endDate,
    required this.endTime,
    required this.endOdometer,
    required this.distance,
    required this.total,
    required this.cargoType,
    required this.contractor,
    required this.unit,
    required this.amount,
    required this.weight,
    required this.volume,
    required this.freightValue,
    required this.installments,
    required this.driverId,
    required this.income,
    required this.driverPay,
    required this.reason,
    required this.notes,
    required this.attachments,
    required this.createdAt,
  });

  factory Route.fromRow(QueryRow r) {
    final d = r.data;
    return Route(
      id: d['id'] as int,
      vehicleId: d['vehicle_id'] as int,
      routeType: RouteType.parse(d['route_type'] as String?),
      originPlaceId: d['origin_place_id'] as int?,
      startDate: d['start_date'] as String?,
      startTime: d['start_time'] as String?,
      startOdometer: d['start_odometer'] as num?,
      destPlaceId: d['dest_place_id'] as int?,
      endDate: d['end_date'] as String?,
      endTime: d['end_time'] as String?,
      endOdometer: d['end_odometer'] as num?,
      distance: d['distance'] as num? ?? 0,
      total: d['total'] as num? ?? 0,
      cargoType: d['cargo_type'] as String?,
      contractor: d['contractor'] as String?,
      unit: d['unit'] as String?,
      amount: d['amount'] as num? ?? 0,
      weight: d['weight'] as num?,
      volume: d['volume'] as num?,
      freightValue: d['freight_value'] as num? ?? 0,
      installments: d['installments'] as int?,
      driverId: d['driver_id'] as int?,
      income: d['income'] as num? ?? 0,
      driverPay: d['driver_pay'] as num? ?? 0,
      reason: d['reason'] as String?,
      notes: d['notes'] as String?,
      attachments: d['attachments'] as String?,
      createdAt: d['created_at'] as String,
    );
  }

  final int id;
  final int vehicleId;
  final RouteType routeType;
  final int? originPlaceId;
  final String? startDate;
  final String? startTime;
  final num? startOdometer;
  final int? destPlaceId;
  final String? endDate;
  final String? endTime;
  final num? endOdometer;
  final num distance;
  final num total;
  final String? cargoType;
  final String? contractor;
  final String? unit;
  final num amount;
  final num? weight;
  final num? volume;
  final num freightValue;
  final int? installments;
  final int? driverId;
  final num income;
  final num driverPay;
  final String? reason;
  final String? notes;
  final String? attachments;
  final String createdAt;

  /// Legacy `routeNet`.
  num get net => income - driverPay;
}

class RouteInput {
  const RouteInput({
    required this.vehicleId,
    required this.routeType,
    this.originPlaceId,
    this.startDate,
    this.startTime,
    this.startOdometer,
    this.destPlaceId,
    this.endDate,
    this.endTime,
    this.endOdometer,
    this.distance,
    this.total,
    this.cargoType,
    this.contractor,
    this.unit,
    this.amount,
    this.weight,
    this.volume,
    this.freightValue,
    this.installments,
    this.driverId,
    this.income,
    this.driverPay,
    this.reason,
    this.notes,
    this.attachments,
  });

  final int vehicleId;
  final RouteType routeType;
  final int? originPlaceId;
  final String? startDate;
  final String? startTime;
  final num? startOdometer;
  final int? destPlaceId;
  final String? endDate;
  final String? endTime;
  final num? endOdometer;
  final num? distance;
  final num? total;
  final String? cargoType;
  final String? contractor;
  final String? unit;
  final num? amount;
  final num? weight;
  final num? volume;
  final num? freightValue;
  final int? installments;
  final int? driverId;
  final num? income;
  final num? driverPay;
  final String? reason;
  final String? notes;
  final String? attachments;

  List<Object?> get _columns => [
    vehicleId,
    routeType.name,
    originPlaceId,
    startDate,
    startTime,
    startOdometer,
    destPlaceId,
    endDate,
    endTime,
    endOdometer,
    distance ?? 0,
    total ?? 0,
    cargoType,
    contractor,
    unit,
    amount ?? 0,
    weight,
    volume,
    freightValue ?? 0,
    installments,
    driverId,
    income ?? 0,
    driverPay ?? 0,
    reason,
    notes,
    attachments,
  ];
}

/// Routes don't touch the vehicle odometer (legacy).
class RouteRepository {
  RouteRepository(this._db);
  final AppDatabase _db;

  /// A route is in range if its start, end or creation date is.
  Future<List<Route>> list(int? vehicleId, {DateBounds? bounds}) async {
    final f = bounds?.from;
    final t = bounds?.to;
    final rows = await _db.customSelect(
      '''SELECT * FROM routes
             WHERE (? IS NULL OR vehicle_id = ?) AND (? IS NULL OR (
               substr(start_date, 1, 10) BETWEEN ? AND ? OR
               substr(end_date, 1, 10) BETWEEN ? AND ? OR
               substr(created_at, 1, 10) BETWEEN ? AND ?))
             ORDER BY COALESCE(start_date, end_date, created_at) DESC, id DESC''',
      variables: sqlArgs([vehicleId, vehicleId, f, f, t, f, t, f, t]),
    ).get();
    return rows.map(Route.fromRow).toList();
  }

  Future<Route?> byId(int id) async {
    final row = await _db
        .customSelect(
          'SELECT * FROM routes WHERE id = ?',
          variables: [Variable.withInt(id)],
        )
        .getSingleOrNull();
    return row == null ? null : Route.fromRow(row);
  }

  Future<Route?> create(RouteInput input) async {
    final id = await _db.customInsert(
      '''INSERT INTO routes
           (vehicle_id, route_type, origin_place_id, start_date, start_time, start_odometer,
            dest_place_id, end_date, end_time, end_odometer, distance, total,
            cargo_type, contractor, unit, amount, weight, volume, freight_value, installments,
            driver_id, income, driver_pay, reason, notes, attachments)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)''',
      variables: sqlArgs(input._columns),
    );
    return byId(id);
  }

  Future<Route?> update(int id, RouteInput input) async {
    await _db.customUpdate('''UPDATE routes SET
           vehicle_id = ?, route_type = ?, origin_place_id = ?, start_date = ?, start_time = ?, start_odometer = ?,
           dest_place_id = ?, end_date = ?, end_time = ?, end_odometer = ?, distance = ?, total = ?,
           cargo_type = ?, contractor = ?, unit = ?, amount = ?, weight = ?, volume = ?,
           freight_value = ?, installments = ?, driver_id = ?, income = ?, driver_pay = ?,
           reason = ?, notes = ?, attachments = ?
         WHERE id = ?''', variables: sqlArgs([...input._columns, id]));
    return byId(id);
  }

  Future<void> delete(int id) =>
      _db.customStatement('DELETE FROM routes WHERE id = ?', [id]);
}
