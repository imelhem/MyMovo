// Port of legacy-rn/src/db/readings.ts.
import 'package:drift/drift.dart' show QueryRow, Variable;

import '../db/database.dart' show AppDatabase;
import '../sql.dart';
import '../vehicles/vehicles.dart';

class Reading {
  const Reading({
    required this.id,
    required this.vehicleId,
    required this.date,
    required this.time,
    required this.odometer,
    required this.driverId,
    required this.notes,
    required this.attachments,
    required this.createdAt,
  });

  factory Reading.fromRow(QueryRow r) {
    final d = r.data;
    return Reading(
      id: d['id'] as int,
      vehicleId: d['vehicle_id'] as int,
      date: d['date'] as String,
      time: d['time'] as String?,
      odometer: d['odometer'] as num,
      driverId: d['driver_id'] as int?,
      notes: d['notes'] as String?,
      attachments: d['attachments'] as String?,
      createdAt: d['created_at'] as String,
    );
  }

  final int id;
  final int vehicleId;
  final String date;
  final String? time;
  final num odometer;
  final int? driverId;
  final String? notes;
  final String? attachments;
  final String createdAt;
}

class ReadingInput {
  const ReadingInput({
    required this.vehicleId,
    required this.date,
    required this.odometer,
    this.time,
    this.driverId,
    this.notes,
    this.attachments,
  });

  final int vehicleId;
  final String date;
  final String? time;
  final num odometer;
  final int? driverId;
  final String? notes;
  final String? attachments;

  List<Object?> get _columns => [
    vehicleId,
    date,
    time,
    odometer,
    driverId,
    notes,
    attachments,
  ];
}

/// Legacy saves readings without a transaction or a not-found check; kept.
class ReadingRepository {
  ReadingRepository(this._db) : _vehicles = VehicleRepository(_db);
  final AppDatabase _db;
  final VehicleRepository _vehicles;

  Future<List<Reading>> list(int? vehicleId, {DateBounds? bounds}) async {
    final rows = await _db.customSelect(
      '''SELECT * FROM readings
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
    return rows.map(Reading.fromRow).toList();
  }

  Future<Reading?> byId(int id) async {
    final row = await _db
        .customSelect(
          'SELECT * FROM readings WHERE id = ?',
          variables: [Variable.withInt(id)],
        )
        .getSingleOrNull();
    return row == null ? null : Reading.fromRow(row);
  }

  Future<Reading?> create(ReadingInput input) async {
    final id = await _db.customInsert('''INSERT INTO readings
           (vehicle_id, date, time, odometer, driver_id, notes, attachments)
         VALUES (?, ?, ?, ?, ?, ?, ?)''', variables: sqlArgs(input._columns));
    await _vehicles.syncOdometer(input.vehicleId);
    return byId(id);
  }

  Future<Reading?> update(int id, ReadingInput input) async {
    await _db.customUpdate('''UPDATE readings
         SET vehicle_id = ?, date = ?, time = ?, odometer = ?, driver_id = ?, notes = ?, attachments = ?
         WHERE id = ?''', variables: sqlArgs([...input._columns, id]));
    await _vehicles.syncOdometer(input.vehicleId);
    return byId(id);
  }

  Future<void> delete(int id) async {
    final reading = await byId(id);
    await _db.customStatement('DELETE FROM readings WHERE id = ?', [id]);
    if (reading != null) await _vehicles.syncOdometer(reading.vehicleId);
  }
}
