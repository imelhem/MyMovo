// Port of legacy-rn/test/integration/db/activity.test.ts.
import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/activity/activity.dart';
import 'package:mymovo/data/activity/record_search.dart';
import 'package:mymovo/data/checklists/checklists.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/db/open_database.dart';
import 'package:mymovo/data/logs/expenses.dart';
import 'package:mymovo/data/logs/fuel_logs.dart';
import 'package:mymovo/data/logs/incomes.dart';
import 'package:mymovo/data/logs/maintenance.dart';
import 'package:mymovo/data/logs/readings.dart';
import 'package:mymovo/data/logs/routes.dart';
import 'package:mymovo/data/reminders/reminders.dart';
import 'package:mymovo/data/vehicles/vehicles.dart';

const date = '2026-10-26';

final labels = RecordSearchLabels(
  kind: (kind) => kind.name,
  fuelType: (fuelType) => fuelType ?? '',
  convertLiters: (liters) => liters,
  pricePerFillUnit: (price) => price,
);

void main() {
  late AppDatabase db;
  late int vehicleId;
  late ActivityRepository activity;

  Future<int> seedVehicle(String name) async =>
      (await VehicleRepository(db)
              .create(NewVehicle(make: 'Toyota', model: 'Hilux', name: name)))!
          .id;

  setUp(() async {
    db = openMemoryDatabase();
    activity = ActivityRepository(db);
    vehicleId = await seedVehicle('Activity test');
    await FuelLogRepository(db).create(
      FuelLogInput(
        vehicleId: vehicleId,
        date: date,
        time: '10:01',
        odometer: 101,
        liters: 10,
        cost: 20,
        pricePerLiter: 2,
        fullTank: true,
        station: 'Test station',
      ),
    );
    await ExpenseRepository(db).create(
      ExpenseInput(
        vehicleId: vehicleId,
        date: date,
        time: '10:02',
        category: 'Parking',
        amount: 5,
        description: 'Meter parking',
      ),
    );
    await MaintenanceRepository(db).create(
      MaintenanceInput(
        vehicleId: vehicleId,
        date: date,
        time: '10:03',
        serviceType: 'Oil',
        cost: 10,
        description: null,
      ),
    );
    final reminder = await ReminderRepository(db).create(
      ReminderInput(
        vehicleId: vehicleId,
        title: 'Tire check',
        dueDate: '2027-01-01',
      ),
    );
    // Created at 10:04 local, stored as SQLite UTC.
    final utc = DateTime(2026, 10, 26, 10, 4).toUtc();
    await db.customStatement(
      'UPDATE reminders SET created_at = ? WHERE id = ?',
      [utc.toIso8601String(), reminder!.id],
    );
    await ReadingRepository(db).create(
      ReadingInput(
        vehicleId: vehicleId,
        date: date,
        time: '10:05',
        odometer: 105,
        notes: 'Monthly meter',
      ),
    );
    await RouteRepository(db).create(
      RouteInput(
        vehicleId: vehicleId,
        routeType: RouteType.trip,
        startDate: date,
        endDate: date,
        endTime: '10:06',
        distance: 10,
        reason: 'Client delivery',
      ),
    );
    await ChecklistRepository(db).createRun(
      ChecklistRunInput(
        vehicleId: vehicleId,
        date: date,
        time: '10:07',
        items: const [(label: 'Check tires', checked: false)],
      ),
    );
    await IncomeRepository(db).create(
      IncomeInput(
        vehicleId: vehicleId,
        date: date,
        time: '10:08',
        source: 'Freight contract',
        amount: 50,
        paymentMethod: 'Cash',
      ),
    );
  });
  tearDown(() => db.close());

  test('every logging type in one vehicle-scoped chronological feed', () async {
    final other = await seedVehicle('Other');
    await IncomeRepository(db).create(
      IncomeInput(
        vehicleId: other,
        date: date,
        source: 'Other vehicle',
        amount: 5,
      ),
    );
    final items = await activity.load(vehicleId);
    expect(items.map((i) => i.kind), [
      ActivityKind.income,
      ActivityKind.checklist,
      ActivityKind.route,
      ActivityKind.reading,
      ActivityKind.reminder,
      ActivityKind.service,
      ActivityKind.expense,
      ActivityKind.fuel,
    ]);
    expect(items.map((i) => '${i.kind.name}-${i.id}').toSet(), hasLength(8));
    expect((await activity.load(other)).map((i) => i.kind), [
      ActivityKind.income,
    ]);
  });

  test(
    'keeps incomplete checklists and open and completed reminders',
    () async {
      await ReminderRepository(db).create(
        ReminderInput(
          vehicleId: vehicleId,
          title: 'Done reminder',
          status: 'done',
        ),
      );
      final items = await activity.load(vehicleId);
      final check = items.whereType<ChecklistItem>().single;
      expect(check.run.items.first.checked, isFalse);
      expect(
        items.whereType<ReminderItem>().map((i) => i.reminder.status).toList()
          ..sort(),
        ['done', 'pending'],
      );
    },
  );

  test('a reminder dates from its creation, not its deadline', () async {
    final item = (await activity.load(vehicleId))
        .whereType<ReminderItem>()
        .single;
    expect(item.dateTime, '2026-10-26 10:04:00');
  });

  test('every type routes to its details and edit screen', () async {
    const edit = {
      ActivityKind.fuel: '/fuel-log-form',
      ActivityKind.expense: '/expense-form',
      ActivityKind.service: '/maintenance-form',
      ActivityKind.reminder: '/reminder-form',
      ActivityKind.reading: '/reading-form',
      ActivityKind.route: '/route-form',
      ActivityKind.checklist: '/checklist-run',
      ActivityKind.income: '/income-form',
    };
    for (final item in await activity.load(vehicleId)) {
      expect(Uri.parse(item.editLocation).path, edit[item.kind]);
      expect(
        item.viewLocation,
        item.kind == ActivityKind.reminder
            ? '/maintenance/reminders?reminderId=${item.id}&vehicleId=$vehicleId'
            : '/log-view?kind=${item.kind.name}&id=${item.id}',
      );
    }
  });

  test(
    'searches the newer kinds without treating them as checklists',
    () async {
      final items = await activity.load(vehicleId);
      bool matches(ActivityKind kind, String query) => matchesTimelineItem(
        items.firstWhere((i) => i.kind == kind),
        query,
        labels,
      );
      expect(matches(ActivityKind.reminder, 'tire check'), isTrue);
      expect(matches(ActivityKind.reading, 'monthly meter'), isTrue);
      expect(matches(ActivityKind.route, 'client delivery'), isTrue);
      expect(matches(ActivityKind.income, 'freight contract'), isTrue);
      expect(matches(ActivityKind.income, 'cash'), isTrue);
      expect(matches(ActivityKind.income, 'unmatched phrase'), isFalse);
    },
  );

  for (final kind in ActivityKind.values) {
    test('deletes only the selected ${kind.name} record', () async {
      final before = await activity.load(vehicleId);
      final item = before.firstWhere((i) => i.kind == kind);
      await activity.delete(item);
      final after = await activity.load(vehicleId);
      expect(after, hasLength(before.length - 1));
      expect(after.any((e) => e.kind == kind && e.id == item.id), isFalse);
    });
  }
}
