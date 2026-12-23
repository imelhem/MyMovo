// Port of legacy-rn/src/db/fuelLogs.ts.
import 'package:drift/drift.dart' show QueryRow, Variable;

import '../db/database.dart' show AppDatabase;
import '../sql.dart';
import '../vehicles/vehicles.dart';

enum ChargingType {
  slow,
  fast,
  rapid,
  ultraRapid;

  /// Stored name (legacy `'ultra_rapid'`).
  String get stored => this == ultraRapid ? 'ultra_rapid' : name;

  static ChargingType? parse(String? value) => switch (value) {
    'slow' => slow,
    'fast' => fast,
    'rapid' => rapid,
    'ultra_rapid' => ultraRapid,
    _ => null,
  };
}

enum ChargingLocation {
  home,
  public;

  static ChargingLocation? parse(String? value) => switch (value) {
    'home' => home,
    'public' => public,
    _ => null,
  };
}

class FuelLog {
  const FuelLog({
    required this.id,
    required this.vehicleId,
    required this.date,
    required this.time,
    required this.odometer,
    required this.fuelType,
    required this.liters,
    required this.cost,
    required this.pricePerLiter,
    required this.fullTank,
    required this.station,
    required this.notes,
    required this.attachments,
    required this.createdAt,
    required this.chargingKwh,
    required this.chargingSpeedKw,
    required this.chargingDurationMin,
    required this.chargingType,
    required this.chargingStation,
    required this.chargingNetwork,
    required this.chargingCostPerKwh,
    required this.chargingLocation,
    required this.batteryCapacityKwh,
  });

  /// Legacy `mapFuelLog`; unknown charging enums read as null.
  factory FuelLog.fromRow(QueryRow r) {
    final d = r.data;
    return FuelLog(
      id: d['id'] as int,
      vehicleId: d['vehicle_id'] as int,
      date: d['date'] as String,
      time: d['time'] as String?,
      odometer: d['odometer'] as num?,
      fuelType: d['fuel_type'] as String?,
      liters: d['liters'] as num,
      cost: d['cost'] as num,
      pricePerLiter: d['price_per_liter'] as num?,
      fullTank: d['full_tank'] == 1,
      station: d['station'] as String?,
      notes: d['notes'] as String?,
      attachments: d['attachments'] as String?,
      createdAt: d['created_at'] as String,
      chargingKwh: d['charging_kwh'] as num?,
      chargingSpeedKw: d['charging_speed_kw'] as num?,
      chargingDurationMin: d['charging_duration_min'] as num?,
      chargingType: ChargingType.parse(d['charging_type'] as String?),
      chargingStation: d['charging_station'] as String?,
      chargingNetwork: d['charging_network'] as String?,
      chargingCostPerKwh: d['charging_cost_per_kwh'] as num?,
      chargingLocation: ChargingLocation.parse(
        d['charging_location'] as String?,
      ),
      batteryCapacityKwh: d['battery_capacity_kwh'] as num?,
    );
  }

  final int id;
  final int vehicleId;
  final String date;
  final String? time;
  final num? odometer;
  final String? fuelType;
  final num liters;
  final num cost;
  final num? pricePerLiter;
  final bool fullTank;
  final String? station;
  final String? notes;

  /// JSON list of attachment URIs (legacy format), or null.
  final String? attachments;
  final String createdAt;
  final num? chargingKwh;
  final num? chargingSpeedKw;
  final num? chargingDurationMin;
  final ChargingType? chargingType;
  final String? chargingStation;
  final String? chargingNetwork;
  final num? chargingCostPerKwh;
  final ChargingLocation? chargingLocation;
  final num? batteryCapacityKwh;
}

/// Legacy `FuelLogInput`: a full row, used for both create and update.
class FuelLogInput {
  const FuelLogInput({
    required this.vehicleId,
    required this.date,
    required this.odometer,
    required this.liters,
    required this.cost,
    required this.pricePerLiter,
    required this.fullTank,
    required this.station,
    this.time,
    this.fuelType,
    this.notes,
    this.attachments,
    this.fillUnitAtWrite,
    this.conversionVersion,
    this.updatedAt,
    this.chargingKwh,
    this.chargingSpeedKw,
    this.chargingDurationMin,
    this.chargingType,
    this.chargingStation,
    this.chargingNetwork,
    this.chargingCostPerKwh,
    this.chargingLocation,
    this.batteryCapacityKwh,
  });

