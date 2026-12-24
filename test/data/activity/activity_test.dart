import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/activity/activity.dart';
import 'package:mymovo/data/checklists/checklists.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/db/open_database.dart';
import 'package:mymovo/data/drivers/drivers.dart';
import 'package:mymovo/data/logs/expenses.dart';
import 'package:mymovo/data/logs/fuel_logs.dart';
import 'package:mymovo/data/logs/incomes.dart';
import 'package:mymovo/data/logs/readings.dart';
import 'package:mymovo/data/logs/routes.dart';
import 'package:mymovo/data/reminders/reminders.dart';
import 'package:mymovo/data/sql.dart';
import 'package:mymovo/data/vehicles/vehicles.dart';

void main() {
  late AppDatabase db;
  late int car;

  setUp(() async {
    db = openMemoryDatabase();
    car = (await VehicleRepository(db).create(
      const NewVehicle(
        make: 'Toyota',
        model: 'Hilux',
        name: 'Flota',
        plate: 'ABC-1',
      ),
    ))!.id;
  });
  tearDown(() => db.close());

  group('routes', () {
    test('defaults, net, and date-bounds on start/end/created', () async {
      final routes = RouteRepository(db);
      final r = (await routes.create(
        RouteInput(
          vehicleId: car,
          routeType: RouteType.freight,
          startDate: '2026-12-01',
          income: 500,
          driverPay: 120,
        ),
      ))!;
      expect(r.routeType, RouteType.freight);
      expect(r.distance, 0);
      expect(r.net, 380);
      await routes.create(
        RouteInput(
          vehicleId: car,
          routeType: RouteType.trip,
          endDate: '2026-11-05',
        ),
      );
      expect(
        await routes.list(car, bounds: (from: '2026-11-01', to: '2026-11-30')),
        hasLength(1),
      );
      expect(await routes.list(null), hasLength(2));
      await routes.delete(r.id);
      expect(await routes.byId(r.id), isNull);
    });
  });

  group('incomes', () {
    test(
      'source defaults to Other, fields trimmed; summary groups stably',
      () async {
        final incomes = IncomeRepository(db);
        final a = (await incomes.create(
          IncomeInput(
            vehicleId: car,
            date: '2026-12-01',
            source: '  ',
            amount: 50,
            notes: '  ',
            odometer: 800,
          ),
        ))!;
        expect(a.source, 'Other');
        expect(a.notes, isNull);
        // Legacy quirk, kept: the odometer sync doesn't read incomes, so an
        // income's reading never moves the vehicle odometer.
        expect((await VehicleRepository(db).byId(car))!.odometer, 0);
        final s = summarizeIncomes([
          a,
          (await incomes.create(
            IncomeInput(
              vehicleId: car,
              date: '2026-12-02',
              source: 'Freight',
              amount: 50,
            ),
          ))!,
          (await incomes.create(
            IncomeInput(
              vehicleId: car,
              date: '2026-12-03',
              source: 'Tips',
              amount: 80,
            ),
          ))!,
        ]);
        expect(s.total, 180);
        expect(s.perTrip, isNull);
        expect(s.bySource.map((e) => e.source), ['Tips', 'Other', 'Freight']);
        expect(
          await incomes.update(
            999,
            IncomeInput(vehicleId: car, date: 'x', source: 'y', amount: 1),
          ),
          isNull,
        );
      },
    );
  });

  group('checklists', () {
    test('templates, runs, item order and completion', () async {
      final c = ChecklistRepository(db);
      expect(await c.createTemplate('   '), isNull);
      final t = (await c.createTemplate('  Pre   trip '))!;
      await c.addTemplateItem(t, 'Lights');
      await c.addTemplateItem(t, 'Tyres');
      expect((await c.templates()).single, (
        id: t,
        name: 'Pre trip',
        itemCount: 2,
        createdAt: (await c.templates()).single.createdAt,
      ));
      expect((await c.templateItems(t)).map((i) => i.position), [1, 2]);
      final run = (await c.createRun(
        ChecklistRunInput(
          vehicleId: car,
          templateId: t,
          date: '2026-12-20',
          items: [
            (label: 'Lights', checked: true),
            (label: ' ', checked: true),
            (label: 'Tyres', checked: false),
          ],
        ),
      ))!;
      expect(run.templateName, 'Pre trip');
      expect(run.items.map((i) => i.position), [1, 2]);
      expect(run.isComplete, isFalse);
      await c.setRunItemChecked(run.items.last.id, true);
      expect((await c.runById(run.id))!.isComplete, isTrue);
      expect(run.withItemChecked(run.items.last.id, true).isComplete, isTrue);
    });
  });

  group('drivers', () {
    test('create de-duplicates names case-insensitively', () async {
      final d = DriverRepository(db);
      final amy = (await d.create(const DriverInput(name: ' Amy ')))!;
      expect((await d.create(const DriverInput(name: 'amy')))!.id, amy.id);
      expect(await d.create(const DriverInput(name: '  ')), isNull);
    });

    test('delete detaches records and keeps the name in notes', () async {
      final d = DriverRepository(db);
      final bob = (await d.create(const DriverInput(name: 'Bob')))!;
      await ReadingRepository(db).create(
        ReadingInput(
          vehicleId: car,
          date: '2026-12-01',
          odometer: 10,
          driverId: bob.id,
        ),
      );
      await ReadingRepository(db).create(
        ReadingInput(
          vehicleId: car,
          date: '2026-12-02',
          odometer: 20,
          driverId: bob.id,
          notes: 'tyres',
        ),
      );
      await VehicleRepository(db).setDrivers(car, [bob.id]);
      expect((await d.usage(bob.id)).readings, 2);
      expect(await d.usageCounts(), {bob.id: 3});
      await d.delete(bob.id);
      final notes = (await ReadingRepository(db).list(car)).map((r) => r.notes);
      expect(notes, ['tyres\nDriver: Bob', 'Driver: Bob']);
      expect((await VehicleRepository(db).byId(car))!.driverId, isNull);
      expect(await d.byId(bob.id), isNull);
    });

    test('data_lists drivers move over, keeping free ids', () async {
      await db.customStatement(
        "INSERT INTO data_lists (id, category, name) VALUES (900, 'driver', ' Cara ')",
      );
      final d = DriverRepository(db);
      await d.seedFromLists();
      expect((await d.byId(900))!.name, 'Cara');
      final left = await db
          .customSelect(
            "SELECT COUNT(*) AS n FROM data_lists WHERE category = 'driver'",
          )
          .getSingle();
      expect(left.read<int>('n'), 0);
    });

    test('licence status and reminders', () {
      expect(licenseStatus(null, '2026-12-23'), LicenseStatus.none);
      expect(licenseStatus('2026-12-01', '2026-12-23'), LicenseStatus.expired);
      expect(licenseStatus('2027-01-10', '2026-12-23'), LicenseStatus.soon);
      expect(licenseStatus('2027-06-01', '2026-12-23'), LicenseStatus.valid);
      Driver drv(int id, String? expiry) => Driver(
        id: id,
        name: 'D$id',
        phone: null,
        email: null,
        licenseNumber: null,
        licenseClass: null,
        licenseExpiry: expiry,
        notes: null,
        isActive: true,
        createdAt: '',
      );
      final r = licenseReminders([
        drv(1, '2027-02-01'),
        drv(2, '2026-12-20'),
        drv(3, null),
      ], '2026-12-23');
      expect(r.map((e) => (e.driver.id, e.daysLeft)), [(2, -3), (1, 40)]);
    });
  });

  group('activity', () {
    test('merges every kind newest first with search text', () async {
      final amy = (await DriverRepository(db)
          .create(const DriverInput(name: 'Amy')))!;
      final place = await db.customInsert(
        "INSERT INTO data_lists (category, name) VALUES ('place', 'Shell Center')",
      );
      await FuelLogRepository(db).create(
        FuelLogInput(
          vehicleId: car,
          date: '2026-12-10',
          time: '08:00',
          odometer: 100,
          liters: 40,
          cost: 60,
          pricePerLiter: 1.5,
          fullTank: true,
          station: null,
        ),
      );
      await ExpenseRepository(db).create(
        ExpenseInput(
          vehicleId: car,
          date: '2026-12-10',
          time: '09:00',
          category: 'Parking',
          description: null,
          amount: 5,
          driverId: amy.id,
          locationId: place,
        ),
      );
      await ReadingRepository(
        db,
      ).create(ReadingInput(vehicleId: car, date: '2026-12-01', odometer: 90));
      await ReminderRepository(db)
          .create(ReminderInput(vehicleId: car, title: 'Oil'));
      await ReminderRepository(db).create(
        ReminderInput(
          vehicleId: car,
          title: 'Generated',
          description: '[schedule:4]',
        ),
      );
      final items = await ActivityRepository(db).load(car);
      // The reminder dates from its creation (now), so it sorts first.
      expect(items.map((i) => i.kind), [
        ActivityKind.reminder,
        ActivityKind.expense,
        ActivityKind.fuel,
        ActivityKind.reading,
      ]);
      final expense = items[1];
      expect(expense.searchText, 'Flota Toyota Hilux ABC-1 Amy Shell Center');
      expect(expense.editLocation, '/expense-form?id=${expense.id}');
      expect(
        items.first.viewLocation,
        startsWith('/maintenance/reminders?reminderId='),
      );
      expect(items[2].viewLocation, '/log-view?kind=fuel&id=${items[2].id}');

      await ActivityRepository(db).delete(expense);
      expect(await ActivityRepository(db).load(car), hasLength(3));
    });

    test('creation stamps are shown in local time', () {
      final utc = DateTime.utc(2026, 12, 23, 22, 30, 5);
      final local = utc.toLocal();
      String two(int v) => v.toString().padLeft(2, '0');
      expect(
        localCreationTime('2026-12-23 22:30:05'),
        '${local.year}-${two(local.month)}-${two(local.day)} ${two(local.hour)}:${two(local.minute)}:${two(local.second)}',
      );
      expect(localCreationTime('garbage'), 'garbage');
    });
  });

  test('sqlArgs keeps nulls', () => expect(sqlArgs([null, 1]), hasLength(2)));
}
