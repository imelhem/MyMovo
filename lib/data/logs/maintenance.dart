// Port of legacy-rn/src/db/maintenance.ts.
import 'package:drift/drift.dart' show QueryRow, Variable;

import '../db/database.dart' show AppDatabase;
import '../sql.dart';
import '../vehicles/vehicles.dart';
import 'line_items.dart';

enum MaintenanceKind {
  preventive,
  corrective,
  other;

  /// Legacy `toMaintenanceKind`: anything unknown is `other`.
  static MaintenanceKind parse(String? value) => switch (value) {
    'preventive' => preventive,
    'corrective' => corrective,
    _ => other,
  };
}

typedef MaintenanceItem = ({String serviceType, num amount});

/// Legacy `computeTotal`: an explicit non-negative total wins, else
/// parts + labour.
num maintenanceTotal({num? partsCost, num? laborCost, num? totalCost}) =>
    totalCost != null && totalCost >= 0
    ? totalCost
    : (partsCost ?? 0) + (laborCost ?? 0);

class MaintenanceRecord {
  const MaintenanceRecord({
    required this.id,
    required this.vehicleId,
    required this.date,
    required this.time,
    required this.title,
    required this.type,
    required this.serviceType,
    required this.items,
    required this.description,
    required this.cost,
    required this.partsCost,
    required this.laborCost,
    required this.totalCost,
    required this.discount,
    required this.odometer,
    required this.locationId,
    required this.driverId,
    required this.paymentMethod,
    required this.notes,
    required this.attachments,
    required this.createdAt,
  });

