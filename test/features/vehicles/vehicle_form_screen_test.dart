import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/logs/fuel_logs.dart';
import 'package:mymovo/data/vehicles/vehicles.dart';
import 'package:mymovo/features/vehicles/vehicle_form_screen.dart';

import '../../support/form_helpers.dart';
import '../../support/pump_app.dart';

Future<List<Vehicle>> vehicles(WidgetTester tester, AppDatabase db) async =>
    (await tester.runAsync(() => VehicleRepository(db).all()))!;

void main() {
  testWidgets('needs make, model and fuel type; checks the year', (
    tester,
  ) async {
    final db = await openFormAt(tester, '/vehicle-form');
    expect(find.byType(VehicleFormScreen), findsOneWidget);
    expect(find.text('Add Vehicle'), findsOneWidget);
    await tester.enterText(field('Year'), '19');
    await tapVisible(tester, find.text('Add vehicle'));
    expect(find.text('Make is required.'), findsOneWidget);
    expect(find.text('Model is required.'), findsOneWidget);
    expect(
      find.text('Select a fuel type before saving this vehicle.'),
      findsOneWidget,
    );
    expect(find.text('Enter a valid year (e.g. 2020).'), findsOneWidget);
    expect(await vehicles(tester, db), hasLength(1));
  });

  // legacy-rn/test/unit/components/vehicle-fuel-required.test.tsx
  testWidgets('an empty fuel type blocks saving until one is chosen', (
    tester,
  ) async {
    final db = await openFormAt(tester, '/vehicle-form');
    await tester.enterText(field('Make'), 'Test make');
    await tester.enterText(field('Model'), 'Test model');
    await tapVisible(tester, find.text('Add vehicle'));
    const required = 'Select a fuel type before saving this vehicle.';
    expect(find.text(required), findsOneWidget);
    expect(await vehicles(tester, db), hasLength(1));
    // A second tap keeps the choice: a radio, not a toggle.
    await tapVisible(tester, find.bySemanticsLabel('Diesel'));
    await tapVisible(tester, find.bySemanticsLabel('Diesel'));
    final diesel = tester.widget<Semantics>(
      find
          .ancestor(
            of: find.byWidgetPredicate(
              (w) => w is Semantics && w.properties.label == 'Diesel',
            ),
            matching: find.byWidgetPredicate(
              (w) =>
                  w is Semantics &&
                  w.properties.inMutuallyExclusiveGroup == true,
            ),
          )
          .first,
    );
    expect(diesel.properties.checked, isTrue);
    expect(find.text(required), findsNothing);
    await tapVisible(tester, find.text('Add vehicle'));
    final added = (await vehicles(
      tester,
      db,
    )).firstWhere((v) => v.make == 'Test make');
    expect(added.fuelType, 'Diesel');
  });

  testWidgets('adds a diesel truck in miles with AdBlue and a new driver', (
    tester,
  ) async {
    final db = await openFormAt(tester, '/vehicle-form');
    await tester.enterText(field('Make'), 'Volvo');
    await tester.enterText(field('Model'), 'FH16');
    await tester.enterText(field('Year'), '2021');
    await tapVisible(tester, find.bySemanticsLabel('mi'));
    expect(field('Odometer (mi)'), findsOneWidget);
    await tapVisible(tester, find.bySemanticsLabel('Truck'));
    await tapVisible(tester, find.bySemanticsLabel('Diesel'));
    await tapVisible(tester, find.bySemanticsLabel('Yes, available'));

    await tapVisible(tester, find.bySemanticsLabel('Assigned driver').last);
    await tester.enterText(find.byType(EditableText).last, 'Ahmed');
    await tester.tap(find.bySemanticsLabel('New driver'));
    await drainIo(tester);
    await tester.tapAt(const Offset(5, 5));
    await drainIo(tester);
    expect(find.text('Ahmed'), findsWidgets);

    await tapVisible(tester, find.text('Add vehicle'));
    final added = (await vehicles(
      tester,
      db,
    )).firstWhere((v) => v.make == 'Volvo');
    expect(added.model, 'FH16');
    expect(added.year, 2021);
    expect(added.vehicleType, 'Truck');
    expect(added.fuelType, 'Diesel');
    expect(added.hasAdblue, isTrue);
    expect(added.odometerUnit, OdometerUnit.mi);
    final drivers = await tester.runAsync(
      () => VehicleRepository(db).driverIds(added.id),
    );
    expect(drivers, hasLength(1));
    expect(added.driverId, drivers!.single);
    expect(find.byType(VehicleFormScreen), findsNothing);
  });

  testWidgets('edit locks the odometer once logs exist', (tester) async {
    final db = await openFormAt(
      tester,
      '/vehicle-form?id=1',
      seed: (db) => FuelLogRepository(db).create(
        FuelLogInput(
          vehicleId: testCar,
          date: '2026-12-01',
          odometer: 1200,
          liters: 30,
          cost: 60,
          pricePerLiter: 2,
          fullTank: false,
          station: null,
        ),
      ),
    );
    expect(testCar, 1);
    expect(find.text('Edit Vehicle'), findsOneWidget);
    expect(fieldText(tester, 'Make'), 'Toyota');
    expect(fieldText(tester, 'Odometer (km)'), '1200');
    expect(
      find.text(
        'Locked — odometer is driven by log records. Use Add Reading or edit a record to change it.',
      ),
      findsOneWidget,
    );
    await tester.enterText(field('Model'), 'Yaris');
    await tapVisible(tester, find.bySemanticsLabel('Gasoline'));
    await tapVisible(tester, find.text('Save changes'));
    final car = (await vehicles(tester, db)).single;
    expect(car.model, 'Yaris');
    expect(car.fuelType, 'Gasoline');
    expect(car.odometer, 1200);
  });
}
