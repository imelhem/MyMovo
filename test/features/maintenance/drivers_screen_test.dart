import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/data/drivers/drivers.dart';
import 'package:mymovo/data/logs/expenses.dart';
import 'package:mymovo/features/maintenance/drivers_screen.dart';

import '../../support/form_helpers.dart';
import '../../support/pump_app.dart';

Finder sheetFields() => find.descendant(
  of: find.byType(DriverSheet),
  matching: find.byType(EditableText),
);

void main() {
  testWidgets('add a driver: name is required, then it is saved', (
    tester,
  ) async {
    final db = await openFormAt(tester, '/maintenance/drivers');
    expect(find.byType(DriversScreen), findsOneWidget);
    expect(find.text('No drivers yet'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('New driver'));
    await tester.pumpAndSettle();
    expect(find.byType(DriverSheet), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text("Enter the driver's name."), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    await tester.enterText(sheetFields().first, '  Ana Ruiz ');
    await tester.tap(find.text('Save'));
    await drainIo(tester);
    await tester.pumpAndSettle();
    expect(find.byType(DriverSheet), findsNothing);
    expect(find.text('Ana Ruiz'), findsOneWidget);
    expect(find.text('No contact details'), findsOneWidget);
    final all = await tester.runAsync(() => DriverRepository(db).all());
    expect(all!.single.name, 'Ana Ruiz');
  });

  testWidgets('row badges, detail view and edit', (tester) async {
    await openFormAt(
      tester,
      '/maintenance/drivers',
      seed: (db) => DriverRepository(db).create(
        const DriverInput(
          name: 'Sam',
          phone: '555',
          licenseNumber: 'D1',
          licenseExpiry: '2020-01-01',
          isActive: false,
        ),
      ),
    );
    expect(find.text('Inactive'), findsOneWidget);
    expect(find.text('License expired'), findsOneWidget);
    expect(find.text('555 · D1'), findsOneWidget);
    expect(find.text('Expires 2020-01-01'), findsOneWidget);

    await tester.tap(find.text('Sam'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Edit'),
      200,
      scrollable: find
          .ancestor(
            of: find.text('Sam').last,
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.ensureVisible(find.text('Edit'));
    await tester.pumpAndSettle();
    expect(find.text('0 records'), findsOneWidget);
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    expect(find.byType(DriverSheet), findsOneWidget);
    expect(find.text('Edit driver'), findsOneWidget);
    expect(find.text('0 records'), findsNothing);
  });

  testWidgets('deleting a linked driver asks twice', (tester) async {
    final db = await openFormAt(
      tester,
      '/maintenance/drivers',
      seed: (db) async {
        final d = await DriverRepository(db)
            .create(const DriverInput(name: 'Lee'));
        await ExpenseRepository(db).create(
          ExpenseInput(
            vehicleId: testCar,
            date: '2026-12-02',
            category: 'Parking',
            categories: const ['Parking'],
            items: const [(category: 'Parking', amount: 15)],
            amount: 15,
            driverId: d!.id,
            description: '',
          ),
        );
      },
    );
    expect(find.text('1 record'), findsOneWidget);
    await tester.drag(find.text('Lee'), const Offset(-300, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Delete'));
    await drainIo(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Driver has linked records'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await drainIo(tester);
    await tester.pumpAndSettle();
    expect(find.text('No drivers yet'), findsOneWidget);
    expect(await tester.runAsync(() => DriverRepository(db).all()), isEmpty);
  });
}
