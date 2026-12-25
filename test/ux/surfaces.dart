// The five main surfaces (UX Phase 1, 2026-12-25): Garage, Reports,
// Reminders, Settings and the Add sheet, pumped over a seeded garage.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/app/ionicons.dart';
import 'package:mymovo/core/dates.dart';
import 'package:mymovo/core/platform/purchases/provider.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/logs/expenses.dart';
import 'package:mymovo/data/logs/fuel_logs.dart';
import 'package:mymovo/data/logs/incomes.dart';
import 'package:mymovo/data/logs/maintenance.dart';
import 'package:mymovo/data/logs/routes.dart';
import 'package:mymovo/data/reminders/reminders.dart';
import 'package:mymovo/data/vehicles/vehicles.dart';

import '../support/fake_store.dart';
import '../support/pump_app.dart';

enum Surface {
  garage('/'),
  reports('/reports'),
  reminders('/maintenance/reminders'),
  settings('/settings'),
  addSheet('/');

  const Surface(this.location);
  final String location;
}

/// Text the user typed (vehicle identity, a reminder title): shown as
/// entered in every language.
const userData = ['Toyota', 'Hilux', 'Work truck', 'ABC-1', 'Insurance'];

/// A garage with one of each common record. List values are the English
/// names the app seeds (Parking, Oil Change, Rental, Business trip), which
/// the timeline translates for display.
Future<void> seedGarage(AppDatabase db) async {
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
  final yesterday = isoDate(DateTime.now().subtract(const Duration(days: 1)));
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
  await ExpenseRepository(db).create(
    ExpenseInput(
      vehicleId: car,
      date: yesterday,
      time: '10:00',
      category: 'Other',
      amount: 12,
      description: null,
    ),
  );
  await MaintenanceRepository(db).create(
    MaintenanceInput(
      vehicleId: car,
      date: yesterday,
      time: '11:00',
      serviceType: 'Oil Change',
      description: null,
      cost: 45,
    ),
  );
  await IncomeRepository(db).create(
    IncomeInput(vehicleId: car, date: yesterday, source: 'Rental', amount: 90),
  );
  await RouteRepository(db).create(
    RouteInput(
      vehicleId: car,
      routeType: RouteType.trip,
      startDate: yesterday,
      startTime: '07:00',
      distance: 32,
      reason: 'Business trip',
    ),
  );
  await ReminderRepository(db).create(
    ReminderInput(
      vehicleId: car,
      title: 'Insurance',
      dueDate: isoDate(DateTime.now().add(const Duration(days: 3))),
    ),
  );
}

/// A phone-sized view (390x844 logical, 3x), safe areas as on a notched
/// phone, so the floating tab bar sits where it would on a device.
void usePhoneView(WidgetTester tester) {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  tester.view.padding = const FakeViewPadding(top: 141, bottom: 102);
  tester.view.viewPadding = const FakeViewPadding(top: 141, bottom: 102);
  addTearDown(tester.view.reset);
}

Future<AppDatabase> pumpSurface(
  WidgetTester tester,
  Surface surface, {
  String language = 'en',
  String theme = 'light',
}) async {
  final db = await pumpMyMovo(
    tester,
    language: language,
    theme: theme,
    seed: seedGarage,
    initialLocation: surface.location,
    overrides: [
      // Show the Pro section, as on a device with Play billing.
      purchasesSupportedProvider.overrideWithValue(true),
      storeClientProvider.overrideWithValue(FakeStore()),
    ],
  );
  if (surface == Surface.addSheet) {
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('tab-bar')),
        matching: find.byIcon(Ionicons.add),
      ),
    );
    await settle(tester);
  }
  return db;
}

/// Every string on screen now (onstage text spans).
Set<String> visibleTexts(WidgetTester tester) => {
  for (final r in tester.widgetList<RichText>(find.byType(RichText)))
    r.text.toPlainText(),
};

/// [visibleTexts] across the whole of the surface's main list, scrolling it
/// from top to bottom.
Future<Set<String>> allTexts(WidgetTester tester) async {
  final out = visibleTexts(tester);
  final scrollables = find.byWidgetPredicate(
    (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
  );
  if (scrollables.evaluate().isEmpty) return out;
  // The tallest vertical scrollable is the main list.
  final main = scrollables.evaluate().reduce(
    (a, b) => a.size!.height >= b.size!.height ? a : b,
  );
  final state = (main as StatefulElement).state as ScrollableState;
  for (var i = 0; i < 40; i++) {
    final position = state.position;
    if (position.pixels >= position.maxScrollExtent) break;
    position.jumpTo(
      (position.pixels + position.viewportDimension * 0.6).clamp(
        0,
        position.maxScrollExtent,
      ),
    );
    await tester.pumpAndSettle();
    out.addAll(visibleTexts(tester));
  }
  return out;
}

/// Overrides scoping for one test that wants the session's container.
ProviderContainer containerOf(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));