  final int vehicleId;
  final String date;
  final String? time;
  final num? odometer;
  final String? fuelType;
  final num liters;
  final num cost;
  final num? pricePerLiter;
  final bool fullTank;
  final String? station;
  final String? notes;
  final String? attachments;

  /// Repair metadata. Every write path must set these: without
  /// `conversionVersion` a row looks like one written before the fill-unit
  /// conversion fix, and `fillUnitAtWrite` records the global fill unit in
  /// effect, which can change at any time.
  final String? fillUnitAtWrite;
  final int? conversionVersion;
  final String? updatedAt;
  final num? chargingKwh;
  final num? chargingSpeedKw;
  final num? chargingDurationMin;
  final ChargingType? chargingType;
  final String? chargingStation;
  final String? chargingNetwork;
  final num? chargingCostPerKwh;
  final ChargingLocation? chargingLocation;
  final num? batteryCapacityKwh;

  List<Object?> get _columns => [
    vehicleId,
    date,
    time,
    odometer,
    fuelType,
    liters,
    cost,
    pricePerLiter,
    fullTank ? 1 : 0,
    station,
    notes,
    chargingKwh,
    chargingSpeedKw,
    chargingDurationMin,
    chargingType?.stored,
    chargingStation,
    chargingNetwork,
    chargingCostPerKwh,
    chargingLocation?.name,
    batteryCapacityKwh,
    fillUnitAtWrite,
    conversionVersion,
    updatedAt,
    attachments,
  ];
}

/// The records just before and after a (date, time) slot, plus any other
/// record on exactly that slot (legacy `FuelLogNeighbors`).
typedef FuelLogNeighbor = ({int id, String date, String? time, num? odometer});
typedef FuelLogNeighbors = ({
  FuelLogNeighbor? prev,
  FuelLogNeighbor? next,
  FuelLogNeighbor? clash,
});

class FuelLogRepository {
  FuelLogRepository(this._db) : _vehicles = VehicleRepository(_db);
  final AppDatabase _db;
  final VehicleRepository _vehicles;

  /// One vehicle's logs, or every vehicle's when [vehicleId] is null (the
  /// Reports "All vehicles" scope), newest first.
  Future<List<FuelLog>> list(int? vehicleId, {DateBounds? bounds}) async {
    final rows = await _db.customSelect(
      '''SELECT * FROM fuel_logs
             WHERE (? IS NULL OR vehicle_id = ?) AND (? IS NULL OR date BETWEEN ? AND ?)
             ORDER BY date DESC, id DESC''',
      variables: sqlArgs([
        vehicleId,
        vehicleId,
        bounds?.from,
        bounds?.from,
        bounds?.to,
      ]),
    ).get();
    return rows.map(FuelLog.fromRow).toList();
  }

  Future<FuelLog?> byId(int id) async {
    final row = await _db
        .customSelect(
          'SELECT * FROM fuel_logs WHERE id = ?',
          variables: [Variable.withInt(id)],
        )
        .getSingleOrNull();
    return row == null ? null : FuelLog.fromRow(row);
  }

  /// Legacy `getLatestOdometer`: highest fuel-log reading only.
  Future<num?> latestOdometer(int vehicleId, {int? excludeId}) async {
    final row = await _db.customSelect(
      '''SELECT MAX(odometer) AS latest FROM fuel_logs
             WHERE vehicle_id = ? AND odometer IS NOT NULL AND id != ?
             GROUP BY vehicle_id''',
      variables: sqlArgs([vehicleId, excludeId ?? -1]),
    ).getSingleOrNull();
    return row?.data['latest'] as num?;
  }

  /// Legacy `getLatestFuelLog`: date, odometer and price of the newest log.
  Future<({String date, num? odometer, num? pricePerLiter})?> latest(
    int vehicleId, {
    int? excludeId,
  }) async {
    final row = await _db.customSelect(
      '''SELECT * FROM fuel_logs
             WHERE vehicle_id = ? AND id != ?
             ORDER BY date DESC, id DESC
             LIMIT 1''',
      variables: sqlArgs([vehicleId, excludeId ?? -1]),
    ).getSingleOrNull();
    if (row == null) return null;
    final log = FuelLog.fromRow(row);
    return (
      date: log.date,
      odometer: log.odometer,
      pricePerLiter: log.pricePerLiter,
    );
  }

