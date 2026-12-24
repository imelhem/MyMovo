import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Scrollable;
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/logs/incomes.dart';
import 'package:mymovo/data/logs/routes.dart';
import 'package:mymovo/data/vehicles/vehicles.dart';
import 'package:mymovo/features/logs/income_form_screen.dart';
import 'package:mymovo/features/vehicles/garage_list_screen.dart';
import 'package:mymovo/shared/widgets/vehicle_dropdown.dart';

import '../../support/form_helpers.dart';
import '../../support/pump_app.dart';

Future<List<Income>> incomes(WidgetTester tester, AppDatabase db) async =>
    (await tester.runAsync(() => IncomeRepository(db).list(testCar)))!;

void main() {
  garageReturnTests();
  testWidgets('adds an income with a source, a linked trip and payment', (
    tester,
  ) async {
    final db = await openFormAt(
      tester,
      '/income-form',
      seed: (db) async {
        await RouteRepository(db).create(
          RouteInput(
            vehicleId: testCar,
            routeType: RouteType.trip,
            startDate: '2026-12-01',
            endDate: '2026-12-02',
            distance: 120,
          ),
        );
      },
    );
    expect(find.byType(IncomeFormScreen), findsOneWidget);
    expect(find.text('New Income'), findsOneWidget);
    expect(fieldText(tester, 'Odometer (km)'), '1001');
    expect(find.text('Last recorded: 1,000 km'), findsOneWidget);

    await pickListItem(tester, 'Income source', 'Delivery');
    await tester.enterText(field('Amount received'), '850');
    await tapVisible(tester, find.bySemanticsLabel('Link a trip (optional)'));
    await tester.tap(find.text('2026-12-02 · 120 km'));
    await drainIo(tester);
    expect(find.text('2026-12-02 · 120 km'), findsOneWidget);
    await pickListItem(tester, 'Payment method', 'Cash');
    await tapVisible(tester, find.text('Add income'));

    final income = (await incomes(tester, db)).single;
    expect(income.source, 'Delivery');
    expect(income.amount, 850);
    expect(income.routeId, isNotNull);
    expect(income.paymentMethod, 'Cash');
    expect(income.odometer, 1001);
    expect(find.byType(IncomeFormScreen), findsNothing);
  });

  testWidgets('needs a positive amount and a valid odometer', (tester) async {
    final db = await openFormAt(tester, '/income-form');
    await tester.enterText(field('Odometer (km)'), '-3');
    await tapVisible(tester, find.text('Add income'));
    expect(find.text('Enter an amount greater than 0.'), findsOneWidget);
    expect(find.text('Enter a valid odometer reading.'), findsOneWidget);
    expect(await incomes(tester, db), isEmpty);
  });

  testWidgets('edits an income and clears its trip', (tester) async {
    final db = await openFormAt(
      tester,
      '/income-form?id=1',
      seed: (db) async {
        final route = await RouteRepository(db).create(
          RouteInput(
            vehicleId: testCar,
            routeType: RouteType.freight,
            startDate: '2026-12-01',
            distance: 40,
          ),
        );
        await IncomeRepository(db).create(
          IncomeInput(
            vehicleId: testCar,
            date: '2026-12-03',
            source: 'Freight',
            amount: 300,
            routeId: route!.id,
          ),
        );
      },
    );
    expect(fieldText(tester, 'Amount received'), '300');
    expect(find.text('2026-12-01 · 40 km'), findsOneWidget);
    await tapVisible(tester, find.bySemanticsLabel('2026-12-01 · 40 km'));
    await tester.tap(find.text('Clear selection'));
    await drainIo(tester);
    expect(find.text('Link a trip (optional)'), findsOneWidget);
    await tapVisible(tester, find.text('Save changes'));
    final income = (await incomes(tester, db)).single;
    expect(income.routeId, isNull);
    expect(income.amount, 300);
  });
}

// Port of the form half of
// legacy-rn/test/unit/components/garage-form-return.test.tsx.
void garageReturnTests() {
  testWidgets('a car created in the Garage returns to the draft without '
      'clearing its amount or description', (tester) async {
    final db = await openFormAt(tester, '/income-form');
    await tester.enterText(field('Amount received'), '475');
    await tester.enterText(field('Description'), 'Airport trip');
    await drainIo(tester);

    // A car added while the form waits, then picked in the Garage.
    await tester.runAsync(
      () => VehicleRepository(db).create(
        const NewVehicle(
          make: 'Ford',
          model: 'Transit',
          name: 'New car',
          odometer: 900,
        ),
      ),
    );
    await tapVisible(tester, find.byType(VehicleDropdown));
    await tapVisible(tester, find.text('Go to Garage'));
    expect(find.byType(GarageListScreen), findsOneWidget);
    final select = find.bySemanticsLabel('Select: New car');
    await tester.scrollUntilVisible(
      select,
      200,
      scrollable: find
          .descendant(
            of: find.byType(GarageListScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tapVisible(tester, select);

    expect(find.byType(GarageListScreen), findsNothing);
    expect(find.byType(IncomeFormScreen), findsOneWidget);
    expect(find.text('New car'), findsWidgets);
    expect(fieldText(tester, 'Amount received'), '475');
    expect(fieldText(tester, 'Description'), 'Airport trip');
    expect(fieldText(tester, 'Odometer (km)'), '901');
  });
}
