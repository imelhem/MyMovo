import 'package:material_ui/material_ui.dart'
    show Offset, Scrollable, TextField;
import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/logs/expenses.dart';
import 'package:mymovo/data/logs/fuel_logs.dart';
import 'package:mymovo/features/logs/log_screen.dart';

import '../../support/form_helpers.dart';

Future<List<FuelLog>> fuelLogs(WidgetTester tester, AppDatabase db) async =>
    (await tester.runAsync(() => FuelLogRepository(db).list(testCar)))!;

Future<List<Expense>> expenses(WidgetTester tester, AppDatabase db) async =>
    (await tester.runAsync(() => ExpenseRepository(db).list(testCar)))!;

/// The field labelled [label]; the label may carry its hint after a newline.
Finder labelled(String label) => find.descendant(
  of: find.bySemanticsLabel(RegExp('^${RegExp.escape(label)}(\n|\$)')),
  matching: find.byType(TextField),
);

String textOf(WidgetTester tester, String label) =>
    tester.widget<TextField>(labelled(label)).controller!.text;

Future<void> tapSave(WidgetTester tester) async {
  final save = find.text('Save log');
  await tester.scrollUntilVisible(
    save,
    200,
    scrollable: find
        .descendant(
          of: find.byType(LogScreen),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tapVisible(tester, save);
}

void main() {
  group('applyQuickChange', () {
    test('amount and price derive the total', () {
      final r = applyQuickChange(
        field: QuickSynced.liters,
        text: '40',
        liters: '',
        price: '1.5',
        cost: '',
        derived: QuickSynced.cost,
      );
      expect(
        (r.liters, r.price, r.cost, r.derived),
        ('40', '1.5', '60.00', QuickSynced.cost),
      );
    });

    test(
      'a total derives the amount, and a price edit then keeps doing so',
      () {
        final r = applyQuickChange(
          field: QuickSynced.cost,
          text: '30',
          liters: '10',
          price: '2',
          cost: '20',
          derived: QuickSynced.cost,
        );
        expect((r.liters, r.derived), ('15.00', QuickSynced.liters));
        final again = applyQuickChange(
          field: QuickSynced.price,
          text: '3',
          liters: r.liters,
          price: r.price,
          cost: r.cost,
          derived: r.derived,
        );
        expect((again.liters, again.cost), ('10.00', '30'));
      },
    );

    test('blank or invalid numbers derive nothing', () {
      expect(parseQuickNum(' '), isNull);
      expect(parseQuickNum('abc'), isNull);
      expect(parseQuickNum('0x10'), 16);
    });
  });

  testWidgets('logs a fill-up from the quick log', (tester) async {
    final db = await openFormAt(tester, '/log');
    expect(find.byType(LogScreen), findsOneWidget);
    expect(textOf(tester, 'Odometer (km)'), '1001');
    await tester.enterText(labelled('Amount (L)'), '40');
    await tester.enterText(labelled('Price per L'), '1.5');
    await tester.pump();
    // The total sits on the accent fill below the field group.
    await tester.scrollUntilVisible(
      find.text('Total cost'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(LogScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(textOf(tester, 'Total cost'), '60.00');
    await tapSave(tester);
    final log = (await fuelLogs(tester, db)).single;
    expect(log.odometer, 1001);
    expect(log.liters, 40);
    expect(log.cost, 60);
    expect(log.pricePerLiter, 1.5);
    expect(find.byType(LogScreen), findsNothing);
  });

  testWidgets('the fuel odometer must pass the last reading', (tester) async {
    final db = await openFormAt(tester, '/log');
    await tester.enterText(labelled('Odometer (km)'), '1000');
    await tester.enterText(labelled('Amount (L)'), '40');
    await tester.enterText(labelled('Price per L'), '1.5');
    await tapSave(tester);
    await tester.drag(
      find
          .descendant(
            of: find.byType(LogScreen),
            matching: find.byType(Scrollable),
          )
          .first,
      const Offset(0, 2000),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Must be greater than the last recorded value (1,000 km).'),
      findsOneWidget,
    );
    expect(await fuelLogs(tester, db), isEmpty);
  });

  testWidgets('logs an expense, with validation first', (tester) async {
    final db = await openFormAt(tester, '/log?segment=expense');
    await tapSave(tester);
    expect(find.text('Category is required.'), findsOneWidget);
    expect(find.text('Enter an amount greater than 0.'), findsOneWidget);

    await tapVisible(tester, find.text('Parking'));
    await tester.enterText(labelled('Amount'), '20');
    await tester.enterText(labelled('Discount'), '25');
    await tapSave(tester);
    expect(find.text('Discount cannot exceed the amount.'), findsOneWidget);

    await tester.enterText(labelled('Discount'), '5');
    await tapSave(tester);
    final expense = (await expenses(tester, db)).single;
    expect(expense.category, 'Parking');
    expect(expense.amount, 15);
    expect(expense.discount, 5);
    expect(expense.odometer, 1001);
  });
}
