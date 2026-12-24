// Ports legacy-rn/test/integration/db/fixed-fuel-types.test.ts, plus the
// list behaviours the forms rely on.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/db/open_database.dart';
import 'package:mymovo/data/drivers/drivers.dart';
import 'package:mymovo/data/lists/lists.dart';
import 'package:mymovo/data/logs/expenses.dart';
import 'package:mymovo/data/logs/fuel_logs.dart';
import 'package:mymovo/data/vehicles/vehicles.dart';

void main() {
  late AppDatabase db;
  late ListRepository lists;
  late int fuelId;

  setUp(() async {
    db = openMemoryDatabase(
      seedJson: File('assets/seed/legacy_seed.json').readAsStringSync(),
    );
    lists = ListRepository(db);
    fuelId =
        (await db
                .customSelect(
                  "SELECT id FROM data_lists WHERE category='fuel_type' AND name='Diesel'",
                )
                .getSingle())
            .read<int>('id');
  });
  tearDown(() => db.close());

  group('fixed fuel types', () {
    test('rejects adding fuel types', () async {
      await expectLater(
        lists.add(ListCategory.fuelType, 'Custom fuel'),
        throwsA(isA<PredefinedListException>()),
      );
      final row = await db
          .customSelect("SELECT id FROM data_lists WHERE name = 'Custom fuel'")
          .getSingleOrNull();
      expect(row, isNull);
    });

    test('rejects renaming or deleting a fuel type, even without a category argument', () async {
      await expectLater(
        lists.rename(fuelId, 'Renamed', ListCategory.fuelType),
        throwsA(isA<PredefinedListException>()),
      );
      await expectLater(
        lists.rename(fuelId, 'Renamed'),
        throwsA(isA<PredefinedListException>()),
      );
      await expectLater(
        lists.delete(fuelId),
        throwsA(isA<PredefinedListException>()),
      );
      expect((await lists.byId(fuelId))!.name, 'Diesel');
    });

    test('keeps other application assets editable', () async {
      final place = (await lists.add(ListCategory.place, 'West station'))!;
      expect(
        (await lists.rename(
          place.id,
          'East station',
          ListCategory.place,
        ))!.name,
        'East station',
      );
      await lists.delete(place.id, ListCategory.place);
      expect(await lists.byId(place.id), isNull);
    });

    test('does not alter historical fuel records', () async {
      final vehicleId = (await VehicleRepository(
        db,
      ).create(const NewVehicle(make: 'A', model: 'B')))!.id;
      await FuelLogRepository(db).create(
        FuelLogInput(
          vehicleId: vehicleId,
          date: '2026-10-27',
          odometer: 100,
          liters: 10,
          cost: 20,
          pricePerLiter: 2,
          station: null,
          fullTank: true,
          fuelType: 'Diesel',
        ),
      );
      await expectLater(
        lists.delete(fuelId, ListCategory.fuelType),
        throwsA(isA<PredefinedListException>()),
      );
      expect(
        (await FuelLogRepository(db).list(vehicleId)).first.fuelType,
        'Diesel',
      );
    });
  });

  test(
    'items are sorted case-insensitively and adds dedupe cleaned names',
    () async {
      final a = (await lists.add(ListCategory.gasStation, '  shell   north '))!;
      expect(a.name, 'shell north');
      final again = (await lists.add(ListCategory.gasStation, 'shell north'))!;
      expect(again.id, a.id);
      await lists.add(ListCategory.gasStation, 'Aral');
      expect((await lists.items(ListCategory.gasStation)).map((i) => i.name), [
        'Aral',
        'shell north',
      ]);
      expect(await lists.add(ListCategory.gasStation, '   '), isNull);
    },
  );

  test('renaming onto an existing name keeps the item as it was', () async {
    final a = (await lists.add(ListCategory.reason, 'Alpha'))!;
    await lists.add(ListCategory.reason, 'Beta');
    expect((await lists.rename(a.id, 'Beta'))!.name, 'Alpha');
  });

  test('the driver category reads and writes the drivers table', () async {
    final created = (await lists.add(ListCategory.driver, 'Sam'))!;
    expect(created.category, ListCategory.driver);
    expect((await DriverRepository(db).byId(created.id))!.name, 'Sam');
    expect((await lists.items(ListCategory.driver)).map((i) => i.name), [
      'Sam',
    ]);
    await lists.rename(created.id, 'Sammy', ListCategory.driver);
    expect((await DriverRepository(db).byId(created.id))!.name, 'Sammy');
    await lists.delete(created.id, ListCategory.driver);
    expect(await DriverRepository(db).byId(created.id), isNull);
  });

  test('usage counts per name', () async {
    final vehicleId = (await VehicleRepository(
      db,
    ).create(const NewVehicle(make: 'A', model: 'B')))!.id;
    for (final method in ['Cash', 'Cash', 'Fuel card']) {
      await ExpenseRepository(db).create(
        ExpenseInput(
          vehicleId: vehicleId,
          date: '2026-10-27',
          category: 'Parking',
          amount: 5,
          description: null,
          paymentMethod: method,
        ),
      );
    }
    expect(await lists.usageCounts(ListCategory.paymentMethod), {
      'Cash': 2,
      'Fuel card': 1,
    });
    expect(await lists.usageCounts(ListCategory.expenseCategory), {
      'Parking': 3,
    });
  });

  test('seeding runs once per version and respects deletions', () async {
    // A fresh install is already seeded at the current version.
    final parking = (await lists.items(ListCategory.place))
        .firstWhere((i) => i.name == 'Parking');
    await lists.delete(parking.id);
    await lists.ensureSeeded();
    expect(
      (await lists.items(ListCategory.place)).map((i) => i.name),
      isNot(contains('Parking')),
    );
    await db.customStatement(
      "UPDATE app_settings SET value = '1' WHERE key = 'data_lists_seed_version'",
    );
    await lists.ensureSeeded();
    expect(
      (await lists.items(ListCategory.place)).map((i) => i.name),
      contains('Parking'),
    );
  });
}
