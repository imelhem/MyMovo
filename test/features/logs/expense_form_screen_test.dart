import 'package:drift/drift.dart' show Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/logs/expenses.dart';
import 'package:mymovo/data/reminders/reminders.dart';
import 'package:mymovo/data/vehicles/vehicles.dart';
import 'package:mymovo/features/logs/expense_form_screen.dart';

import '../../support/pump_app.dart';

late int car;

Future<AppDatabase> openForm(
  WidgetTester tester,
  String location, {
  Future<void> Function(AppDatabase db)? seed,
}) async {
  final db = await pumpMyMovo(
    tester,
    seed: (db) async {
      car = (await VehicleRepository(db).create(
        const NewVehicle(make: 'Toyota', model: 'Corolla', odometer: 1000),
      ))!.id;
      await seed?.call(db);
    },
  );
  GoRouter.of(tester.element(find.byType(Scaffold).first)).push(location);
  await drainIo(tester);
  expect(find.byType(ExpenseFormScreen), findsOneWidget);
  return db;
}

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  // A focused field scrolls itself back into view on every rebuild.
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await drainIo(tester);
}

Finder field(String label) => find.descendant(
  of: find.bySemanticsLabel(label),
  matching: find.byType(TextField),
);

Future<void> pickType(WidgetTester tester, String name) async {
  await tapVisible(tester, find.bySemanticsLabel('Select expense types').last);
  // Enter selects the existing match (the list itself is taller than the
  // test screen).
  await tester.enterText(field('Search or add Expense types'), name);
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await drainIo(tester);
  await tester.tap(find.textContaining('Done').last);
  await drainIo(tester);
}

Future<List<Expense>> expenses(WidgetTester tester, AppDatabase db) async =>
    (await tester.runAsync(() => ExpenseRepository(db).list(car)))!;

void main() {
  testWidgets('adds an expense with per-type costs and a discount', (
    tester,
  ) async {
    final db = await openForm(tester, '/expense-form');
    expect(find.text('New Expense'), findsOneWidget);
    // Prefilled one above the last known reading.
    expect(find.text('1001'), findsOneWidget);
    expect(find.text('Last recorded: 1,000 km'), findsOneWidget);

    await pickType(tester, 'Parking');
    await pickType(tester, 'Tolls');
    await tester.enterText(field('Parking'), '12.5');
    await tester.enterText(field('Tolls'), '4');
    await tester.enterText(field('Discount'), '1.5');
    await tester.pump();
    expect(
      tester.widget<Text>(find.byKey(const Key('expense-total'))).data,
      contains('15.00'),
    );

    await tapVisible(tester, find.text('Add expense'));
    final saved = await expenses(tester, db);
    expect(saved, hasLength(1));
    final e = saved.single;
    expect(e.amount, 15);
    expect(e.discount, 1.5);
    expect(e.odometer, 1001);
    expect(
      [for (final i in e.items) (i.category, i.amount)],
      [('Parking', 12.5), ('Tolls', 4)],
    );
    expect(find.byType(ExpenseFormScreen), findsNothing);
  });

  testWidgets('requires an expense type and a valid discount', (tester) async {
    final db = await openForm(tester, '/expense-form');
    await tapVisible(tester, find.text('Add expense'));
    expect(find.text('Select at least one expense type.'), findsOneWidget);

    await pickType(tester, 'Fuel');
    await tester.enterText(field('Fuel'), '5');
    await tester.enterText(field('Discount'), '9');
    await tapVisible(tester, find.text('Add expense'));
    expect(find.text('Discount cannot exceed the total cost.'), findsOneWidget);
    expect(await expenses(tester, db), isEmpty);
  });

  testWidgets('a zero total asks before saving', (tester) async {
    final db = await openForm(tester, '/expense-form');
    await pickType(tester, 'Fuel');
    await tapVisible(tester, find.text('Add expense'));
    expect(find.textContaining('ZERO'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await drainIo(tester);
    expect(await expenses(tester, db), isEmpty);
    await tapVisible(tester, find.text('Add expense'));
    await tester.tap(find.text('Save anyway'));
    await drainIo(tester);
    expect(await expenses(tester, db), hasLength(1));
  });

  testWidgets('edits a saved expense in place', (tester) async {
    late int id;
    final db = await openForm(
      tester,
      '/expense-form?id=1',
      seed: (db) async {
        id = (await ExpenseRepository(db).create(
          ExpenseInput(
            vehicleId: car,
            date: '2026-12-01',
            title: 'Old title',
            category: 'Tax',
            categories: const ['Tax'],
            items: const [(category: 'Tax', amount: 30)],
            description: null,
            amount: 30,
            odometer: 1200,
          ),
        )).id;
      },
    );
    expect(id, 1);
    expect(find.text('Edit Expense'), findsOneWidget);
    expect(find.text('Old title'), findsOneWidget);
    expect(find.text('30'), findsOneWidget);
    expect(find.text('1200'), findsOneWidget);
    await tester.enterText(field('Tax'), '45');
    await tapVisible(tester, find.text('Save changes'));
    final e = (await expenses(tester, db)).single;
    expect(e.amount, 45);
    expect(e.title, 'Old title');
  });

  testWidgets(
    'logging from a reminder prefills it and completes the reminder',
    (tester) async {
      late int reminderId;
      final db = await openForm(
        tester,
        '/expense-form?reminderId=1',
        seed: (db) async {
          reminderId = (await ReminderRepository(db).create(
            ReminderInput(
              vehicleId: car,
              title: 'Annual tax',
              kind: 'expense',
              category: 'Tax',
              dueOdometer: 5000,
              description: 'Pay at the office',
            ),
          ))!.id;
        },
      );
      expect(find.text('Annual tax'), findsOneWidget);
      expect(find.text('5000'), findsOneWidget);
      expect(find.text('Pay at the office'), findsOneWidget);
      await tester.enterText(field('Tax'), '80');
      await tapVisible(tester, find.text('Add expense'));
      final links = (await tester.runAsync(
        () => db
            .customSelect(
              'SELECT expense_id FROM reminder_log_links WHERE reminder_id = ?',
              variables: [Variable(reminderId)],
            )
            .get(),
      ))!;
      expect(links, hasLength(1));
      expect((await expenses(tester, db)).single.amount, 80);
    },
  );
}
