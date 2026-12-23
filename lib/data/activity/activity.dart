// Port of legacy-rn/src/db/activity.ts: the merged, newest-first record
// timeline the Garage dashboard and log lists show.
import '../checklists/checklists.dart';
import '../db/database.dart' show AppDatabase;
import '../drivers/drivers.dart';
import '../logs/expenses.dart';
import '../logs/fuel_logs.dart';
import '../logs/incomes.dart';
import '../logs/maintenance.dart';
import '../logs/readings.dart';
import '../logs/routes.dart';
import '../reminders/reminders.dart';
import '../vehicles/vehicles.dart';

/// Legacy `ACTIVITY_KINDS`, in legacy order. The names are the legacy
/// `kind` strings (used in routes and translation keys).
enum ActivityKind {
  fuel,
  expense,
  service,
  reminder,
  reading,
  route,
  checklist,
  income,
}

/// One timeline row (legacy `TimelineItem`).
sealed class TimelineItem {
  const TimelineItem({this.searchText = ''});

  /// Vehicle, driver and place names, for search (legacy `searchText`).
  final String searchText;

  ActivityKind get kind;
  int get id;

  /// The underlying record (legacy `activityRecord`).
  Object get record;

  /// 'YYYY-MM-DD HH:MM' (legacy `activityDateTime`).
  String get dateTime;

  /// Legacy `activityDate`.
  String get date => dateTime.substring(0, 10);

  int? get driverId => null;
  List<int?> get placeIds => const [];

  TimelineItem withSearchText(String text);

  /// Legacy `activityEditRoute`, as a go_router location.
  String get editLocation => switch (kind) {
    ActivityKind.fuel => '/fuel-log-form?id=$id',
    ActivityKind.expense => '/expense-form?id=$id',
    ActivityKind.service => '/maintenance-form?id=$id',
    ActivityKind.reminder => '/reminder-form?id=$id',
    ActivityKind.reading => '/reading-form?id=$id',
    ActivityKind.route => '/route-form?id=$id',
    ActivityKind.checklist => '/checklist-run?runId=$id',
    ActivityKind.income => '/income-form?id=$id',
  };

  /// Legacy `activityViewRoute`: reminders open in the reminders tab.
  String get viewLocation => switch (this) {
    final ReminderItem r =>
      '/maintenance/reminders?reminderId=${r.reminder.id}&vehicleId=${r.reminder.vehicleId}',
    _ => '/log-view?kind=${kind.name}&id=$id',
  };
}

String _at(String date, String? time) => '$date ${time ?? '00:00'}';

final class FuelItem extends TimelineItem {
  const FuelItem(this.log, {super.searchText});
  final FuelLog log;
  @override
  ActivityKind get kind => ActivityKind.fuel;
  @override
  int get id => log.id;
  @override
  Object get record => log;
  @override
  String get dateTime => _at(log.date, log.time);
  @override
  FuelItem withSearchText(String text) => FuelItem(log, searchText: text);
}

final class ExpenseItemRow extends TimelineItem {
  const ExpenseItemRow(this.expense, {super.searchText});
  final Expense expense;
  @override
  ActivityKind get kind => ActivityKind.expense;
  @override
  int get id => expense.id;
  @override
  Object get record => expense;
  @override
  String get dateTime => _at(expense.date, expense.time);
  @override
  int? get driverId => expense.driverId;
  @override
  List<int?> get placeIds => [expense.locationId];
  @override
  ExpenseItemRow withSearchText(String text) =>
      ExpenseItemRow(expense, searchText: text);
}

final class ServiceItem extends TimelineItem {
  const ServiceItem(this.service, {super.searchText});
  final MaintenanceRecord service;
  @override
  ActivityKind get kind => ActivityKind.service;
  @override
  int get id => service.id;
  @override
  Object get record => service;
  @override
  String get dateTime => _at(service.date, service.time);
  @override
  int? get driverId => service.driverId;
  @override
  List<int?> get placeIds => [service.locationId];
  @override
  ServiceItem withSearchText(String text) =>
      ServiceItem(service, searchText: text);
}

final class ReminderItem extends TimelineItem {
  const ReminderItem(this.reminder, {super.searchText});
  final Reminder reminder;
  @override
  ActivityKind get kind => ActivityKind.reminder;
  @override
  int get id => reminder.id;
  @override
  Object get record => reminder;

  /// When it was created, not its (future) due date (legacy).
  @override
  String get dateTime => localCreationTime(reminder.createdAt);
  @override
  ReminderItem withSearchText(String text) =>
      ReminderItem(reminder, searchText: text);
}

final class ReadingItem extends TimelineItem {
  const ReadingItem(this.reading, {super.searchText});
  final Reading reading;
  @override
  ActivityKind get kind => ActivityKind.reading;
  @override
  int get id => reading.id;
  @override
  Object get record => reading;
  @override
  String get dateTime => _at(reading.date, reading.time);
  @override
  int? get driverId => reading.driverId;
  @override
  ReadingItem withSearchText(String text) =>
      ReadingItem(reading, searchText: text);
}

