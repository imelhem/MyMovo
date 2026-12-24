import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/logs/maintenance.dart';
import 'package:mymovo/features/logs/maintenance_form_screen.dart';
import 'package:mymovo/features/maintenance/maintenance_screen.dart';

import '../../support/form_helpers.dart';
import '../../support/pump_app.dart';

Future<void> seed(AppDatabase db) async {
  await MaintenanceRepository(db).create(
    MaintenanceInput(
      vehicleId: testCar,
      date: '2026-12-03',
      serviceType: 'Oil change',
      serviceTypes: const ['Oil change', 'Air filter'],
      items: const [
        (serviceType: 'Oil change', amount: 45),
        (serviceType: 'Air filter', amount: 15),
      ],
      type: MaintenanceKind.preventive,
      description: 'Synthetic 5W-30',
      cost: 60,
      totalCost: 60,
      odometer: 1200,
    ),
  );
}

void main() {
  testWidgets('lists services with kind, cost and odometer', (tester) async {
    await openFormAt(tester, '/maintenance', seed: seed);
    expect(find.byType(MaintenanceScreen), findsOneWidget);
    expect(find.text('Maintenance'), findsOneWidget);
    expect(find.text('Oil change + 1 other'), findsOneWidget);
    expect(find.text('2026-12-03'), findsOneWidget);
    expect(find.text('Synthetic 5W-30'), findsOneWidget);
    expect(find.text(r'$60.00'), findsOneWidget);
    expect(find.text('Preventive'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(ServiceRecordCard),
        matching: find.text('1,200 km'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Oil change + 1 other'));
    await drainIo(tester);
    expect(find.byType(MaintenanceFormScreen), findsOneWidget);
  });

  testWidgets('swipe deletes a service', (tester) async {
    final db = await openFormAt(tester, '/maintenance', seed: seed);
    await tester.drag(find.text(r'$60.00'), const Offset(-300, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Delete'));
    await drainIo(tester);
    expect(find.text('No maintenance records'), findsOneWidget);
    expect(
      await tester.runAsync(() => MaintenanceRepository(db).list(testCar)),
      isEmpty,
    );
  });

  testWidgets('drivers button opens the drivers screen', (tester) async {
    await openFormAt(tester, '/maintenance');
    expect(find.text('No maintenance records'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Drivers'));
    await drainIo(tester);
    expect(find.byType(MaintenanceScreen), findsNothing);
  });
}
