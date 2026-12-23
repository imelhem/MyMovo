// Port of legacy-rn/src/db/vehicles.ts.
//
// Raw SQL on purpose: the statements are the legacy ones, so behaviour
// (defaults, MAX() odometer sync, update_at stamps) matches row for row.
import 'package:drift/drift.dart' show QueryRow, Variable;

import '../db/database.dart' show AppDatabase;
import '../patch.dart';

/// Legacy `OdometerUnit`.
enum OdometerUnit {
  km,
  mi,
  hours;

  /// Legacy `toOdometerUnit`: anything unknown is km.
  static OdometerUnit parse(String? value) => switch (value) {
    'mi' => mi,
    'hours' => hours,
    _ => km,
  };
}

const vehicleTypes = [
  'Car',
  'Motorcycle',
  'Bus',
  'Truck',
  'Airplane',
  'Boat',
  'Tractor',
  'Generator',
  'Other',
];

/// Equipment tracked by an hour meter instead of a distance odometer.
const equipmentTypes = ['Airplane', 'Boat', 'Tractor', 'Generator'];

bool isEquipmentVehicleType(String? type) =>
    type != null && equipmentTypes.contains(type);

const fuelTypes = [
  'Gasoline',
  'Diesel',
  'Electric',
  'Hybrid',
  'LPG',
  'CNG',
  'Hydrogen',
  'DEF',
];

const vehicleFuelTypes = [
  'Gasoline',
  'Diesel',
  'Electric',
  'Hybrid Gasoline',
  'Hybrid Diesel',
  'LPG',
  'CNG',
  'Hydrogen',
  'DEF',
];

const hybridFuelOptions = ['Gasoline', 'Diesel', 'LPG', 'CNG'];

String hybridBaseFuel(String? fuelType) =>
    fuelType != null && fuelType.toLowerCase().contains('diesel')
    ? 'Diesel'
    : 'Gasoline';

bool isDieselFuel(String? fuelType) =>
    (fuelType ?? '').toLowerCase().contains('diesel');

