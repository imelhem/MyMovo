// Port of legacy-rn/src/db/fleet.ts.
import '../db/database.dart' show AppDatabase;
import '../sql.dart';
import '../vehicles/vehicles.dart' show OdometerUnit;

class FleetRow {
  const FleetRow({
    required this.vehicleId,
    required this.name,
    required this.make,
    required this.model,
    required this.vehicleType,
    required this.odometer,
    required this.odometerUnit,
    required this.driverId,
    required this.driverName,
    required this.driverNames,
    required this.periodSpend,
    required this.periodIncome,
    required this.periodFuel,
    required this.periodService,
    required this.periodExpense,
    required this.totalSpend,
    required this.totalIncome,
    required this.fuelCount,
    required this.serviceCount,
    required this.openReminders,
    required this.lastServiceDate,
    required this.incomePerUnit,
    required this.costPerUnit,
  });

  final int vehicleId;
  final String? name;
  final String make;
  final String model;
  final String vehicleType;
  final num odometer;
  final OdometerUnit odometerUnit;
  final int? driverId;
  final String? driverName;

  /// Every driver linked to the vehicle (a vehicle can be shared).
  final List<String> driverNames;
  final num periodSpend;
  final num periodIncome;
  final num periodFuel;
  final num periodService;
  final num periodExpense;
  final num totalSpend;
  final num totalIncome;
  final int fuelCount;
  final int serviceCount;
  final int openReminders;
  final String? lastServiceDate;
  final num incomePerUnit;
  final num costPerUnit;
}

typedef FleetTotals = ({
  int vehicles,
  num periodSpend,
  num periodIncome,
  num net,
  int openReminders,
  num totalSpend,
  num totalIncome,
});

typedef FleetDriverEntry = ({
  int driverId,
  String name,
  int vehicles,
  num periodIncome,
  num periodSpend,
});

class FleetSummary {
  const FleetSummary({
    required this.rows,
    required this.totals,
    required this.driverRollup,
  });

  final List<FleetRow> rows;
  final FleetTotals totals;
  final List<FleetDriverEntry> driverRollup;
}

/// One month of [FleetRepository.monthlyTotals]. Legacy carried the short
/// month label; the screen formats [month] in its locale instead.
typedef FleetMonthPoint = ({DateTime month, num spend, num income});

class FleetRepository {
  FleetRepository(this._db);
  final AppDatabase _db;