final class RouteItem extends TimelineItem {
  const RouteItem(this.route, {super.searchText});
  final Route route;
  @override
  ActivityKind get kind => ActivityKind.route;
  @override
  int get id => route.id;
  @override
  Object get record => route;
  @override
  String get dateTime =>
      '${route.endDate ?? route.startDate ?? localCreationTime(route.createdAt).substring(0, 10)} '
      '${route.endTime ?? route.startTime ?? '00:00'}';
  @override
  int? get driverId => route.driverId;
  @override
  List<int?> get placeIds => [route.originPlaceId, route.destPlaceId];
  @override
  RouteItem withSearchText(String text) => RouteItem(route, searchText: text);
}

final class ChecklistItem extends TimelineItem {
  const ChecklistItem(this.run, {super.searchText});
  final ChecklistRun run;
  @override
  ActivityKind get kind => ActivityKind.checklist;
  @override
  int get id => run.id;
  @override
  Object get record => run;
  @override
  String get dateTime => _at(run.date, run.time);
  @override
  ChecklistItem withSearchText(String text) =>
      ChecklistItem(run, searchText: text);
}

final class IncomeItem extends TimelineItem {
  const IncomeItem(this.income, {super.searchText});
  final Income income;
  @override
  ActivityKind get kind => ActivityKind.income;
  @override
  int get id => income.id;
  @override
  Object get record => income;
  @override
  String get dateTime => _at(income.date, income.time);
  @override
  int? get driverId => income.driverId;
  @override
  IncomeItem withSearchText(String text) =>
      IncomeItem(income, searchText: text);
}

/// Legacy `localCreationTime`: a SQLite `datetime('now')` stamp (UTC,
/// 'YYYY-MM-DD HH:MM:SS') as local 'YYYY-MM-DD HH:MM:SS'.
String localCreationTime(String raw) {
  final iso = raw.replaceFirst(' ', 'T');
  final hasZone = RegExp(
    r'(?:Z|[+-]\d{2}:?\d{2})$',
    caseSensitive: false,
  ).hasMatch(iso);
  final parsed = DateTime.tryParse(hasZone ? iso : '${iso}Z');
  if (parsed == null) {
    final s = raw.replaceFirst('T', ' ');
    return s.length > 19 ? s.substring(0, 19) : s;
  }
  final d = parsed.toLocal();
  String two(int v) => v.toString().padLeft(2, '0');
  return '${d.year.toString().padLeft(4, '0')}-${two(d.month)}-${two(d.day)} '
      '${two(d.hour)}:${two(d.minute)}:${two(d.second)}';
}

class ActivityRepository {
  ActivityRepository(this._db);
  final AppDatabase _db;

  /// Legacy `loadActivity`: every record of a vehicle, newest first; ties by
  /// id (descending), then kind name. Schedule-generated reminders are left
  /// out.
  Future<List<TimelineItem>> load(int vehicleId) async {
    final items = <TimelineItem>[
      for (final l in await FuelLogRepository(_db).list(vehicleId)) FuelItem(l),
      for (final e in await ExpenseRepository(_db).list(vehicleId))
        ExpenseItemRow(e),
      for (final m in await MaintenanceRepository(_db).list(vehicleId))
        ServiceItem(m),
      for (final r in await ReminderRepository(_db).list(vehicleId))
        if (r.scheduleId == null) ReminderItem(r),
      for (final r in await ReadingRepository(_db).list(vehicleId))
        ReadingItem(r),
      for (final r in await RouteRepository(_db).list(vehicleId)) RouteItem(r),
      for (final r in await ChecklistRepository(_db).runs(vehicleId))
        ChecklistItem(r),
      for (final i in await IncomeRepository(_db).list(vehicleId))
        IncomeItem(i),
    ];
    final drivers = {
      for (final d in await DriverRepository(_db).all()) d.id: d.name,
    };
    final places = {
      for (final r
          in await _db.customSelect('SELECT id, name FROM data_lists').get())
        r.read<int>('id'): r.read<String>('name'),
    };
    final vehicle = await VehicleRepository(_db).byId(vehicleId);
    final searched = [
      for (final item in items)
        item.withSearchText(
          [
            vehicle?.name,
            vehicle?.make,
            vehicle?.model,
            vehicle?.plate,
            if (item.driverId != null) drivers[item.driverId],
            for (final p in item.placeIds)
              if (p != null) places[p],
          ].where((s) => s != null && s.isNotEmpty).join(' '),
        ),
    ];
    // Stable like JS sort; the comparator is total except for equal kinds.
    final indexed = searched.indexed.toList()
      ..sort((a, b) {
        var c = b.$2.dateTime.compareTo(a.$2.dateTime);
        if (c == 0) c = b.$2.id.compareTo(a.$2.id);
        if (c == 0) c = a.$2.kind.name.compareTo(b.$2.kind.name);
        return c != 0 ? c : a.$1.compareTo(b.$1);
      });
    return [for (final e in indexed) e.$2];
  }

  /// Legacy `deleteActivity`.
  Future<void> delete(TimelineItem item) => switch (item.kind) {
    ActivityKind.fuel => FuelLogRepository(_db).delete(item.id),
    ActivityKind.expense => ExpenseRepository(_db).delete(item.id),
    ActivityKind.service => MaintenanceRepository(_db).delete(item.id),
    ActivityKind.reminder => ReminderRepository(_db).delete(item.id),
    ActivityKind.reading => ReadingRepository(_db).delete(item.id),
    ActivityKind.route => RouteRepository(_db).delete(item.id),
    ActivityKind.checklist => ChecklistRepository(_db).deleteRun(item.id),
    ActivityKind.income => IncomeRepository(_db).delete(item.id),
  };
}