  /// Legacy `getFuelLogNeighbors`: when editing, the odometer is checked
  /// against its real neighbours rather than the newest record.
  Future<FuelLogNeighbors> neighbors(
    int vehicleId,
    String date,
    String? time, {
    int? excludeId,
  }) async {
    final key = normalizeTimeKey(time);
    final excluded = excludeId ?? -1;
    Future<FuelLogNeighbor?> one(String sql, List<Object?> args) async {
      final row = await _db
          .customSelect(sql, variables: sqlArgs(args))
          .getSingleOrNull();
      if (row == null) return null;
      return (
        id: row.read<int>('id'),
        date: row.read<String>('date'),
        time: row.read<String?>('time'),
        odometer: row.data['odometer'] as num?,
      );
    }

    return (
      prev: await one(
        '''SELECT * FROM fuel_logs
           WHERE vehicle_id = ? AND id != ?
             AND (date < ? OR (date = ? AND COALESCE(time, '00:00') < ?))
           ORDER BY date DESC, COALESCE(time, '00:00') DESC, id DESC
           LIMIT 1''',
        [vehicleId, excluded, date, date, key],
      ),
      next: await one(
        '''SELECT * FROM fuel_logs
           WHERE vehicle_id = ? AND id != ?
             AND (date > ? OR (date = ? AND COALESCE(time, '00:00') > ?))
           ORDER BY date ASC, COALESCE(time, '00:00') ASC, id ASC
           LIMIT 1''',
        [vehicleId, excluded, date, date, key],
      ),
      clash: await one(
        '''SELECT * FROM fuel_logs
           WHERE vehicle_id = ? AND id != ?
             AND date = ? AND COALESCE(time, '00:00') = ?
           LIMIT 1''',
        [vehicleId, excluded, date, key],
      ),
    );
  }

  /// Saves the log and syncs the vehicle odometer in one transaction.
  Future<FuelLog> create(FuelLogInput input) =>
      withLogTransaction(_db, () async {
        final id = await _db.customInsert(
          '''INSERT INTO fuel_logs
               (vehicle_id, date, time, odometer, fuel_type, liters, cost, price_per_liter, full_tank, station, notes,
                charging_kwh, charging_speed_kw, charging_duration_min, charging_type, charging_station, charging_network, charging_cost_per_kwh,
                charging_location, battery_capacity_kwh,
                fill_unit_at_write, conversion_version, updated_at, attachments)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)''',
          variables: sqlArgs(input._columns),
        );
        await _vehicles.syncOdometer(input.vehicleId);
        return _readBack(id);
      });

  /// Throws [LogNotFoundException] if the log was deleted meanwhile.
  Future<FuelLog> update(int id, FuelLogInput input) =>
      withLogTransaction(_db, () async {
        final changed = await _db.customUpdate('''UPDATE fuel_logs
             SET vehicle_id = ?, date = ?, time = ?, odometer = ?, fuel_type = ?, liters = ?, cost = ?, price_per_liter = ?,
                 full_tank = ?, station = ?, notes = ?,
                 charging_kwh = ?, charging_speed_kw = ?, charging_duration_min = ?, charging_type = ?,
                 charging_station = ?, charging_network = ?, charging_cost_per_kwh = ?,
                 charging_location = ?, battery_capacity_kwh = ?,
                 fill_unit_at_write = ?, conversion_version = ?, updated_at = ?, attachments = ?
             WHERE id = ?''', variables: sqlArgs([...input._columns, id]));
        if (changed != 1) throw LogNotFoundException();
        // Only the (new) vehicle is synced, as legacy; sync never lowers.
        await _vehicles.syncOdometer(input.vehicleId);
        return _readBack(id);
      });

  /// Legacy `deleteFuelLog`. Not transactional in legacy either; the sync
  /// never lowers the odometer, so deleting a log leaves it where it was.
  Future<void> delete(int id) async {
    final log = await byId(id);
    await _db.customStatement('DELETE FROM fuel_logs WHERE id = ?', [id]);
    if (log != null) await _vehicles.syncOdometer(log.vehicleId);
  }

  Future<FuelLog> _readBack(int id) async {
    final saved = await byId(id);
    if (saved == null) throw StateError('Log could not be read after saving');
    return saved;
  }
}

/// Legacy `normalizeTimeKey`: 'HH:MM' or '00:00'.
String normalizeTimeKey(String? time) {
  final t = time?.trim();
  return t != null && RegExp(r'^\d{2}:\d{2}$').hasMatch(t) ? t : '00:00';
}
