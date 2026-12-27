import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/reminders/reminders.dart';
import 'package:mymovo/data/schedules/schedules.dart';
import 'package:mymovo/data/vehicles/vehicles.dart';
import 'package:mymovo/features/logs/maintenance_form_screen.dart';
import 'package:mymovo/features/reminders/schedule_form_screen.dart';

import '../../support/pump_app.dart';

late int car;

Future<AppDatabase> openForm(
  WidgetTester tester,
  String location, {
  OdometerUnit unit = OdometerUnit.km,
  Future<void> Function(AppDatabase db)? seed,
}) async {
  final db = await pumpMyMovo(
    tester,
    seed: (db) async {
      car = (await VehicleRepository(db).create(
        NewVehicle(
          make: 'Toyota',
          model: 'Corolla',
          odometer: 1000,
          odometerUnit: unit,
        ),
      ))!.id;
      await seed?.call(db);
    },
  );
  GoRouter.of(tester.element(find.byType(Scaffold).first)).push(location);
  await drainIo(tester);
  expect(find.byType(ScheduleFormScreen), findsOneWidget);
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

String text(WidgetTester tester, String label) =>
    tester.widget<TextField>(field(label)).controller!.text;

Future<List<MaintenanceSchedule>> schedules(
  WidgetTester tester,
  AppDatabase db,
) async => (await tester.runAsync(() => ScheduleRepository(db).list(car)))!;

void main() {
  test('interval parsing tells empty from invalid and rounds', () {
    expect(parseInterval('  '), isNull);
    expect(parseInterval('abc'), invalidInterval);
    expect(parseInterval('0'), invalidInterval);
    expect(parseInterval('-3'), invalidInterval);
    expect(parseInterval('2.5'), 3);
  });

  testWidgets('a template link prefills in the vehicle unit', (tester) async {
    await openForm(
      tester,
      '/maintenance-schedule-form?template=oil_change',
      unit: OdometerUnit.mi,
    );
    expect(find.text('Repeating reminder'), findsOneWidget);
    expect(text(tester, 'Service'), 'Oil Change');
    expect(text(tester, 'Category'), 'Engine');
    // 10000 km in miles.
    expect(text(tester, 'Distance interval (mi)'), '6214');
    expect(text(tester, 'Time interval (days)'), '180');
  });

  testWidgets('a template pill fills the fields; tapping again deselects', (
    tester,
  ) async {
    final db = await openForm(tester, '/maintenance-schedule-form');
    await tapVisible(tester, find.bySemanticsLabel('Timing Belt'));
    expect(text(tester, 'Service'), 'Timing Belt');
    await tapVisible(tester, find.bySemanticsLabel('Timing Belt'));
    // Deselecting keeps what was filled in.
    expect(text(tester, 'Service'), 'Timing Belt');
    await tapVisible(tester, find.text('Add schedule'));
    final s = (await schedules(tester, db)).single;
    expect(s.name, 'Timing Belt');
    expect(s.distanceInterval, isNotNull);
    expect(find.byType(ScheduleFormScreen), findsNothing);
  });

  testWidgets('previews the next due distance and date', (tester) async {
    await openForm(tester, '/maintenance-schedule-form');
    expect(find.text('Next due'), findsNothing);
    await tapVisible(tester, find.bySemanticsLabel('Oil Change'));
    await tester.enterText(field('Last distance (km)'), '2000');
    await tester.pump();
    await tester.ensureVisible(find.text('Next due'));
    // 2,000 + 10,000 km; the date counts 180 days from today.
    expect(find.text('12,000 km'), findsOneWidget);
  });

  testWidgets('requires a name and at least one interval', (tester) async {
    final db = await openForm(tester, '/maintenance-schedule-form');
    await tapVisible(tester, find.text('Add schedule'));
    expect(find.text('This field is required.'), findsOneWidget);
    const noTrigger =
        'Set a distance interval or a time interval so this schedule can come due.';
    expect(find.text(noTrigger), findsOneWidget);

    // An invalid distance with no time counts as missing too; the message
    // then goes on the distance field.
    await tester.enterText(field('Service'), 'Wipers');
    await tester.enterText(field('Distance interval (km)'), 'abc');
    await tapVisible(tester, find.text('Add schedule'));
    expect(find.text(noTrigger), findsOneWidget);
    expect(find.text('Enter a valid number.'), findsNothing);

    await tester.enterText(field('Time interval (days)'), '365');
    await tapVisible(tester, find.text('Add schedule'));
    expect(find.text('Enter a valid number.'), findsOneWidget);
    expect(await schedules(tester, db), isEmpty);
  });

  testWidgets('edits a schedule and clears its last service date', (
    tester,
  ) async {
    final db = await openForm(
      tester,
      '/maintenance-schedule-form?id=1',
      seed: (db) async {
        await ScheduleRepository(db).create(
          MaintenanceScheduleInput(
            vehicleId: car,
            name: 'Coolant',
            category: 'Fluids',
            timeIntervalDays: 730,
            lastServiceDate: '2026-01-10',
            notes: 'Long-life',
          ),
        );
      },
    );
    expect(find.text('Edit repeating reminder'), findsOneWidget);
    expect(text(tester, 'Time interval (days)'), '730');
    expect(find.text('2026-01-10'), findsOneWidget);
    await tapVisible(tester, find.bySemanticsLabel('Clear last service date'));
    expect(find.text('2026-01-10'), findsNothing);
    await tester.enterText(field('Distance interval (km)'), '40000');
    await tapVisible(tester, find.text('Save changes'));
    final s = (await schedules(tester, db)).single;
    expect(s.distanceInterval, 40000);
    expect(s.lastServiceDate, isNull);
    expect(s.notes, 'Long-life');
  });

  testWidgets('a reminder with the same name is offered first', (tester) async {
    final db = await openForm(
      tester,
      '/maintenance-schedule-form',
      seed: (db) async {
        await ReminderRepository(db).create(
          ReminderInput(
            vehicleId: car,
            title: 'Wipers',
            kind: ReminderKind.maintenance,
            dueOdometer: 5000,
          ),
        );
      },
    );
    await tester.enterText(field('Service'), 'wipers');
    await tester.enterText(field('Time interval (days)'), '365');
    await tapVisible(tester, find.text('Add schedule'));
    expect(find.text('Similar task already exists'), findsOneWidget);
    await tester.tap(find.text('Create anyway'));
    await drainIo(tester);
    expect(await schedules(tester, db), hasLength(1));
  });

  testWidgets('Log service opens the service form for the schedule', (
    tester,
  ) async {
    await openForm(
      tester,
      '/maintenance-schedule-form?id=1',
      seed: (db) async {
        await ScheduleRepository(db).create(
          MaintenanceScheduleInput(
            vehicleId: car,
            name: 'Battery',
            distanceInterval: 500,
            lastDistance: 0,
          ),
        );
      },
    );
    await tapVisible(tester, find.text('Log service'));
    expect(find.byType(MaintenanceFormScreen), findsOneWidget);
    expect(find.text('New Service'), findsOneWidget);
  });
}