  /// Legacy `getFleetSummary`: spend and income per vehicle for the period
  /// from [fromDate] (null = all time), record counts, open reminders and
  /// the last service date.
  Future<FleetSummary> summary(String? fromDate) async {
    final raw = await _db.customSelect(
      '''SELECT
       v.id AS vehicle_id,
       v.name,
       v.make,
       v.model,
       v.vehicle_type,
       v.odometer,
       v.odometer_unit,
       v.driver_id,
       d.name AS driver_name,
       COALESCE((
         SELECT SUM(cost) FROM fuel_logs f
         WHERE f.vehicle_id = v.id AND (?1 IS NULL OR f.date >= ?1)
       ), 0) + COALESCE((
         SELECT SUM(amount) FROM expenses e
         WHERE e.vehicle_id = v.id AND (?1 IS NULL OR e.date >= ?1)
       ), 0) + COALESCE((
         SELECT SUM(total_cost) FROM maintenance_records m
         WHERE m.vehicle_id = v.id AND (?1 IS NULL OR m.date >= ?1)
       ), 0) AS period_spend,
       COALESCE((
         SELECT SUM(amount) FROM incomes i
         WHERE i.vehicle_id = v.id AND (?1 IS NULL OR i.date >= ?1)
       ), 0) AS period_income,
       COALESCE((
         SELECT SUM(cost) FROM fuel_logs f
         WHERE f.vehicle_id = v.id AND (?1 IS NULL OR f.date >= ?1)
       ), 0) AS period_fuel,
       COALESCE((
         SELECT SUM(total_cost) FROM maintenance_records m
         WHERE m.vehicle_id = v.id AND (?1 IS NULL OR m.date >= ?1)
       ), 0) AS period_service,
       COALESCE((
         SELECT SUM(amount) FROM expenses e
         WHERE e.vehicle_id = v.id AND (?1 IS NULL OR e.date >= ?1)
       ), 0) AS period_expense,
       COALESCE((
         SELECT SUM(cost) FROM fuel_logs f WHERE f.vehicle_id = v.id
       ), 0) + COALESCE((
         SELECT SUM(amount) FROM expenses e WHERE e.vehicle_id = v.id
       ), 0) + COALESCE((
         SELECT SUM(total_cost) FROM maintenance_records m WHERE m.vehicle_id = v.id
       ), 0) AS total_spend,
       COALESCE((
         SELECT SUM(amount) FROM incomes i WHERE i.vehicle_id = v.id
       ), 0) AS total_income,
       (SELECT COUNT(*) FROM fuel_logs f WHERE f.vehicle_id = v.id) AS fuel_count,
       (SELECT COUNT(*) FROM maintenance_records m WHERE m.vehicle_id = v.id) AS service_count,
       (SELECT COUNT(*) FROM reminders r
         WHERE r.vehicle_id = v.id AND r.status = 'pending'
           AND r.id NOT IN (SELECT reminder_id FROM safety_check_plans WHERE reminder_id IS NOT NULL)) AS open_reminders,
       (SELECT MAX(m.date) FROM maintenance_records m WHERE m.vehicle_id = v.id) AS last_service_date,
       (SELECT MIN(f.odometer) FROM fuel_logs f
         WHERE f.vehicle_id = v.id AND f.odometer IS NOT NULL
       ) AS first_odometer
     FROM vehicles v
     LEFT JOIN drivers d ON d.id = v.driver_id
     ORDER BY v.name COLLATE NOCASE ASC, v.make COLLATE NOCASE ASC''',
      variables: sqlArgs([fromDate]),
    ).get();

    // A vehicle can have several drivers, so the rollup and the row labels
    // use every linked driver, not just the legacy primary one.
    final links = await _db.customSelect(
      '''SELECT vd.vehicle_id AS vehicle_id, d.name AS name
     FROM vehicle_drivers vd
     JOIN drivers d ON d.id = vd.driver_id
     ORDER BY d.name COLLATE NOCASE ASC''',
    ).get();
    final driversByVehicle = <int, List<String>>{};
    for (final link in links) {
      driversByVehicle
          .putIfAbsent(link.read<int>('vehicle_id'), () => [])
          .add(link.read<String>('name'));
    }

    final rows = [
      for (final r in raw)
        () {
          num? n(String key) => r.data[key] as num?;
          final odometer = n('odometer') ?? 0;
          final first = n('first_odometer') ?? odometer;
          final used = odometer - first > 0 ? odometer - first : 0;
          final totalSpend = n('total_spend') ?? 0;
          final id = r.read<int>('vehicle_id');
          return FleetRow(
            vehicleId: id,
            name: r.data['name'] as String?,
            make: r.read<String>('make'),
            model: r.read<String>('model'),
            vehicleType: r.data['vehicle_type'] as String? ?? 'Car',
            odometer: odometer,
            odometerUnit: OdometerUnit.parse(
              r.data['odometer_unit'] as String?,
            ),
            driverId: r.data['driver_id'] as int?,
            driverName: r.data['driver_name'] as String?,
            driverNames: driversByVehicle[id] ?? const [],
            periodSpend: n('period_spend') ?? 0,
            periodIncome: n('period_income') ?? 0,
            periodFuel: n('period_fuel') ?? 0,
            periodService: n('period_service') ?? 0,
            periodExpense: n('period_expense') ?? 0,
            totalSpend: totalSpend,
            totalIncome: n('total_income') ?? 0,
            fuelCount: (n('fuel_count') ?? 0).toInt(),
            serviceCount: (n('service_count') ?? 0).toInt(),
            openReminders: (n('open_reminders') ?? 0).toInt(),
            lastServiceDate: r.data['last_service_date'] as String?,
            incomePerUnit: used > 0 ? (n('total_income') ?? 0) / used : 0,
            costPerUnit: used > 0 ? totalSpend / used : 0,
          );
        }(),
    ];

    FleetTotals totals = (
      vehicles: 0,
      periodSpend: 0,
      periodIncome: 0,
      net: 0,
      openReminders: 0,
      totalSpend: 0,
      totalIncome: 0,
    );
    for (final row in rows) {
      totals = (
        vehicles: totals.vehicles + 1,
        periodSpend: totals.periodSpend + row.periodSpend,
        periodIncome: totals.periodIncome + row.periodIncome,
        net: totals.net + row.periodIncome - row.periodSpend,
        openReminders: totals.openReminders + row.openReminders,
        totalSpend: totals.totalSpend + row.totalSpend,
        totalIncome: totals.totalIncome + row.totalIncome,
      );
    }

    // Keyed by name in first-seen order, as the legacy Map.
    final byName = <String, FleetDriverEntry>{};
    for (final row in rows) {
      final names =
          driversByVehicle[row.vehicleId] ??
          (row.driverName != null ? [row.driverName!] : const <String>[]);
      for (final name in names) {
        final e =
            byName[name] ??
            (
              driverId: row.driverId ?? 0,
              name: name,
              vehicles: 0,
              periodIncome: 0,
              periodSpend: 0,
            );
        byName[name] = (
          driverId: e.driverId,
          name: name,
          vehicles: e.vehicles + 1,
          periodIncome: e.periodIncome + row.periodIncome,
          periodSpend: e.periodSpend + row.periodSpend,
        );
      }
    }
    // Array.prototype.sort is stable; List.sort is not.
    final entries = byName.values.toList();
    final rollup = [
      for (final (_, e)
          in ([for (var i = 0; i < entries.length; i++) (i, entries[i])]
            ..sort((a, b) {
              final c = b.$2.periodIncome.compareTo(a.$2.periodIncome);
              return c != 0 ? c : a.$1.compareTo(b.$1);
            })))
        e,
    ];

    return FleetSummary(rows: rows, totals: totals, driverRollup: rollup);
  }

