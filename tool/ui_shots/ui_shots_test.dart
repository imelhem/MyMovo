// Renders every App UI board's screen twice, with sample data and empty,
// for docs/ui/UI_BOARD_STATUS.md. Not part of `flutter test` (it lives
// outside test/). Run with tool/ui_shots/run.sh.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;

import 'package:mymovo/data/users/users.dart';

import '../../test/support/pump_app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mymovo/features/reports/ui/budget_card.dart';

String day(int offset) {
  final d = DateTime.now().add(Duration(days: offset));
  return '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

Future<void> loadFonts() async {
  final byFamily = <String, List<File>>{};
  for (final f in Directory('assets/fonts').listSync().whereType<File>()) {
    if (!f.path.endsWith('.ttf')) continue;
    final family = f.uri.pathSegments.last.split(RegExp('[-_.]')).first;
    byFamily.putIfAbsent(family, () => []).add(f);
  }
  for (final e in byFamily.entries) {
    final loader = FontLoader(e.key);
    for (final f in e.value) {
      loader.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await loader.load();
  }
}

/// One vehicle and nothing else: the empty views.
Future<void> seedEmpty(AppDatabase db) => db.customStatement(
  'INSERT INTO vehicles (name, make, model, year, license_plate, fuel_type, '
  "odometer) VALUES ('Hilux Flota', 'Toyota', 'Hilux', 2021, '7-4410-92', "
  "'Diesel', 121353)",
);

/// Sample data in the spirit of the boards.
Future<void> seedData(AppDatabase db) async {
  Future<void> x(String sql, [List<Object?> args = const []]) =>
      db.customStatement(sql, args);
  await seedEmpty(db);
  await seedUsers(db, lock: false);
  await x(
    'INSERT INTO vehicles (name, make, model, year, license_plate, fuel_type, '
    "odometer) VALUES ('City van', 'Ford', 'Transit', 2019, '6-2231-40', "
    "'Diesel', 88410)",
  );
  await x(
    'INSERT INTO vehicles (name, make, model, year, fuel_type, odometer) '
    "VALUES ('Family EV', 'Kia', 'EV6', 2023, 'Electric', 42180)",
  );
  for (final (name, cls, phone, exp) in [
    ('Sami', 'C', '0599 555 027', day(18)),
    ('Rana', 'B', '0599 555 031', day(-24)),
  ]) {
    await x(
      'INSERT INTO drivers (name, license_class, phone, license_expiry) '
      'VALUES (?, ?, ?, ?)',
      [name, cls, phone, exp],
    );
  }
  for (final (d, t, odo, l, cost, full, st) in [
    (day(-1), '18:40', 121353, 38.2, 64.10, 1, 'Shell Central'),
    (day(-29), '08:15', 120822, 41.0, 68.06, 1, 'Shell Central'),
    (day(-43), '17:02', 120240, 20.0, 33.40, 0, 'Paz Ofer'),
    (day(-55), '07:50', 119690, 44.6, 74.48, 1, 'Shell Central'),
  ]) {
    await x(
      'INSERT INTO fuel_logs (vehicle_id, date, time, odometer, fuel_type, '
      'liters, cost, price_per_liter, full_tank, station) '
      "VALUES (1, ?, ?, ?, 'Diesel', ?, ?, ?, ?, ?)",
      [d, t, odo, l, cost, (cost / l * 1000).round() / 1000, full, st],
    );
  }
  for (final (d, t, cat, desc, amt) in [
    (day(-4), '11:20', 'Parking', 'City centre', 1.00),
    (day(-4), '09:05', 'Tolls', 'Highway 1', 0.63),
    (day(-45), '16:30', 'Car wash', 'Cash', 9.00),
    (day(-56), '10:00', 'Insurance', 'Second half', 210.00),
  ]) {
    await x(
      'INSERT INTO expenses (vehicle_id, date, time, category, description, '
      'amount) VALUES (1, ?, ?, ?, ?, ?)',
      [d, t, cat, desc, amt],
    );
  }
  await x(
    'INSERT INTO incomes (vehicle_id, date, source, description, amount, '
    "odometer, driver_id) VALUES (1, ?, 'Client payment', 'Trip payout', "
    '540, 121354, 1)',
    [day(-3)],
  );
  await x(
    'INSERT INTO incomes (vehicle_id, date, source, description, amount) '
    "VALUES (1, ?, 'Freight', 'Airport run', 45)",
    [day(-39)],
  );
  for (final (d, type, svc, prov, cost, odo) in [
    (day(-8), 'preventive', 'Oil change', 'Al Futtaim', 112.0, 120953),
    (day(-145), 'corrective', 'Brake pads', 'Star Garage', 148.0, 113410),
  ]) {
    await x(
      'INSERT INTO maintenance_records (vehicle_id, date, type, service_type, '
      'description, cost, total_cost, odometer) VALUES (1, ?, ?, ?, ?, ?, ?, ?)',
      [d, type, svc, prov, cost, cost, odo],
    );
    await x(
      'INSERT INTO maintenance_items (maintenance_id, service_type, amount) '
      'VALUES (last_insert_rowid(), ?, ?)',
      [svc, cost],
    );
  }
  await x(
    'INSERT INTO readings (vehicle_id, date, odometer, notes) '
    "VALUES (1, ?, 120953, 'Typed by Owner')",
    [day(-8)],
  );
  await x(
    'INSERT INTO routes (vehicle_id, route_type, start_date, start_odometer, '
    'end_date, end_odometer, distance, income, contractor, cargo_type, '
    "freight_value) VALUES (1, 'freight', ?, 121270, ?, 121354, 84, 540, "
    "'Nablus Traders', 'General cargo', 540)",
    [day(-3), day(-3)],
  );
  for (final (title, due, odo, kind) in [
    ('Oil change', null, 125000, 'maintenance'),
    ('Registration renewal', day(12), null, 'expense'),
    ('Tyre rotation', day(-2), null, 'maintenance'),
  ]) {
    await x(
      'INSERT INTO reminders (vehicle_id, title, due_date, due_odometer, kind) '
      'VALUES (1, ?, ?, ?, ?)',
      [title, due, odo, kind],
    );
  }
  for (final (prov, start, end, prem, type) in [
    ('Allianz', day(-300), day(20), 420.0, 'Comprehensive'),
    ('Global Cover', day(-100), day(250), 380.0, 'Third party'),
    ('National', day(-370), day(-5), 455.0, 'Comprehensive'),
  ]) {
    await x(
      'INSERT INTO insurance_policies (vehicle_id, provider, policy_type, '
      'premium, start_date, end_date) VALUES (1, ?, ?, ?, ?, ?)',
      [prov, type, prem, start, end],
    );
  }
  await x(
    'INSERT INTO maintenance_schedules (vehicle_id, name, category, '
    'distance_interval, time_interval_days, last_distance, last_service_date) '
    "VALUES (1, 'Oil change', 'Oil', 10000, 180, 120953, ?)",
    [day(-8)],
  );
  await x("INSERT INTO checklist_templates (name) VALUES ('Pre-trip check')");
  for (final (i, label) in [
    'Lights',
    'Tyres',
    'Engine oil',
    'Coolant',
    'Documents',
  ].indexed) {
    await x(
      'INSERT INTO checklist_template_items (template_id, label, position) '
      'VALUES (1, ?, ?)',
      [label, i],
    );
  }
  await x(
    'INSERT INTO checklist_runs (vehicle_id, template_id, date, time) '
    "VALUES (1, 1, ?, '09:20')",
    [day(0)],
  );
  for (final (i, label) in [
    'Lights',
    'Tyres',
    'Engine oil',
    'Coolant',
    'Documents',
  ].indexed) {
    await x(
      'INSERT INTO checklist_run_items (run_id, label, checked, position) '
      'VALUES (1, ?, ?, ?)',
      [label, i < 3 ? 1 : 0, i],
    );
  }
}

Future<void> seedUsers(AppDatabase db, {required bool lock}) async {
  await UserRepository(db).ensureDefaultOwner();
  await db.customStatement(
    "UPDATE users SET pin = '1234' WHERE role = 'owner'",
  );
  await db.customStatement(
    "INSERT INTO users (name, role, pin) VALUES ('Sami', 'driver', '1111'), "
    "('Rana', 'manager', '2222')",
  );
  if (lock) {
    await db.customStatement(
      'INSERT OR REPLACE INTO app_settings (key, value) '
      "VALUES ('app_lock_enabled', '1')",
    );
  }
}

Future<void> seedLock(AppDatabase db) async {
  await seedEmpty(db);
  await seedUsers(db, lock: true);
}

/// Board name, route with data, route when empty (null: one shot only).
const shots = <(String, String, String?)>[
  ('AppGarage', '/', '/'),
  ('AppGarageList', '/garage', '/garage'),
  ('AppVehicle', '/vehicle/1', null),
  ('AppVehicleForm', '/vehicle-form?id=1', '/vehicle-form'),
  ('AppCars', '/cars', '/cars'),
  ('AppFleet', '/fleet', '/fleet'),
  ('AppQuickLog', '/log', null),
  ('AppFuelForm', '/fuel-log-form?id=1', '/fuel-log-form?vehicleId=1'),
  ('AppExpenseForm', '/expense-form?id=1', '/expense-form?vehicleId=1'),
  ('AppServiceForm', '/maintenance-form?id=1', '/maintenance-form?vehicleId=1'),
  ('AppIncomeForm', '/income-form?id=1', '/income-form?vehicleId=1'),
  ('AppRouteForm', '/route-form?vehicleId=1', null),
  ('AppFreightForm', '/route-form?id=1', null),
  ('AppReadingForm', '/reading-form?id=1', '/reading-form?vehicleId=1'),
  ('AppReminderForm', '/reminder-form?id=1', '/reminder-form?vehicleId=1'),
  (
    'AppScheduleForm',
    '/maintenance-schedule-form?id=1',
    '/maintenance-schedule-form?vehicleId=1',
  ),
  ('AppInsuranceForm', '/insurance-form?id=1', '/insurance-form?vehicleId=1'),
  ('AppChargeForm', '/fuel-log-form?vehicleId=3', null),
  ('AppFuelLogs', '/logs', '/logs'),
  ('AppExpenseLogs', '/logs/expenses', '/logs/expenses'),
  ('AppHistory', '/history', '/history'),
  ('AppLogView', '/log-view?kind=fuel&id=1', null),
  ('AppLogViewExpense', '/log-view?kind=expense&id=1', null),
  ('AppIncomes', '/incomes', '/incomes'),
  ('AppInsurance', '/insurance', '/insurance'),
  ('AppMaintenance', '/maintenance', '/maintenance'),
  ('AppReminders', '/maintenance/reminders', '/maintenance/reminders'),
  ('AppDrivers', '/maintenance/drivers', '/maintenance/drivers'),
  ('AppChecklists', '/checklists', '/checklists'),
  ('AppChecklistForm', '/checklist-form?vehicleId=1', null),
  ('AppChecklistRun', '/checklist-run?runId=1', null),
  ('AppSafety', '/safety-checks?vehicleId=1', null),
  ('AppReports', '/reports', '/reports'),
  ('AppRepFuel', '/reports?tab=refueling', '/reports?tab=refueling'),
  ('AppRepExpense', '/reports?tab=expense', '/reports?tab=expense'),
  ('AppRepIncome', '/reports?tab=income', '/reports?tab=income'),
  ('AppRepService', '/reports?tab=service', '/reports?tab=service'),
  ('AppSettings', '/settings', null),
  ('AppAppSettings', '/app-settings', null),
  ('AppManageData', '/manage-data', null),
  ('AppListEditor', '/list-editor?category=expense_category', null),
  ('AppLanguage', '/language', null),
  ('AppAbout', '/about', null),
  ('AppBackup', '/backup', null),
  ('AppPro', '/pro', null),
  ('AppPrivacy', '/privacy', null),
  ('AppUsers', '/users', null),
  ('AppLock', '/lock', null),
  ('AppWelcome', '/onboarding/welcome', null),
  ('AppOnbLanguage', '/onboarding/language', null),
  ('AppOnbVehicle', '/onboarding/vehicle', null),
];

Future<void> shoot(
  WidgetTester tester,
  String file,
  String route,
  Future<void> Function(AppDatabase) seed,
) async {
  await loadFonts();
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final animated = route.startsWith('/safety-checks');
  await pumpMyMovo(
    tester,
    seed: seed,
    initialLocation: animated ? '/' : route,
    onboarded: !route.startsWith('/onboarding'),
  );
  // The data shots show a set budget on the Reports overview.
  if (identical(seed, seedData)) {
    final container = ProviderScope.containerOf(
      tester.element(find.byType(Scaffold).first),
    );
    await tester.runAsync(
      () => container.read(budgetProvider.notifier).set(250),
    );
    await tester.pumpAndSettle();
  }
  if (animated) {
    // pumpAndSettle never returns on a forever animation: push, then pump.
    GoRouter.of(tester.element(find.byType(Scaffold).first)).push(route);
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
  }
  // Some screens animate forever (safety checks): pump instead of settle.
  await tester.pump(const Duration(seconds: 2));
  await expectLater(
    find.byWidgetPredicate((w) => w.runtimeType.toString() == 'MaterialApp'),
    matchesGoldenFile('out/$file.png'),
  );
}

void main() {
  for (final (board, data, empty) in shots) {
    final dataSeed = board == 'AppLock' ? seedLock : seedData;
    testWidgets(
      '$board data',
      (t) => shoot(t, '${board}_data', data, dataSeed),
    );
    if (empty != null) {
      testWidgets(
        '$board empty',
        (t) => shoot(t, '${board}_empty', empty, seedEmpty),
      );
    }
  }
  testWidgets('AppAddSheet data', (t) async {
    await loadFonts();
    t.view.physicalSize = const Size(1170, 2532);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await pumpMyMovo(t, seed: seedData);
    await t.tap(find.bySemanticsLabel('Add log').last);
    await settle(t);
    await expectLater(
      find.byWidgetPredicate((w) => w.runtimeType.toString() == 'MaterialApp'),
      matchesGoldenFile('out/AppAddSheet_data.png'),
    );
  });
}
