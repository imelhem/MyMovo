import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/logs/incomes.dart';
import 'package:mymovo/data/vehicles/vehicles.dart';
import 'package:mymovo/features/vehicles/cars_screen.dart';
import 'package:mymovo/features/vehicles/vehicle_form_screen.dart';

import '../../support/form_helpers.dart';
import '../../support/pump_app.dart';

void main() {
  testWidgets('lists vehicles; tap edits, the button adds', (tester) async {
    await openFormAt(tester, '/cars');
    expect(find.byType(CarsScreen), findsOneWidget);
    expect(find.text('Toyota Corolla'), findsOneWidget);
    expect(find.text('Toyota · Corolla'), findsOneWidget);
    expect(find.text('1,000 km'), findsOneWidget);
    await tester.tap(find.text('Toyota Corolla'));
    await drainIo(tester);
    expect(find.text('Edit Vehicle'), findsOneWidget);
    await tapVisible(tester, find.bySemanticsLabel('Cancel'));
    await tester.tap(find.text('Add car'));
    await drainIo(tester);
    expect(find.byType(VehicleFormScreen), findsOneWidget);
    expect(find.text('Add Vehicle'), findsOneWidget);
  });

  testWidgets('deleting a vehicle with records asks twice', (tester) async {
    final db = await openFormAt(
      tester,
      '/cars',
      seed: (db) => IncomeRepository(db).create(
        IncomeInput(
          vehicleId: testCar,
          date: '2026-12-01',
          source: 'Client',
          amount: 10,
        ),
      ),
    );
    await tester.tap(
      find.bySemanticsLabel(RegExp(r'^Remove "Toyota Corolla"')),
    );
    await tester.pump();
    expect(find.text('Delete vehicle'), findsNWidgets(2));
    await tester.tap(find.text('Delete vehicle').last);
    await drainIo(tester);
    expect(find.text('This vehicle has saved records'), findsOneWidget);
    await tester.tap(find.text('Delete vehicle and records'));
    await drainIo(tester);
    expect(find.text('No cars yet'), findsOneWidget);
    expect(await tester.runAsync(() => VehicleRepository(db).all()), isEmpty);
  });
}
