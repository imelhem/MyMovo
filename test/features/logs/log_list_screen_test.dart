import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Key;
import 'package:mymovo/shared/widgets/fuel_log_card.dart';
import 'package:mymovo/data/logs/expenses.dart';
import 'package:mymovo/data/logs/fuel_logs.dart';
import 'package:mymovo/features/logs/expense_form_screen.dart';
import 'package:mymovo/features/logs/fuel_log_form_screen.dart';
import 'package:mymovo/features/logs/log_list_screen.dart';

import '../../support/form_helpers.dart';
import '../../support/pump_app.dart';

FuelLogInput fill({
  String? fuelType,
  bool fullTank = false,
  String date = '2026-12-01',
  num odometer = 1200,
}) => FuelLogInput(
  vehicleId: testCar,
  date: date,
  time: '08:15',
  odometer: odometer,
  fuelType: fuelType,
  liters: 40,
  cost: 60,
  pricePerLiter: 1.5,
  fullTank: fullTank,
  station: 'Shell',
);

void main() {
  testWidgets('fuel list: card text, tap opens the form', (tester) async {
    await openFormAt(
      tester,
      '/logs',
      seed: (db) =>
          FuelLogRepository(db)
              .create(fill(fuelType: 'Diesel', fullTank: true)),
    );
    expect(find.byType(LogListScreen), findsOneWidget);
    // App UI design: when and what it cost, then the facts.
    expect(find.text('2026-12-01, 08:15'), findsOneWidget);
    for (final fact in [
      '40.00 L',
      r'$1.500/L',
      '1,200 km',
      'Shell',
      'Diesel',
      'Full tank',
    ]) {
      expect(
        find.descendant(
          of: find.byType(FuelLogCard),
          matching: find.text(fact),
        ),
        findsOneWidget,
        reason: fact,
      );
    }
    expect(find.text(r'$60.00'), findsOneWidget);
    await tester.tap(find.text('2026-12-01, 08:15'));
    await drainIo(tester);
    expect(find.byType(FuelLogFormScreen), findsOneWidget);
  });

  testWidgets('two full fills put the fuel use above the list', (tester) async {
    await openFormAt(
      tester,
      '/logs',
      seed: (db) async {
        final repo = FuelLogRepository(db);
        await repo.create(fill(fullTank: true));
        await repo.create(
          fill(fullTank: true, date: '2026-12-10', odometer: 1700),
        );
      },
    );
    // 40 L over 500 km.
    expect(find.byKey(const Key('fuel-use')), findsOne);
    expect(find.text('8'), findsOne);
  });

  testWidgets('a charge card shows kWh, type, location, speed and rate', (
    tester,
  ) async {
    await openFormAt(
      tester,
      '/logs',
      seed: (db) => FuelLogRepository(db).create(
        FuelLogInput(
          vehicleId: testCar,
          date: '2026-12-02',
          odometer: 1300,
          fuelType: 'Electric',
          liters: 0,
          cost: 15,
          pricePerLiter: null,
          fullTank: false,
          station: null,
          chargingKwh: 30,
          chargingType: ChargingType.fast,
          chargingLocation: ChargingLocation.home,
          chargingSpeedKw: 50,
          chargingCostPerKwh: 0.5,
        ),
      ),
    );
    for (final fact in [
      '30 kWh',
      'Fast',
      'Home',
      '50kW',
      r'$0.50/kWh',
      'Electric',
    ]) {
      expect(find.text(fact), findsOneWidget, reason: fact);
    }
  });

  testWidgets('empty fuel list; segment switches to expenses', (tester) async {
    await openFormAt(
      tester,
      '/logs',
      seed: (db) => ExpenseRepository(db).create(
        ExpenseInput(
          vehicleId: testCar,
          date: '2026-12-03',
          category: 'Parking',
          categories: const ['Parking'],
          description: null,
          amount: 7,
        ),
      ),
    );
    expect(find.text('No fuel logs'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Expense'));
    await drainIo(tester);
    expect(find.text('2026-12-03 · No description'), findsOneWidget);
    expect(find.text(r'$7.00'), findsOneWidget);
    await tester.tap(find.text('2026-12-03 · No description'));
    await drainIo(tester);
    expect(find.byType(ExpenseFormScreen), findsOneWidget);
  });

  testWidgets('swipe deletes a fuel log', (tester) async {
    final db = await openFormAt(
      tester,
      '/logs',
      seed: (db) => FuelLogRepository(db).create(fill()),
    );
    await tester.drag(find.text(r'$60.00'), const Offset(-300, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Delete'));
    await drainIo(tester);
    expect(find.text('No fuel logs'), findsOneWidget);
    expect(
      await tester.runAsync(() => FuelLogRepository(db).list(testCar)),
      isEmpty,
    );
  });
}
