import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/logs/expenses.dart';
import 'package:mymovo/data/logs/fuel_logs.dart';
import 'package:mymovo/features/logs/history_screen.dart';

import '../../support/form_helpers.dart';
import '../../support/pump_app.dart';

Future<void> seed(AppDatabase db) async {
  await FuelLogRepository(db).create(
    FuelLogInput(
      vehicleId: testCar,
      date: '2026-12-01',
      odometer: 1100,
      liters: 40,
      cost: 80,
      pricePerLiter: 2,
      fullTank: true,
      station: 'Shell Central',
    ),
  );
  await ExpenseRepository(db).create(
    ExpenseInput(
      vehicleId: testCar,
      date: '2026-12-02',
      category: 'Parking',
      categories: const ['Parking'],
      items: const [(category: 'Parking', amount: 15)],
      amount: 15,
      description: 'Airport',
    ),
  );
}

void main() {
  testWidgets('search filters by text and type, then shows no matches', (
    tester,
  ) async {
    await openFormAt(tester, '/history', seed: seed);
    expect(find.byType(HistoryScreen), findsOneWidget);
    expect(find.textContaining('Shell Central'), findsWidgets);
    expect(find.textContaining('Parking'), findsWidgets);

    await tester.tap(find.bySemanticsLabel('Search records'));
    await tester.pump();
    expect(find.text('Showing 2 of 2 records'), findsOneWidget);
    await tester.enterText(find.byType(EditableText).first, 'shell');
    await tester.pump();
    expect(find.text('Showing 1 of 2 records'), findsOneWidget);
    expect(find.textContaining('Parking'), findsNothing);

    await tester.enterText(find.byType(EditableText).first, '');
    await tester.tap(find.bySemanticsLabel(RegExp(r'^Expense \(1\)$')));
    await tester.pump();
    expect(find.text('Showing 1 of 1 records'), findsOneWidget);
    await tester.enterText(find.byType(EditableText).first, 'zzz');
    await tester.pump();
    expect(find.text('No matches'), findsOneWidget);
  });

  testWidgets('empty history', (tester) async {
    await openFormAt(tester, '/history');
    expect(find.text('No records yet'), findsOneWidget);
  });
}