  /// Legacy `mapMaintenance`.
  factory MaintenanceRecord.fromRow(QueryRow r, List<MaintenanceItem> items) {
    final d = r.data;
    final parts = d['parts_cost'] as num? ?? 0;
    final labor = d['labor_cost'] as num? ?? 0;
    final total = maintenanceTotal(
      partsCost: parts,
      laborCost: labor,
      totalCost: d['total_cost'] as num?,
    );
    // Legacy `service_type || type || 'Other'`: empty strings fall through.
    final primary = [
      d['service_type'] as String?,
      d['type'] as String?,
    ].firstWhere((s) => s != null && s.isNotEmpty, orElse: () => 'Other')!;
    return MaintenanceRecord(
      id: d['id'] as int,
      vehicleId: d['vehicle_id'] as int,
      date: d['date'] as String,
      time: d['time'] as String?,
      title: d['title'] as String?,
      type: MaintenanceKind.parse(d['type'] as String?),
      serviceType: primary,
      items: primaryFirst(
        primary,
        items,
        (i) => i.serviceType,
        (name) => (serviceType: name, amount: 0),
      ),
      description: d['description'] as String?,
      cost: d['cost'] as num? ?? total,
      partsCost: parts,
      laborCost: labor,
      totalCost: total,
      discount: d['discount'] as num? ?? 0,
      odometer: d['odometer'] as num?,
      locationId: d['location_id'] as int?,
      driverId: d['driver_id'] as int?,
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
  final String? title;
  final MaintenanceKind type;
  final String serviceType;

  /// Primary first, then the others in name order.
  final List<MaintenanceItem> items;
  final String? description;
  final num cost;
  final num partsCost;
  final num laborCost;
  final num totalCost;
  final num discount;
  final num? odometer;
  final int? locationId;
  final int? driverId;
  final String? paymentMethod;
  final String? notes;
  final String? attachments;
  final String createdAt;

  List<String> get serviceTypes => [for (final i in items) i.serviceType];
}

class MaintenanceInput {
  const MaintenanceInput({
    required this.vehicleId,
    required this.date,
    required this.serviceType,
    required this.description,
    required this.cost,
    this.time,
    this.title,
    this.type = MaintenanceKind.other,
    this.serviceTypes = const [],
    this.items = const [],
    this.partsCost,
    this.laborCost,
    this.totalCost,
    this.discount,
    this.odometer,
    this.locationId,
    this.driverId,
    this.paymentMethod,
    this.notes,
    this.attachments,
  });

  final int vehicleId;
  final String date;
  final String? time;
  final String? title;
  final MaintenanceKind type;
  final String serviceType;
  final List<String> serviceTypes;
  final List<MaintenanceItem> items;
  final String? description;
  final num cost;
  final num? partsCost;
  final num? laborCost;
  final num? totalCost;
  final num? discount;
  final num? odometer;
  final int? locationId;
  final int? driverId;

  /// Unlike expenses, update overwrites this even when null (legacy).
  final String? paymentMethod;
  final String? notes;
  final String? attachments;
}

/// Legacy `normalizeItems` for maintenance (see [normalizeLineItems]).
List<MaintenanceItem> normalizeMaintenanceItems(
  String serviceType, {
  List<String> serviceTypes = const [],
  List<MaintenanceItem> items = const [],
}) => [
  for (final i in normalizeLineItems(
    serviceType,
    extraNames: serviceTypes,
    items: [for (final i in items) (name: i.serviceType, amount: i.amount)],
  ))
    (serviceType: i.name, amount: i.amount),
];

class MaintenanceRepository {
  MaintenanceRepository(this._db) : _vehicles = VehicleRepository(_db);
  final AppDatabase _db;
  final VehicleRepository _vehicles;

  Future<List<MaintenanceRecord>> list(
    int? vehicleId, {
    DateBounds? bounds,
  }) async {
    final rows = await _db.customSelect(
      '''SELECT * FROM maintenance_records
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
    return _withItems(rows);
  }

  Future<MaintenanceRecord?> byId(int id) async {
    final row = await _db
        .customSelect(
          'SELECT * FROM maintenance_records WHERE id = ?',
          variables: [Variable.withInt(id)],
        )
        .getSingleOrNull();
    if (row == null) return null;
    return (await _withItems([row])).single;
  }

  Future<MaintenanceRecord> create(MaintenanceInput input) =>
      withLogTransaction(_db, () async {
        final items = _items(input);
        final id = await _db.customInsert(
          '''INSERT INTO maintenance_records
               (vehicle_id, date, time, title, type, service_type, description, cost, parts_cost, labor_cost, total_cost, discount, odometer, location_id, driver_id, payment_method, notes, attachments)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)''',
          variables: sqlArgs(_columns(input, items)),
        );
        await _writeItems(id, items);
        await _vehicles.syncOdometer(input.vehicleId);
        return _readBack(id);
      });

  /// Throws [LogNotFoundException] if the record was deleted meanwhile.
  Future<MaintenanceRecord> update(int id, MaintenanceInput input) =>
      withLogTransaction(_db, () async {
        final items = _items(input);
        final changed = await _db.customUpdate(
          '''UPDATE maintenance_records
             SET vehicle_id = ?, date = ?, time = ?, title = ?, type = ?, service_type = ?, description = ?,
                 cost = ?, parts_cost = ?, labor_cost = ?, total_cost = ?, discount = ?, odometer = ?,
                 location_id = ?, driver_id = ?, payment_method = ?, notes = ?, attachments = ?
             WHERE id = ?''',
          variables: sqlArgs([..._columns(input, items), id]),
        );
        if (changed != 1) throw LogNotFoundException();
        await _writeItems(id, items);
        await _vehicles.syncOdometer(input.vehicleId);
        return _readBack(id);
      });

  Future<void> delete(int id) async {
    final record = await byId(id);
    await _db.customStatement(
      'DELETE FROM maintenance_items WHERE maintenance_id = ?',
      [id],
    );
    await _db.customStatement('DELETE FROM maintenance_records WHERE id = ?', [
      id,
    ]);
    if (record != null) await _vehicles.syncOdometer(record.vehicleId);
  }

  List<MaintenanceItem> _items(MaintenanceInput input) =>
      normalizeMaintenanceItems(
        input.serviceType,
        serviceTypes: input.serviceTypes,
        items: input.items,
      );

  List<Object?> _columns(MaintenanceInput input, List<MaintenanceItem> items) {
    final parts = input.partsCost ?? 0;
    final labor = input.laborCost ?? 0;
    return [
      input.vehicleId,
      input.date,
      input.time,
      input.title,
      input.type.name,
      items.isNotEmpty
          ? items.first.serviceType
          : cleanItemName(input.serviceType),
      input.description,
      input.cost,
      parts,
      labor,
      maintenanceTotal(
        partsCost: parts,
        laborCost: labor,
        totalCost: input.totalCost,
      ),
      input.discount ?? 0,
      input.odometer,
      input.locationId,
      input.driverId,
      input.paymentMethod,
      input.notes,
      input.attachments,
    ];
  }

  Future<void> _writeItems(int id, List<MaintenanceItem> items) async {
    await _db.customStatement(
      'DELETE FROM maintenance_items WHERE maintenance_id = ?',
      [id],
    );
    for (final item in items) {
      await _db.customStatement(
        'INSERT OR IGNORE INTO maintenance_items (maintenance_id, service_type, amount) VALUES (?, ?, ?)',
        [id, item.serviceType, item.amount],
      );
    }
  }

  Future<List<MaintenanceRecord>> _withItems(List<QueryRow> rows) async {
    final ids = [for (final r in rows) r.read<int>('id')];
    final byRecord = <int, List<MaintenanceItem>>{};
    for (var offset = 0; offset < ids.length; offset += itemQueryBatchSize) {
      final batch = ids.skip(offset).take(itemQueryBatchSize).toList();
      final items = await _db.customSelect(
        '''SELECT maintenance_id, service_type, amount FROM maintenance_items
               WHERE maintenance_id IN (${List.filled(batch.length, '?').join(', ')})
               ORDER BY service_type COLLATE NOCASE ASC''',
        variables: sqlArgs(batch),
      ).get();
      for (final i in items) {
        byRecord.putIfAbsent(i.read<int>('maintenance_id'), () => []).add((
          serviceType: i.read<String>('service_type'),
          amount: i.data['amount'] as num? ?? 0,
        ));
      }
    }
    return [
      for (final r in rows)
        MaintenanceRecord.fromRow(r, byRecord[r.read<int>('id')] ?? const []),
    ];
  }

  Future<MaintenanceRecord> _readBack(int id) async {
    final saved = await byId(id);
    if (saved == null) throw StateError('Log could not be read after saving');
    return saved;
  }
}
