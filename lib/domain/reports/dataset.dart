// Port of legacy-rn/src/reports/dataset.ts: one read pass per table, scoped
// by vehicle and filtered by date, so every tab describes the same slice.
import '../../core/dates.dart';
import '../../data/activity/dashboard.dart' show RangeKey, rangeBounds;
import '../../data/db/database.dart' show AppDatabase;
import '../../data/drivers/drivers.dart';
import '../../data/logs/expenses.dart';
import '../../data/logs/fuel_logs.dart';
import '../../data/logs/incomes.dart';
import '../../data/logs/maintenance.dart';
import '../../data/logs/readings.dart';
import '../../data/logs/routes.dart';
import '../../data/schedules/schedules.dart';
import '../../data/vehicles/vehicles.dart';
import 'series.dart';
import 'types.dart';

class ReportFilter {
  const ReportFilter({
    required this.range,
    required this.customStart,
    required this.customEnd,
    required this.scope,
  });
  final RangeKey range;
  final String customStart;
  final String customEnd;
  final VehicleScope scope;
}

/// Loads the snapshot for one filter selection. A null `bounds` means
/// all time.
Future<ReportDataset> loadReportDataset(
  AppDatabase db,
  ReportFilter filter, {
  List<Vehicle>? cachedVehicles,
  DateTime? now,
}) async {
  final bounds = rangeBounds(
    filter.range,
    filter.customStart.trim(),
    filter.customEnd.trim(),
    now,
  );
  final fleet = cachedVehicles ?? await VehicleRepository(db).all();
  final vehicleId = filter.scope.vehicleId;
  final results = await Future.wait<List<Object>>([
    FuelLogRepository(db).list(vehicleId, bounds: bounds),
    ExpenseRepository(db).list(vehicleId, bounds: bounds),
    MaintenanceRepository(db).list(vehicleId, bounds: bounds),
    IncomeRepository(db).list(vehicleId, bounds: bounds),
    RouteRepository(db).list(vehicleId, bounds: bounds),
    ReadingRepository(db).list(vehicleId, bounds: bounds),
    DriverRepository(db).all(),
    // The loader owns the clock so every report stays pure.
    ScheduleRepository(db).evaluate(
      vehicleId: vehicleId,
      today: isoDate(now ?? DateTime.now()),
      vehicles: fleet,
    ),
  ]);
  return ReportDataset(
    bounds: bounds,
    scope: filter.scope,
    vehicles: [
      for (final v in fleet)
        ReportVehicle(id: v.id, name: v.name, odometerUnit: v.odometerUnit),
    ],
    fuelLogs: [
      for (final r in results[0].cast<FuelLog>())
        if (inRange(r.date, bounds)) r,
    ],
    expenses: [
      for (final r in results[1].cast<Expense>())
        if (inRange(r.date, bounds)) r,
    ],
    services: [
      for (final r in results[2].cast<MaintenanceRecord>())
        if (inRange(r.date, bounds)) r,
    ],
    incomes: [
      for (final r in results[3].cast<Income>())
        if (inRange(r.date, bounds)) r,
    ],
    // A route may record only a start or only an end date.
    routes: [
      for (final r in results[4].cast<Route>())
        if (inRangeCoalesce([r.startDate, r.endDate, r.createdAt], bounds)) r,
    ],
    readings: [
      for (final r in results[5].cast<Reading>())
        if (inRange(r.date, bounds)) r,
    ],
    drivers: results[6].cast<Driver>(),
    schedules: results[7].cast(),
  );
}
