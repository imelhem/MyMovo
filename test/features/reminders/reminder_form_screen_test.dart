import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/reminders/reminders.dart';
import 'package:mymovo/data/reminders/task_duplicates.dart';
import 'package:mymovo/data/vehicles/vehicles.dart';
import 'package:mymovo/features/reminders/reminder_form_screen.dart';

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
  expect(find.byType(ReminderFormScreen), findsOneWidget);
  return db;
}

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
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

/// Picks (or adds) [name] in the list field labelled [label].
Future<void> pick(WidgetTester tester, String label, String name) async {
  await tapVisible(tester, find.bySemanticsLabel(label).last);
  await tester.enterText(field('Search or add $label'), name);
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await drainIo(tester);
}

Future<List<Reminder>> reminders(WidgetTester tester, AppDatabase db) async =>
    (await tester.runAsync(() => ReminderRepository(db).list(car)))!;

void main() {
  test('task names match without accents, case or punctuation', () {
    expect(taskKey('Cambio de aceite – Ñandú!'), 'cambiodeaceitenandu');
    expect(taskKey('Замена ёлки'), 'заменаелки');
    expect(taskKey('  '), '');
  });

  testWidgets('creates a one-time service reminder by odometer', (
    tester,
  ) async {
    final db = await openForm(tester, '/reminder-form');
    expect(find.text('New Reminder'), findsOneWidget);
    expect(find.text('Current: 1,000 km'), findsOneWidget);
    await pick(tester, 'Service type', 'Oil change');
    await tester.enterText(field('Odometer (km)'), '6000');
    await tapVisible(tester, find.text('Create reminder'));
    final r = (await reminders(tester, db)).single;
    // The seeded list item is selected, with its own spelling.
    expect(r.title, 'Oil Change');
    expect(r.kind, ReminderKind.maintenance);
    expect(r.category, 'Oil Change');
    expect(r.dueOdometer, 6000);
    expect(r.dueDate, isNull);
    expect(r.frequencyType, isNull);
    expect(find.byType(ReminderFormScreen), findsNothing);
  });

  testWidgets('a recurring expense by date stores months as days', (
    tester,
  ) async {
    final db = await openForm(tester, '/reminder-form?suggestion=insurance');
    // The suggestion preselects an expense reminder by date.
    expect(field('Odometer (km)'), findsNothing);
    expect(find.text('Due date'), findsOneWidget);
    await tapVisible(tester, find.bySemanticsLabel('Recurring'));
    expect(find.bySemanticsLabel('Whichever comes first'), findsNothing);
    await tester.enterText(field('Every'), '2');
    await tapVisible(tester, find.bySemanticsLabel('Months'));
    await tester.enterText(field('Repeat times (empty = forever)'), '3');
    await tapVisible(tester, find.text('Create reminder'));
    final r = (await reminders(tester, db)).single;
    expect(r.title, 'Insurance');
    expect(r.kind, ReminderKind.expense);
    expect(r.frequencyType, 'days');
    expect(r.frequencyValue, 60);
    expect(r.periodUnit, 'month');
    expect(r.periodValue, 2);
    expect(r.repeatCount, 3);
    expect(r.dueOdometer, isNull);
  });

  testWidgets('validates the type, interval and repeat count', (tester) async {
    final db = await openForm(tester, '/reminder-form');
    await tapVisible(tester, find.bySemanticsLabel('Recurring'));
    await tester.enterText(field('Repeat times (empty = forever)'), '1.5');
    await tapVisible(tester, find.text('Create reminder'));
    expect(find.text('Select a service type.'), findsOneWidget);
    expect(
      find.text('Enter a repeat interval greater than 0.'),
      findsOneWidget,
    );
    expect(find.text('Enter a whole number of times.'), findsOneWidget);
    expect(await reminders(tester, db), isEmpty);
  });

  testWidgets('edits a whichever-first reminder in place', (tester) async {
    final db = await openForm(
      tester,
      '/reminder-form?id=1',
      seed: (db) async {
        await ReminderRepository(db).create(
          ReminderInput(
            vehicleId: car,
            title: 'Tires',
            kind: ReminderKind.maintenance,
            category: 'Tires',
            dueDate: '2027-03-01',
            dueOdometer: 9000,
            description: 'Winter set',
          ),
        );
      },
    );
    expect(find.text('Edit Reminder'), findsOneWidget);
    expect(find.text('9000'), findsOneWidget);
    expect(find.text('2027-03-01'), findsOneWidget);
    expect(find.text('Winter set'), findsOneWidget);
    await tapVisible(tester, find.bySemanticsLabel('Date'));
    await tapVisible(tester, find.text('Save changes'));
    final r = (await reminders(tester, db)).single;
    expect(r.dueOdometer, isNull);
    expect(r.dueDate, '2027-03-01');
    expect(r.description, 'Winter set');
  });

  testWidgets('a same-named open task offers the existing one', (tester) async {
    final db = await openForm(
      tester,
      '/reminder-form',
      seed: (db) async {
        await ReminderRepository(db).create(
          ReminderInput(
            vehicleId: car,
            title: 'Oil change',
            kind: ReminderKind.maintenance,
            category: 'Oil change',
            dueOdometer: 5000,
          ),
        );
      },
    );
    await pick(tester, 'Service type', 'Oil change');
    await tapVisible(tester, find.text('Create reminder'));
    expect(find.text('Similar task already exists'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await drainIo(tester);
    expect(await reminders(tester, db), hasLength(1));
    expect(find.byType(ReminderFormScreen), findsOneWidget);

    await tapVisible(tester, find.text('Create reminder'));
    await tester.tap(find.text('Create anyway'));
    await drainIo(tester);
    expect(await reminders(tester, db), hasLength(2));
  });

  testWidgets('Open existing replaces the form with that task', (tester) async {
    await openForm(
      tester,
      '/reminder-form',
      seed: (db) async {
        await ReminderRepository(db).create(
          ReminderInput(
            vehicleId: car,
            title: 'Óil chânge',
            kind: ReminderKind.maintenance,
            dueOdometer: 5000,
          ),
        );
      },
    );
    await pick(tester, 'Service type', 'Oil change');
    await tapVisible(tester, find.text('Create reminder'));
    await tester.tap(find.text('Open existing'));
    await drainIo(tester);
    expect(find.text('Edit Reminder'), findsOneWidget);
    expect(find.text('5000'), findsOneWidget);
  });
}