class Vehicle {
  const Vehicle({
    required this.id,
    required this.name,
    required this.make,
    required this.model,
    required this.year,
    required this.plate,
    required this.vehicleType,
    required this.fuelType,
    required this.isPluginHybrid,
    required this.hasAdblue,
    required this.photoUri,
    required this.odometer,
    required this.odometerUnit,
    required this.driverId,
    required this.isActive,
    required this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Legacy `mapVehicle` over a `SELECT * FROM vehicles` row.
  factory Vehicle.fromRow(QueryRow r) => Vehicle(
    id: r.read<int>('id'),
    name: r.read<String?>('name'),
    make: r.read<String>('make'),
    model: r.read<String>('model'),
    year: r.data['year'] is int ? r.data['year'] as int : null,
    plate: r.read<String?>('license_plate'),
    vehicleType: r.read<String?>('vehicle_type') ?? 'Car',
    fuelType: r.read<String?>('fuel_type'),
    isPluginHybrid: r.data['is_plugin'] == 1,
    hasAdblue: r.data['has_adblue'] == 1,
    photoUri: r.read<String?>('photo_uri'),
    odometer: r.data['odometer'] as num,
    odometerUnit: OdometerUnit.parse(r.read<String?>('odometer_unit')),
    driverId: r.read<int?>('driver_id'),
    isActive: r.data['is_active'] == 1,
    notes: r.read<String?>('notes'),
    createdAt: r.read<String>('created_at'),
    updatedAt: r.read<String>('updated_at'),
  );

  final int id;
  final String? name;
  final String make;
  final String model;
  final int? year;
  final String? plate;
  final String vehicleType;
  final String? fuelType;
  final bool isPluginHybrid;
  final bool hasAdblue;
  final String? photoUri;

  /// INTEGER column, but legacy wrote JS numbers: a decimal reading is
  /// stored as REAL, so this is a [num].
  final num odometer;
  final OdometerUnit odometerUnit;
  final int? driverId;
  final bool isActive;
  final String? notes;
  final String createdAt;
  final String updatedAt;

  /// Legacy `displayName`: name, else "make model", else 'My Vehicle'.
  String get displayName {
    final n = name?.trim() ?? '';
    if (n.isNotEmpty) return n;
    final mm = [make.trim(), model.trim()].where((s) => s.isNotEmpty).join(' ');
    return mm.isNotEmpty ? mm : 'My Vehicle';
  }
}

/// Input for [VehicleRepository.create] (legacy `VehicleInput`).
class NewVehicle {
  const NewVehicle({
    required this.make,
    required this.model,
    this.name,
    this.year,
    this.plate,
    this.vehicleType,
    this.fuelType,
    this.isPluginHybrid = false,
    this.hasAdblue = false,
    this.photoUri,
    this.odometer,
    this.odometerUnit,
    this.driverId,
    this.isActive = true,
    this.notes,
  });

  final String make;
  final String model;
  final String? name;

  /// String or number, as typed in the form (legacy `toIntYear`).
  final Object? year;
  final String? plate;
  final String? vehicleType;
  final String? fuelType;
  final bool isPluginHybrid;
  final bool hasAdblue;
  final String? photoUri;
  final num? odometer;
  final OdometerUnit? odometerUnit;
  final int? driverId;
  final bool isActive;
  final String? notes;
}

/// Input for [VehicleRepository.update]. A field left null is kept; pass
/// `Patch(value)` (including `Patch(null)`) to change it. This is the legacy
/// `undefined` vs `null` distinction.
class VehiclePatch {
  const VehiclePatch({
    this.make,
    this.model,
    this.name,
    this.year,
    this.plate,
    this.vehicleType,
    this.fuelType,
    this.isPluginHybrid,
    this.hasAdblue,
    this.photoUri,
    this.odometer,
    this.odometerUnit,
    this.driverId,
    this.isActive,
    this.notes,
  });

  final String? make;
  final String? model;
  final Patch<String?>? name;
  final Patch<Object?>? year;
  final Patch<String?>? plate;
  final Patch<String?>? vehicleType;
  final Patch<String?>? fuelType;
  final Patch<bool?>? isPluginHybrid;

  /// Legacy used `??` here, so null keeps the current value.
  final bool? hasAdblue;
  final Patch<String?>? photoUri;

  /// Legacy used `!= null`: null keeps the current value.
  final num? odometer;
  final OdometerUnit? odometerUnit;
  final Patch<int?>? driverId;
  final Patch<bool?>? isActive;
  final Patch<String?>? notes;
}

/// Tables whose rows carry an odometer reading (legacy `OdometerSourceTable`).
enum OdometerSource { fuelLogs, expenses, maintenanceRecords, readings }

extension on OdometerSource {
  String get table => switch (this) {
    OdometerSource.fuelLogs => 'fuel_logs',
    OdometerSource.expenses => 'expenses',
    OdometerSource.maintenanceRecords => 'maintenance_records',
    OdometerSource.readings => 'readings',
  };
}

class VehicleRepository {
  VehicleRepository(this._db);
  final AppDatabase _db;

  Future<List<Vehicle>> all() async {
    final rows = await _db
        .customSelect('SELECT * FROM vehicles ORDER BY id ASC')
        .get();
    return rows.map(Vehicle.fromRow).toList();
  }

  Future<Vehicle?> byId(int id) async {
    final row = await _db
        .customSelect(
          'SELECT * FROM vehicles WHERE id = ?',
          variables: [Variable.withInt(id)],
        )
        .getSingleOrNull();
    return row == null ? null : Vehicle.fromRow(row);
  }

  /// Legacy `getPrimaryVehicle`: the oldest vehicle.
  Future<Vehicle?> primary() async {
    final list = await all();
    return list.isEmpty ? null : list.first;
  }

  Future<Vehicle?> create(NewVehicle input) async {
    final make = _orNull(input.make.trim()) ?? 'myMovo';
    final model = _orNull(input.model.trim()) ?? 'My Vehicle';
    final id = await _db.customInsert(
      '''INSERT INTO vehicles
           (name, make, model, year, license_plate, vehicle_type, fuel_type, is_plugin, has_adblue, photo_uri, odometer, odometer_unit, driver_id, is_active, notes)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)''',
      variables: _vars([
        _orNull(input.name?.trim()),
        make,
        model,
        toIntYear(input.year),
        _orNull(input.plate?.trim()),
        _orNull(input.vehicleType) ?? 'Car',
        _orNull(input.fuelType?.trim()),
        input.isPluginHybrid ? 1 : 0,
        isDieselFuel(input.fuelType) && input.hasAdblue ? 1 : 0,
        _orNull(input.photoUri),
        input.odometer ?? 0,
        (input.odometerUnit ?? OdometerUnit.km).name,
        input.driverId,
        input.isActive ? 1 : 0,
        _orNull(input.notes?.trim()),
      ]),
    );
    return byId(id);
  }

  Future<Vehicle?> update(int id, VehiclePatch input) async {
    final current = await byId(id);
    if (current == null) return null;

    T keep<T>(Patch<T>? p, T current) => p == null ? current : p.value;
    // Legacy `x || null`: empty strings clear. Update does not trim (legacy).
    String? orNull(Patch<String?>? p, String? current) =>
        p == null ? current : _orNull(p.value);
    int flag(Patch<bool?>? p, bool current) =>
        (p == null ? current : p.value ?? false) ? 1 : 0;

    final make =
        _orNull(input.make?.trim()) ?? _orNull(current.make) ?? 'myMovo';
    final model =
        _orNull(input.model?.trim()) ?? _orNull(current.model) ?? 'My Vehicle';
    final fuelType = orNull(input.fuelType, current.fuelType);

    await _db.customUpdate(
      '''UPDATE vehicles SET
           name = ?, make = ?, model = ?, year = ?, license_plate = ?,
           vehicle_type = ?, fuel_type = ?, is_plugin = ?, has_adblue = ?,
           photo_uri = ?, odometer = ?, odometer_unit = ?, driver_id = ?,
           is_active = ?, notes = ?, updated_at = datetime('now')
         WHERE id = ?''',
      variables: _vars([
        orNull(input.name, current.name),
        make,
        model,
        input.year == null ? current.year : toIntYear(input.year!.value),
        orNull(input.plate, current.plate),
        input.vehicleType == null
            ? current.vehicleType
            : _orNull(input.vehicleType!.value) ?? 'Car',
        fuelType,
        flag(input.isPluginHybrid, current.isPluginHybrid),
        isDieselFuel(fuelType) && (input.hasAdblue ?? current.hasAdblue)
            ? 1
            : 0,
        orNull(input.photoUri, current.photoUri),
        input.odometer ?? current.odometer,
        (input.odometerUnit ?? current.odometerUnit).name,
        keep(input.driverId, current.driverId),
        flag(input.isActive, current.isActive),
        orNull(input.notes, current.notes),
        id,
      ]),
    );
    return byId(id);
  }

  /// Child rows go with it through `ON DELETE CASCADE` (foreign_keys is on).
  Future<void> delete(int id) =>
      _db.customStatement('DELETE FROM vehicles WHERE id = ?', [id]);

  /// Legacy `updateVehicleOdometer`: only ever moves the odometer forward.
  Future<void> raiseOdometer(int vehicleId, num? odometer) async {
    if (odometer == null) return;
    await _db.customStatement(
      '''UPDATE vehicles
         SET odometer = MAX(odometer, ?), updated_at = datetime('now')
         WHERE id = ?''',
      [odometer, vehicleId],
    );
  }

  /// Legacy `setVehicleOdometer`: sets it outright (null is 0).
  Future<void> setOdometer(int vehicleId, num? odometer) => _db.customStatement(
    '''UPDATE vehicles SET odometer = ?, updated_at = datetime('now')
           WHERE id = ?''',
    [odometer ?? 0, vehicleId],
  );

  /// Legacy `syncVehicleOdometer`: the vehicle's odometer becomes the
  /// highest of itself and every log's reading.
  Future<void> syncOdometer(int vehicleId) async {
    final vehicle = await byId(vehicleId);
    if (vehicle == null) return;
    var max = vehicle.odometer;
    for (final source in OdometerSource.values) {
      final latest = await _maxOdometer(source, vehicleId);
      if (latest != null && latest > max) max = latest;
    }
    await setOdometer(vehicleId, max);
  }

  /// Legacy `getLatestOdometerReading`: highest known reading across the
  /// vehicle and its logs, optionally ignoring the row being edited. Null
  /// when nothing above 0 is known.
  Future<num?> latestOdometer(
    int vehicleId, {
    ({OdometerSource source, int id})? exclude,
  }) async {
    final vehicle = await byId(vehicleId);
    num max = vehicle?.odometer ?? 0;
    for (final source in OdometerSource.values) {
      final latest = await _maxOdometer(
        source,
        vehicleId,
        skipId: exclude?.source == source ? exclude!.id : -1,
      );
      if (latest != null && latest > max) max = latest;
    }
    return max > 0 ? max : null;
  }

  Future<num?> _maxOdometer(
    OdometerSource source,
    int vehicleId, {
    int skipId = -1,
  }) async {
    final row = await _db
        .customSelect(
          '''SELECT MAX(odometer) AS latest FROM ${source.table}
             WHERE vehicle_id = ? AND odometer IS NOT NULL AND id != ?''',
          variables: [Variable.withInt(vehicleId), Variable.withInt(skipId)],
        )
        .getSingle();
    return row.data['latest'] as num?;
  }

  /// Legacy `hasLogRecords`: locks the manual odometer field on the form.
  Future<bool> hasLogRecords(int vehicleId) async {
    for (final source in OdometerSource.values) {
      final row = await _db
          .customSelect(
            'SELECT id FROM ${source.table} WHERE vehicle_id = ? LIMIT 1',
            variables: [Variable.withInt(vehicleId)],
          )
          .getSingleOrNull();
      if (row != null) return true;
    }
    return false;
  }

  /// Legacy `vehicleRecordCount`: primary records only, not line items.
  Future<int> recordCount(int vehicleId) async {
    var count = 0;
    for (final table in const [
      'fuel_logs',
      'expenses',
      'maintenance_records',
      'reminders',
      'readings',
      'routes',
      'checklist_runs',
      'incomes',
      'insurance_policies',
      'maintenance_schedules',
    ]) {
      final row = await _db
          .customSelect(
            'SELECT COUNT(*) AS count FROM $table WHERE vehicle_id = ?',
            variables: [Variable.withInt(vehicleId)],
          )
          .getSingle();
      count += row.read<int>('count');
    }
    return count;
  }

  /// Legacy `getVehicleDriverIds`: assignment-table ids, falling back to the
  /// single-driver column for vehicles that predate the table.
  Future<List<int>> driverIds(int vehicleId) async {
    final rows = await _db
        .customSelect(
          '''SELECT driver_id FROM vehicle_drivers
             WHERE vehicle_id = ? ORDER BY driver_id ASC''',
          variables: [Variable.withInt(vehicleId)],
        )
        .get();
    if (rows.isNotEmpty) {
      return [for (final r in rows) r.read<int>('driver_id')];
    }
    final vehicle = await byId(vehicleId);
    return vehicle?.driverId == null ? const [] : [vehicle!.driverId!];
  }

  /// Legacy `setVehicleDrivers`: replaces the list; the first driver is
  /// mirrored into `vehicles.driver_id` for single-driver readers.
  Future<void> setDrivers(int vehicleId, List<int> driverIds) {
    final unique = driverIds.toSet().toList();
    return _db.transaction(() async {
      await _db.customStatement(
        'DELETE FROM vehicle_drivers WHERE vehicle_id = ?',
        [vehicleId],
      );
      for (final driverId in unique) {
        await _db.customStatement(
          'INSERT OR IGNORE INTO vehicle_drivers (vehicle_id, driver_id) VALUES (?, ?)',
          [vehicleId, driverId],
        );
      }
      await _db.customStatement(
        '''UPDATE vehicles SET driver_id = ?, updated_at = datetime('now')
           WHERE id = ?''',
        [unique.isEmpty ? null : unique.first, vehicleId],
      );
    });
  }

  /// Legacy `getVehicleDriverNames`, sorted case-insensitively.
  Future<List<String>> driverNames(int vehicleId) async {
    final rows = await _db
        .customSelect(
          '''SELECT d.name AS name
             FROM vehicle_drivers vd
             JOIN drivers d ON d.id = vd.driver_id
             WHERE vd.vehicle_id = ?
             ORDER BY d.name COLLATE NOCASE ASC''',
          variables: [Variable.withInt(vehicleId)],
        )
        .get();
    if (rows.isNotEmpty) return [for (final r in rows) r.read<String>('name')];
    final vehicle = await byId(vehicleId);
    if (vehicle?.driverId == null) return const [];
    final driver = await _db
        .customSelect(
          'SELECT name FROM drivers WHERE id = ?',
          variables: [Variable.withInt(vehicle!.driverId!)],
        )
        .getSingleOrNull();
    return driver == null ? const [] : [driver.read<String>('name')];
  }
}

/// Legacy `toIntYear`: blank → null, else the number truncated, else null.
int? toIntYear(Object? value) {
  if (value == null || value == '') return null;
  final parsed = value is num ? value : num.tryParse('$value'.trim());
  if (parsed == null || !parsed.isFinite) return null;
  return parsed.truncate();
}

String? _orNull(String? s) => s == null || s.isEmpty ? null : s;

List<Variable> _vars(List<Object?> values) => [
  for (final v in values) Variable(v),
];
