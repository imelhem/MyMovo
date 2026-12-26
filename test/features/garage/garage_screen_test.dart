import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/app/theme.dart';
import 'package:mymovo/core/dates.dart';
import 'package:mymovo/data/checklists/checklists.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/logs/expenses.dart';
import 'package:mymovo/data/logs/fuel_logs.dart';
import 'package:mymovo/data/reminders/reminders.dart';
import 'package:mymovo/data/vehicles/vehicles.dart';

import '../../support/pump_app.dart';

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
    await pumpMyMovo(tester, seed: seedVehicle);
    // The odometer card leads, with the vehicle as its chip.
    expect(find.byKey(const Key('odometer-card')), findsOneWidget);
    expect(find.textContaining('Work truck'), findsOneWidget);
    // Due soon counts the insurance reminder (3 days out): one status line.
    expect(find.textContaining('1 due soon'), findsOneWidget);
    // Spend this month: fuel 60 + parking 5, on the accent-filled tile.
    expect(find.text(r'$65.00'), findsOneWidget);
    expect(textColor(tester, r'$65.00'), AppPalette.light.onAmberFill);
    // "View all" links are text-brand.
    expect(textColor(tester, 'View all'), AppPalette.light.brand);
    // The pending checklist run shows its progress.
    expect(find.text('1/2 checked'), findsOneWidget);
    expect(find.text('50%'), findsOneWidget);
    await tester.scrollUntilVisible(find.textContaining('Parking'), 300);
    expect(find.text('Today'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dark theme uses the legacy dark palette', (tester) async {
    await pumpMyMovo(tester, theme: 'dark', seed: seedVehicle);
    expect(textColor(tester, r'$65.00'), AppPalette.dark.onAmberFill);
    expect(textColor(tester, 'View all'), AppPalette.dark.brand);
  });

  testWidgets('a record expands, and delete asks first', (tester) async {
    final db = await pumpMyMovo(tester, seed: seedVehicle);
    await tester.scrollUntilVisible(find.textContaining('Parking'), 300);
    await tester.tap(find.textContaining('Parking'));
    await tester.pumpAndSettle();
    expect(find.text('View'), findsWidgets); // the row's and the reminder link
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
    await pumpMyMovo(tester, language: 'ar', seed: seedVehicle);
    expect(tester.takeException(), isNull);
    final dir = Directionality.of(
      tester.element(find.textContaining('Work truck')),
    );
    expect(dir, TextDirection.rtl);
    await tester.scrollUntilVisible(find.textContaining('Parking'), 300);
    expect(tester.takeException(), isNull);
  });

  group('search', () {
    Finder labelled(String s) => find.byWidgetPredicate(
      (w) => w is Semantics && w.properties.label == s,
    );

    testWidgets('filters every record, then closing restores the dashboard', (
      tester,
    ) async {
      await pumpMyMovo(tester, seed: seedVehicle);
      await tester.tap(labelled('Search records'));
      await tester.pumpAndSettle();
      // The dashboard sections give way to the search panel.
      expect(find.text(r'$65.00'), findsNothing);
      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('Showing 4 of 4 records'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'parking');
      await tester.pumpAndSettle();
      expect(find.text('Results (1)'), findsOneWidget);
      expect(find.textContaining('Parking'), findsOneWidget);
      expect(find.text('Showing 1 of 4 records'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pumpAndSettle();
      expect(find.text('No matches'), findsOneWidget);
      expect(find.text('Results (0)'), findsOneWidget);

      await tester.tap(labelled('Close search'));
      await tester.pumpAndSettle();
      expect(find.text(r'$65.00'), findsOneWidget);
      // Reopening starts from a clean query.
      await tester.tap(labelled('Search records'));
      await tester.pumpAndSettle();
      expect(find.text('Showing 4 of 4 records'), findsOneWidget);
    });
  });
}
