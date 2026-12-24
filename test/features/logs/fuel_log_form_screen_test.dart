import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/logs/fuel_logs.dart';
import 'package:mymovo/data/vehicles/vehicles.dart';
import 'package:mymovo/features/logs/fuel_log_form_screen.dart';

import '../../support/form_helpers.dart';

Future<List<FuelLog>> fuelLogs(
  WidgetTester tester,
  AppDatabase db,
  int id,
) async => (await tester.runAsync(() => FuelLogRepository(db).list(id)))!;

FuelLogInput fill({
  required int vehicleId,
  String date = '2026-12-01',
  num odometer = 900,
  num liters = 30,
  num price = 2,
}) => FuelLogInput(
  vehicleId: vehicleId,
  date: date,
  odometer: odometer,
  liters: liters,
  cost: liters * price,
  pricePerLiter: price,
  fullTank: false,
  station: null,
  conversionVersion: 1,
);

void main() {
  test('formatChargeTimer follows legacy formatTimer', () {
    expect(formatChargeTimer(0), '00:00');
    expect(formatChargeTimer(65.9), '01:05');
    expect(formatChargeTimer(3725), '1:02:05');
    expect(formatChargeTimer(-4), '00:00');
  });

  testWidgets('adds a fill-up: amount × price fills the total', (tester) async {
    final db = await openFormAt(tester, '/fuel-log-form');
    expect(find.byType(FuelLogFormScreen), findsOneWidget);
    expect(find.text('New Fuel Log'), findsOneWidget);
    expect(fieldText(tester, 'Odometer (km)'), '1001');

    await tester.enterText(field('Amount (L)'), '40');
    await tester.enterText(field('Price per L'), '1.5');
    await tester.pump();
    expect(fieldText(tester, r'Total ($)'), '60.00');
    await tapVisible(tester, find.byType(Switch));
    await tapVisible(tester, find.text('Add fuel log'));

    final log = (await fuelLogs(tester, db, testCar)).single;
    expect(log.odometer, 1001);
    expect(log.liters, 40);
    expect(log.pricePerLiter, 1.5);
    expect(log.cost, 60);
    expect(log.fullTank, isTrue);
    expect(log.chargingKwh, isNull);
    expect(find.byType(FuelLogFormScreen), findsNothing);
  });

  testWidgets('prefills the last price; typing the total derives the amount', (
    tester,
  ) async {
    final db = await openFormAt(
      tester,
      '/fuel-log-form',
      seed: (db) => FuelLogRepository(db).create(fill(vehicleId: testCar)),
    );
    expect(fieldText(tester, 'Price per L'), '2.000');
    await tester.enterText(field(r'Total ($)'), '50');
    await tester.pump();
    expect(fieldText(tester, 'Amount (L)'), '25.00');

    await tester.enterText(field('Odometer (km)'), '999');
    await tapVisible(tester, find.text('Add fuel log'));
    expect(
      find.text('Must be greater than the last recorded value (1,000 km).'),
      findsOneWidget,
    );
    await tester.enterText(field('Odometer (km)'), '1100');
    await tapVisible(tester, find.text('Add fuel log'));
    final logs = await fuelLogs(tester, db, testCar);
    expect(logs, hasLength(2));
    final added = logs.firstWhere((l) => l.odometer == 1100);
    expect(added.liters, 25);
    expect(added.cost, 50);
  });

  testWidgets('needs a price and an amount', (tester) async {
    final db = await openFormAt(tester, '/fuel-log-form');
    await tapVisible(tester, find.text('Add fuel log'));
    expect(find.text('Enter a price greater than 0.'), findsOneWidget);
    expect(find.text('Enter an amount greater than 0.'), findsOneWidget);
    expect(await fuelLogs(tester, db, testCar), isEmpty);
  });

  testWidgets('electric charge: kWh and kW give minutes, rate gives total', (
    tester,
  ) async {
    late int ev;
    final db = await openFormAt(
      tester,
      '/fuel-log-form?vehicleId=2',
      seed: (db) async {
        ev = (await VehicleRepository(db).create(
          const NewVehicle(
            make: 'Nissan',
            model: 'Leaf',
            fuelType: 'Electric',
            odometer: 500,
          ),
        ))!.id;
      },
    );
    expect(ev, 2);
    await tester.enterText(field('Energy charged (kWh)'), '30');
    await tester.pump();
    await tester.enterText(field('Charging speed (kW)'), '50');
    await tester.pump();
    expect(fieldText(tester, 'Duration (min)'), '36');
    await tester.enterText(field('Cost per kWh'), '0.5');
    await tester.pump();
    expect(fieldText(tester, r'Total ($)'), '15.00');
    await tapVisible(tester, find.text('Add fuel log'));

    final log = (await fuelLogs(tester, db, ev)).single;
    expect(log.fuelType, 'Electric');
    expect(log.liters, 0);
    expect(log.pricePerLiter, isNull);
    expect(log.cost, 15);
    expect(log.chargingKwh, 30);
    expect(log.chargingSpeedKw, 50);
    expect(log.chargingDurationMin, 36);
    expect(log.chargingCostPerKwh, 0.5);
  });

  testWidgets('edits a fill-up and keeps its values', (tester) async {
    final db = await openFormAt(
      tester,
      '/fuel-log-form?id=1',
      seed: (db) =>
          FuelLogRepository(db)
              .create(fill(vehicleId: testCar, odometer: 1000, liters: 42.5)),
    );
    expect(find.text('Edit Fuel Log'), findsOneWidget);
    expect(fieldText(tester, 'Amount (L)'), '42.5');
    expect(fieldText(tester, 'Price per L'), '2');
    expect(fieldText(tester, r'Total ($)'), '85.00');
    await tester.enterText(field('Amount (L)'), '40');
    await tester.pump();
    await tapVisible(tester, find.text('Save changes'));
    final log = (await fuelLogs(tester, db, testCar)).single;
    expect(log.liters, 40);
    expect(log.cost, 80);
  });
}