  /// Legacy `getFleetMonthlyTotals`: fleet-wide spend and income for each of
  /// the last [months] months, oldest first.
  Future<List<FleetMonthPoint>> monthlyTotals(
    int months, [
    DateTime? now,
  ]) async {
    final today = now ?? DateTime.now();
    final out = <FleetMonthPoint>[];
    for (var i = months - 1; i >= 0; i--) {
      final d = DateTime(today.year, today.month - i, 1);
      final like = '${d.year}-${d.month.toString().padLeft(2, '0')}%';
      final spend = await _db.customSelect('''SELECT
           COALESCE((SELECT SUM(cost) FROM fuel_logs WHERE date LIKE ?1), 0)
           + COALESCE((SELECT SUM(amount) FROM expenses WHERE date LIKE ?1), 0)
           + COALESCE((SELECT SUM(total_cost) FROM maintenance_records WHERE date LIKE ?1), 0)
           AS total''', variables: sqlArgs([like])).getSingle();
      final income = await _db
          .customSelect(
            'SELECT COALESCE(SUM(amount), 0) AS total FROM incomes WHERE date LIKE ?',
            variables: sqlArgs([like]),
          )
          .getSingle();
      out.add((
        month: d,
        spend: spend.data['total'] as num? ?? 0,
        income: income.data['total'] as num? ?? 0,
      ));
    }
    return out;
  }
}

/// Legacy `unitLabel` (garage.tsx): the short unit in "Cost / {unit}".
String fleetUnitLabel(OdometerUnit unit) => switch (unit) {
  OdometerUnit.mi => 'mi',
  OdometerUnit.hours => 'hr',
  OdometerUnit.km => 'km',
};
