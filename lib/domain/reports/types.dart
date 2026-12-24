// Port of legacy-rn/src/reports/types.ts: the Reports Center contract.
//
// Every report is a pure function `(dataset) => ReportResult`: no database,
// no formatting, no i18n. Under an All-vehicles scope distance and
// per-distance rates are never summed across units: such widgets carry a
// `byUnit` breakdown instead.
import '../../data/drivers/drivers.dart';
import '../../data/logs/expenses.dart';
import '../../data/logs/fuel_logs.dart';
import '../../data/logs/incomes.dart';
import '../../data/logs/maintenance.dart';
import '../../data/logs/readings.dart';
import '../../data/logs/routes.dart';
import '../../data/schedules/schedule_engine.dart';
import '../../data/sql.dart' show DateBounds;
import '../../data/vehicles/vehicles.dart' show OdometerUnit;

export '../../data/sql.dart' show DateBounds;
export '../../data/vehicles/vehicles.dart' show OdometerUnit;

class ReportVehicle {
  const ReportVehicle({
    required this.id,
    required this.name,
    required this.odometerUnit,
  });
  final int id;

  /// Nullable in the schema; reports fall back to a translated placeholder.
  final String? name;
  final OdometerUnit odometerUnit;
}

/// Which vehicles a report covers: one vehicle id, or null for all.
class VehicleScope {
  const VehicleScope.all() : vehicleId = null;
  const VehicleScope.vehicle(int id) : vehicleId = id;
  final int? vehicleId;
  bool get isAll => vehicleId == null;

  @override
  bool operator ==(Object other) =>
      other is VehicleScope && other.vehicleId == vehicleId;
  @override
  int get hashCode => vehicleId.hashCode;
}

/// Everything a report needs, already scoped to the vehicle(s) and filtered
/// to the dates. `bounds` is null for "all time".
class ReportDataset {
  const ReportDataset({
    required this.bounds,
    required this.scope,
    required this.vehicles,
    this.fuelLogs = const [],
    this.expenses = const [],
    this.services = const [],
    this.incomes = const [],
    this.routes = const [],
    this.readings = const [],
    this.drivers = const [],
    this.schedules = const [],
  });

  final DateBounds? bounds;
  final VehicleScope scope;

  /// All vehicles, not only the scoped ones, so a unit lookup always works.
  final List<ReportVehicle> vehicles;
  final List<FuelLog> fuelLogs;
  final List<Expense> expenses;
  final List<MaintenanceRecord> services;
  final List<Income> incomes;
  final List<Route> routes;
  final List<Reading> readings;

  /// For name resolution only.
  final List<Driver> drivers;

  /// Recurring plans with their derived status; never date-filtered.
  final List<EvaluatedSchedule> schedules;
}

/// How the UI formats and colours a number.
enum MetricKind {
  money,
  count,
  distance,
  efficiency,
  electricConsumption,
  pricePerVolume,
  pricePerDistance,
  days,
  volume,
}

/// One unit group of a per-distance widget. `unit` is null for legacy's
/// `'volume'` group.
class UnitBreakdown {
  const UnitBreakdown({
    required this.unit,
    required this.value,
    required this.vehicleCount,
  });
  final OdometerUnit? unit;
  final double? value;
  final int vehicleCount;

  @override
  bool operator ==(Object other) =>
      other is UnitBreakdown &&
      other.unit == unit &&
      other.value == value &&
      other.vehicleCount == vehicleCount;
  @override
  int get hashCode => Object.hash(unit, value, vehicleCount);
  @override
  String toString() => 'UnitBreakdown($unit, $value, $vehicleCount)';
}

/// Legacy `Widget`: one KPI tile.
class ReportWidget {
  const ReportWidget({
    required this.key,
    required this.kind,
    required this.value,
    this.byUnit,
    this.secondaryKey,
    this.secondaryValue,
  });

  /// Stable id, also the i18n key suffix.
  final String key;
  final MetricKind kind;

  /// Primary figure, or null for "no data".
  final double? value;
  final List<UnitBreakdown>? byUnit;
  final String? secondaryKey;
  final double? secondaryValue;

  @override
  String toString() => 'ReportWidget($key, $kind, $value, $byUnit)';
}

typedef BarPoint = ({String label, double value});
typedef LinePoint = ({double x, double y});
typedef Slice = ({String label, double value});

class ChartSeries {
  const ChartSeries({required this.nameKey, required this.points});

  /// i18n key for the legend entry.
  final String nameKey;
  final List<BarPoint> points;
}

/// A chart: data plus enough metadata to render it.
sealed class ChartSpec {
  const ChartSpec(this.key);
  final String key;
}

class BarChartSpec extends ChartSpec {
  const BarChartSpec(super.key, this.series);
  final List<ChartSeries> series;
}

class LineChartSpec extends ChartSpec {
  const LineChartSpec(super.key, this.points, {this.unitKey});
  final List<LinePoint> points;

  /// i18n key for the y-axis unit suffix, e.g. `reports.units.perKm`.
  final String? unitKey;
}

class DonutChartSpec extends ChartSpec {
  const DonutChartSpec(super.key, this.slices);
  final List<Slice> slices;
}

class ReportResult {
  const ReportResult({required this.widgets, required this.charts});
  final List<ReportWidget> widgets;
  final List<ChartSpec> charts;

  ReportWidget widget(String key) => widgets.firstWhere((w) => w.key == key);
  ChartSpec chart(String key) => charts.firstWhere((c) => c.key == key);
}

/// The 8 Reports Center tabs, in order.
enum ReportTab {
  general,
  refueling,
  expense,
  income,
  service,
  route,
  reading,
  maintenance,
}
