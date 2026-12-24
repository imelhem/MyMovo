import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/app/app.dart';
import 'package:mymovo/app/bootstrap.dart';
import 'package:mymovo/app/theme.dart';
import 'package:mymovo/core/dates.dart';
import 'package:mymovo/data/checklists/checklists.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/db/open_database.dart';
import 'package:mymovo/data/logs/expenses.dart';
import 'package:mymovo/data/logs/fuel_logs.dart';
import 'package:mymovo/data/reminders/reminders.dart';
import 'package:mymovo/data/vehicles/vehicles.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppDatabase> pumpGarage(
  WidgetTester tester, {
  String language = 'en',
  String theme = 'light',
  Future<void> Function(AppDatabase db)? seed,
}) async {
  SharedPreferences.setMockInitialValues({PrefKeys.language: language});
  final prefs = await SharedPreferences.getInstance();
  final db = openMemoryDatabase();
  addTearDown(db.close);
  final ready = await tester.runAsync(() async {
    await seed?.call(db);
    await db.customStatement(
      "INSERT INTO app_settings (key, value) VALUES ('theme', ?) ON CONFLICT(key) DO UPDATE SET value = excluded.value",
      [theme],
    );
    return prepareSession(db, prefs, deviceLocales: [Locale(language)]);
  });
  await tester.pumpWidget(
    ProviderScope(overrides: ready!.overrides, child: const MyMovoApp()),
  );
  await settle(tester);
  return db;
}

/// Lets the dashboard's database reads finish, then settles the frames.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pumpAndSettle();
  }
}

Future<void> seedVehicle(AppDatabase db) async {
  final car = (await VehicleRepository(db).create(
    const NewVehicle(
      make: 'Toyota',
      model: 'Hilux',
      name: 'Work truck',
      plate: 'ABC-1',
      odometer: 1000,
    ),
  ))!.id;
  final today = todayIso();
  await FuelLogRepository(db).create(
    FuelLogInput(
      vehicleId: car,
      date: today,
      time: '08:00',
      odometer: 1000,
      liters: 40,
      cost: 60,
      pricePerLiter: 1.5,
      fullTank: true,
      station: null,
      fuelType: 'Diesel',
    ),
  );
  await ExpenseRepository(db).create(
    ExpenseInput(
      vehicleId: car,
      date: today,
      time: '09:00',
      category: 'Parking',
      amount: 5,
      description: null,
    ),
  );
  await ReminderRepository(db).create(
    ReminderInput(
      vehicleId: car,
      title: 'Insurance',
      dueDate: isoDate(DateTime.now().add(const Duration(days: 3))),
    ),
  );
  await ChecklistRepository(db).createRun(
    ChecklistRunInput(
      vehicleId: car,
      date: today,
      items: const [
        (label: 'Lights', checked: true),
        (label: 'Tyres', checked: false),
      ],
    ),
  );
}

Color? textColor(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text).first).style?.color;

void main() {
  testWidgets('dashboard shows the vehicle, counts, spend and activity', (
    tester,
  ) async {
    await pumpGarage(tester, seed: seedVehicle);
    expect(find.text('Work truck'), findsOneWidget);
    // Due soon counts the insurance reminder (3 days out).
    expect(find.text('1'), findsWidgets);
    // Spend this month: fuel 60 + parking 5, in palette.amber (JS colour).
    expect(find.text(r'$65.00'), findsOneWidget);
    expect(textColor(tester, r'$65.00'), AppPalette.light.amber);
    // "View all" links are text-brand.
    expect(textColor(tester, 'View all'), AppPalette.light.brand);
    // The pending checklist run shows its progress.
    expect(find.text('1/2 checked'), findsOneWidget);
    expect(find.text('50%'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Parking'), 300);
    expect(find.text('Today'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dark theme uses the legacy dark palette', (tester) async {
    await pumpGarage(tester, theme: 'dark', seed: seedVehicle);
    expect(textColor(tester, r'$65.00'), AppPalette.dark.amber);
    expect(textColor(tester, 'View all'), AppPalette.dark.brand);
  });

  testWidgets('a record expands, and delete asks first', (tester) async {
    final db = await pumpGarage(tester, seed: seedVehicle);
    await tester.scrollUntilVisible(find.text('Parking'), 300);
    await tester.tap(find.text('Parking'));
    await tester.pumpAndSettle();
    expect(find.text('View'), findsOneWidget);
    expect(find.text('No note'), findsOneWidget);
    await tester.ensureVisible(find.text('Delete'));
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(
      find.text('Delete this Expense? This cannot be undone.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Delete').last);
    await settle(tester);
    final left = await tester.runAsync(() => ExpenseRepository(db).list(null));
    expect(left, isEmpty);
  });

  testWidgets('Arabic lays out right to left without overflow', (tester) async {
    await pumpGarage(tester, language: 'ar', seed: seedVehicle);
    expect(tester.takeException(), isNull);
    final dir = Directionality.of(tester.element(find.text('Work truck')));
    expect(dir, TextDirection.rtl);
    await tester.scrollUntilVisible(find.text('Parking'), 300);
    expect(tester.takeException(), isNull);
  });
}
