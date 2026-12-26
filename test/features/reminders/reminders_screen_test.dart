import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/app/session.dart';
import 'package:mymovo/data/users/users.dart';
import 'package:mymovo/app/ionicons.dart';
import 'package:mymovo/app/theme.dart';
import 'package:mymovo/core/dates.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/reminders/reminders.dart';
import 'package:mymovo/data/schedules/schedules.dart';
import 'package:mymovo/data/vehicles/vehicles.dart';
import 'package:mymovo/features/logs/maintenance_form_screen.dart';

import '../../support/pump_app.dart';

Future<void> seed(AppDatabase db) async {
  final car = (await VehicleRepository(db).create(
    const NewVehicle(
      make: 'Toyota',
      model: 'Hilux',
      name: 'Work truck',
      odometer: 1000,
    ),
  ))!.id;
  await ReminderRepository(db).create(
    ReminderInput(
      vehicleId: car,
      title: 'Insurance',
      category: 'Insurance',
      dueDate: isoDate(DateTime.now().add(const Duration(days: 3))),
    ),
  );
  await ScheduleRepository(db).create(
    MaintenanceScheduleInput(
      vehicleId: car,
      name: 'Oil',
      distanceInterval: 5000,
      lastDistance: 1000,
    ),
  );
}

Future<AppDatabase> openReminders(
  WidgetTester tester, {
  String language = 'en',
  List<Override> overrides = const [],
}) async {
  final db = await pumpMyMovo(
    tester,
    language: language,
    seed: seed,
    overrides: overrides,
  );
  await tester.tap(find.byIcon(Ionicons.notifications));
  await settle(tester);
  return db;
}

class _Viewer extends SessionController {
  @override
  SessionState build() => const SessionState(
    user: AppUser(
      id: 1,
      name: 'Vic',
      role: UserRole.viewer,
      pin: null,
      isActive: true,
      createdAt: '',
    ),
    lockEnabled: true,
    personalMode: false,
    ready: true,
  );
}

Finder labelled(String s) =>
    find.byWidgetPredicate((w) => w is Semantics && w.properties.label == s);

void main() {
  testWidgets('a viewer can look but not add, edit, delete or log', (
    tester,
  ) async {
    await openReminders(
      tester,
      overrides: [sessionProvider.overrideWith(_Viewer.new)],
    );
    expect(find.text('Insurance'), findsOneWidget);
    expect(labelled('Add'), findsNothing);
    expect(find.text('SUGGESTED'), findsNothing);
    await tester.tap(find.text('Insurance'));
    await tester.pumpAndSettle();
    expect(find.text('OVERVIEW'), findsOneWidget);
    expect(find.text('Edit'), findsNothing);
    expect(find.text('Delete'), findsNothing);
    expect(find.text('Log expense'), findsNothing);
  });

  testWidgets('lists reminders and services with legacy colours', (
    tester,
  ) async {
    await openReminders(tester);
    expect(find.text('Insurance'), findsOneWidget);
    expect(find.text('Oil'), findsOneWidget);
    // "Due soon" tile and status are palette.amber.
    final soon = tester.widget<Text>(find.text('Due soon').last);
    expect(soon.style?.color, AppPalette.light.amber);
    // Insurance is taken, so the footer suggests the others but not it.
    await tester.scrollUntilVisible(
      find.text('Taxes'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Tire Rotation'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('filters one-time and repeating', (tester) async {
    await openReminders(tester);
    await tester.tap(find.text('Repeating').first);
    await tester.pumpAndSettle();
    expect(find.text('Insurance'), findsNothing);
    expect(find.text('Oil'), findsOneWidget);
    await tester.tap(find.text('One-time').first);
    await tester.pumpAndSettle();
    expect(find.text('Insurance'), findsOneWidget);
    expect(find.text('Oil'), findsNothing);
  });

  testWidgets('details open, and delete asks before removing', (tester) async {
    final db = await openReminders(tester);
    await tester.tap(find.text('Insurance'));
    await tester.pumpAndSettle();
    expect(find.text('OVERVIEW'), findsOneWidget);
    expect(find.text('Log expense'), findsNothing);
    await tester.ensureVisible(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(
      find.text('Delete "Insurance"? This cannot be undone.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Delete'));
    await settle(tester);
    expect(find.text('OVERVIEW'), findsNothing);
    final left = await tester.runAsync(() => ReminderRepository(db).list(null));
    expect(left!.map((r) => r.title), isNot(contains('Insurance')));
  });

  testWidgets('Log service prepares the schedule reminder and opens the form', (
    tester,
  ) async {
    final db = await openReminders(tester);
    await tester.tap(find.text('Oil'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Log service'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log service'));
    await drainIo(tester);
    expect(find.byType(MaintenanceFormScreen), findsOneWidget);
    expect(find.text('New Service'), findsOneWidget);
    final reminders = await tester.runAsync(
      () => ReminderRepository(db).list(null),
    );
    expect(reminders!.where((r) => r.scheduleId != null), hasLength(1));
  });

  testWidgets('all vehicles scope from the picker', (tester) async {
    await openReminders(tester);
    await tester.tap(find.text('Work truck'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All vehicles').last);
    await settle(tester);
    // App UI design: the pill names the scope.
    expect(find.text('All vehicles'), findsOneWidget);
    expect(find.text('Insurance'), findsOneWidget);
  });

  testWidgets('Arabic lays out right to left without overflow', (tester) async {
    await openReminders(tester, language: 'ar');
    expect(tester.takeException(), isNull);
    expect(
      Directionality.of(tester.element(find.text('Insurance'))),
      TextDirection.rtl,
    );
  });
}
