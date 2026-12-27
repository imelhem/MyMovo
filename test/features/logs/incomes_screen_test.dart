import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/logs/incomes.dart';
import 'package:mymovo/features/logs/income_form_screen.dart';
import 'package:mymovo/features/logs/incomes_screen.dart';

import '../../support/form_helpers.dart';
import '../../support/pump_app.dart';

Future<void> seedIncome(
  AppDatabase db,
  String source,
  num amount, {
  String? description,
  num? odometer,
  int? routeId,
}) => IncomeRepository(db).create(
  IncomeInput(
    vehicleId: testCar,
    date: '2026-12-05',
    source: source,
    amount: amount,
    description: description,
    odometer: odometer,
  ),
);

void main() {
  testWidgets('lists incomes with totals; tap opens the form', (tester) async {
    await openFormAt(
      tester,
      '/incomes',
      seed: (db) async {
        await seedIncome(db, 'Delivery', 850, odometer: 1200);
        await seedIncome(db, 'Tips', 50, description: 'Weekend tips');
      },
    );
    expect(find.byType(IncomesScreen), findsOneWidget);
    expect(find.text('Weekend tips'), findsOneWidget);
    expect(find.text('Delivery · 1,200 km · 2026-12-05'), findsOneWidget);
    expect(find.text(r'$900.00'), findsOneWidget);
    // Rows show the amount received with a plus sign.
    expect(find.text(r'+$850.00'), findsOneWidget);
    await tapVisible(tester, find.text('Weekend tips'));
    expect(find.byType(IncomeFormScreen), findsOneWidget);
  });

  testWidgets('empty state and the add button', (tester) async {
    await openFormAt(tester, '/incomes');
    expect(find.text('No income recorded'), findsOneWidget);
    expect(find.text('—'), findsOneWidget);
    await tapVisible(tester, find.bySemanticsLabel('Add income'));
    expect(find.byType(IncomeFormScreen), findsOneWidget);
  });

  testWidgets('swipe deletes after confirming', (tester) async {
    final db = await openFormAt(
      tester,
      '/incomes',
      seed: (db) => seedIncome(db, 'Delivery', 100),
    );
    await tester.drag(find.text('Delivery').first, const Offset(-300, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await drainIo(tester);
    expect(
      await tester.runAsync(() => IncomeRepository(db).list(testCar)),
      isEmpty,
    );
  });
}
