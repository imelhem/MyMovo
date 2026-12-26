import 'package:drift/drift.dart' show Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/logs/maintenance.dart';
import 'package:mymovo/data/reminders/reminders.dart';
import 'package:mymovo/data/safety/safety_checks.dart';
import 'package:mymovo/data/schedules/schedules.dart';
import 'package:mymovo/data/vehicles/vehicles.dart';
import 'package:mymovo/features/logs/maintenance_form_screen.dart';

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
  expect(find.byType(MaintenanceFormScreen), findsOneWidget);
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
  await tapVisible(tester, find.bySemanticsLabel('Select service types').last);
  // Enter selects an existing match, or adds the name.
  await tester.enterText(field('Search or add Service types'), name);
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await drainIo(tester);
  await tester.tap(find.textContaining('Done').last);
  await drainIo(tester);
}

Future<List<MaintenanceRecord>> records(
  WidgetTester tester,
  AppDatabase db,
) async => (await tester.runAsync(() => MaintenanceRepository(db).list(car)))!;

Future<int> linkCount(
  WidgetTester tester,
  AppDatabase db,
  int reminderId,
) async => (await tester.runAsync(
  () => db
      .customSelect(
        'SELECT maintenance_id FROM reminder_log_links WHERE reminder_id = ? AND maintenance_id IS NOT NULL',
        variables: [Variable(reminderId)],
      )
      .get(),
))!.length;

void main() {
  testWidgets('adds a corrective service with per-type costs', (tester) async {
    final db = await openForm(tester, '/maintenance-form');
    expect(find.text('New Service'), findsOneWidget);
    expect(find.text('Odometer (km)'), findsOneWidget);
    expect(find.text('1001'), findsOneWidget);

    await tapVisible(tester, find.bySemanticsLabel('Corrective'));
    await pickType(tester, 'Brake pads');
    await pickType(tester, 'Labour');
    // App UI design: each chosen type gets a cost row with a remove button.
    expect(find.bySemanticsLabel('Remove Brake pads'), findsOneWidget);
    await tester.enterText(field('Brake pads'), '60');
    await tester.enterText(field('Labour'), '40');
    await tester.enterText(field('Discount'), '10');
    await tester.pump();
    expect(
      tester.widget<Text>(find.byKey(const Key('service-total'))).data,
      contains('90.00'),
    );

    await tapVisible(tester, find.text('Add service'));
    final r = (await records(tester, db)).single;
    expect(r.type, MaintenanceKind.corrective);
    expect(r.totalCost, 90);
    expect(r.cost, 90);
    expect(r.discount, 10);
    expect(r.odometer, 1001);
    expect(r.serviceTypes, ['Brake pads', 'Labour']);
    expect(find.byType(MaintenanceFormScreen), findsNothing);
    // The garage underneath reloads when the form closes.
    await drainIo(tester);
    expect(find.text(r'$90.00'), findsOneWidget);
  });

  testWidgets('requires a service type; removing a cost row drops its type', (
    tester,
  ) async {
    final db = await openForm(tester, '/maintenance-form');
    await tapVisible(tester, find.text('Add service'));
    expect(find.text('Select at least one service type.'), findsOneWidget);

    await pickType(tester, 'Wipers');
    expect(field('Wipers'), findsOneWidget);
    await tapVisible(tester, find.bySemanticsLabel('Remove Wipers'));
    expect(field('Wipers'), findsNothing);
    await tapVisible(tester, find.text('Add service'));
    expect(find.text('Select at least one service type.'), findsOneWidget);
    expect(await records(tester, db), isEmpty);
  });

  testWidgets('editing keeps the kind and the parts and labour costs', (
    tester,
  ) async {
    final db = await openForm(
      tester,
      '/maintenance-form?id=1',
      seed: (db) async {
        await MaintenanceRepository(db).create(
          MaintenanceInput(
            vehicleId: car,
            date: '2026-12-01',
            title: 'Oil change',
            type: MaintenanceKind.other,
            serviceType: 'Oil',
            serviceTypes: const ['Oil'],
            items: const [(serviceType: 'Oil', amount: 30)],
            description: null,
            cost: 30,
            partsCost: 10,
            laborCost: 20,
            totalCost: 30,
            odometer: 1200,
          ),
        );
      },
    );
    expect(find.text('Edit Service'), findsOneWidget);
    expect(find.text('Oil change'), findsOneWidget);
    expect(find.text('1200'), findsOneWidget);
    await tester.enterText(field('Oil'), '45');
    await tapVisible(tester, find.text('Save changes'));
    final r = (await records(tester, db)).single;
    expect(r.totalCost, 45);
    expect(r.type, MaintenanceKind.other);
    expect(r.partsCost, 10);
    expect(r.laborCost, 20);
  });

  testWidgets('a schedule reminder prefills the meter now, not the due meter', (
    tester,
  ) async {
    late int reminderId;
    final db = await openForm(
      tester,
      '/maintenance-form?reminderId=1',
      seed: (db) async {
        // The reminder must belong to a due schedule, or the startup sync
        // removes it.
        final schedule = await ScheduleRepository(db).create(
          MaintenanceScheduleInput(
            vehicleId: car,
            name: 'Timing belt',
            distanceInterval: 500,
            lastDistance: 0,
          ),
        );
        reminderId = (await ReminderRepository(db).create(
          ReminderInput(
            vehicleId: car,
            title: 'Timing belt',
            kind: ReminderKind.maintenance,
            dueOdometer: 500,
            description: '[schedule:${schedule!.id}]\nReplace belt',
          ),
        ))!.id;
      },
    );
    // No category: the title is the service type.
    expect(field('Timing belt'), findsOneWidget);
    expect(find.text('1000'), findsOneWidget);
    expect(find.text('Replace belt'), findsOneWidget);
    expect(find.text(SafetyText.note), findsNothing);
    await tester.enterText(field('Timing belt'), '300');
    await tapVisible(tester, find.text('Add service'));
    expect(await linkCount(tester, db, reminderId), 1);
    expect((await records(tester, db)).single.totalCost, 300);
  });

  testWidgets('a safety-check reminder notes that a zero cost is fine', (
    tester,
  ) async {
    late int reminderId;
    final db = await openForm(
      tester,
      '/maintenance-form?reminderId=1',
      seed: (db) async {
        final plans = await SafetyCheckRepository(db).sync(car);
        reminderId = plans.first.reminderId!;
      },
    );
    expect(reminderId, 1);
    expect(find.text(SafetyText.note), findsOneWidget);
    await tapVisible(tester, find.text('Add service'));
    await tester.tap(find.text('Save anyway'));
    await drainIo(tester);
    expect(await linkCount(tester, db, reminderId), 1);
    expect((await records(tester, db)).single.totalCost, 0);
  });
}

abstract final class SafetyText {
  static const note = 'Routine inspection - a zero-cost check can be saved.';
}
