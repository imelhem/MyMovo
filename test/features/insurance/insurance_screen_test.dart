import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/core/dates.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/insurance/insurance.dart';
import 'package:mymovo/data/vehicles/vehicles.dart';
import 'package:mymovo/features/insurance/insurance_form_screen.dart';
import 'package:mymovo/features/insurance/insurance_screen.dart';

import '../../support/form_helpers.dart';
import '../../support/pump_app.dart';

import 'package:mymovo/data/db/open_database.dart';

String inDays(int days) => isoDate(DateTime.now().add(Duration(days: days)));

Future<void> seedPolicy(
  AppDatabase db,
  String provider, {
  int? vehicleId,
  String? end,
  num premium = 100,
  PolicyStatus status = PolicyStatus.active,
}) => InsuranceRepository(db).create(
  InsurancePolicyInput(
    vehicleId: vehicleId ?? testCar,
    provider: provider,
    premium: premium,
    startDate: '2026-01-01',
    endDate: end,
    status: status,
  ),
);

double top(WidgetTester tester, String text) =>
    tester.getTopLeft(find.text(text)).dy;

/// The policy list (the scope pills scroll sideways above it).
final _list = find.byWidgetPredicate(
  (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
);

void main() {
  test('sorts by urgency, then days left, then newest', () async {
    final db = openMemoryDatabase();
    addTearDown(db.close);
    testCar = (await VehicleRepository(
      db,
    ).create(const NewVehicle(make: 'A', model: 'B')))!.id;
    await seedPolicy(db, 'Far', end: inDays(200));
    await seedPolicy(db, 'Soon', end: inDays(10));
    await seedPolicy(db, 'Sooner', end: inDays(3));
    await seedPolicy(db, 'Lapsed', end: inDays(-5));
    await seedPolicy(db, 'Gone', status: PolicyStatus.cancelled);
    await seedPolicy(db, 'Later', status: PolicyStatus.pending);
    await seedPolicy(db, 'Open');
    final sorted = sortPolicies(await InsuranceRepository(db).list());
    expect(
      [for (final p in sorted) p.provider],
      ['Sooner', 'Soon', 'Far', 'Open', 'Later', 'Lapsed', 'Gone'],
    );
  });

  testWidgets('shows the summary and the derived status', (tester) async {
    await openFormAt(
      tester,
      '/insurance',
      seed: (db) async {
        await seedPolicy(db, 'Far', end: inDays(200), premium: 1000);
        await seedPolicy(db, 'Soon', end: inDays(10), premium: 400);
        await seedPolicy(db, 'Lapsed', end: inDays(-5), premium: 9999);
      },
    );
    expect(find.byType(InsuranceScreen), findsOneWidget);
    expect(find.text('Insurance'), findsOneWidget);
    // The expired premium does not count.
    expect(find.text(r'$1,400.00'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Soon'), 100, scrollable: _list);
    // The policy's status, and the summary's count when still built.
    expect(find.text('Expiring soon'), findsWidgets);
    expect(find.text('10 d left'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('5 d ago'),
      100,
      scrollable: _list,
    );
    expect(find.text('Expired'), findsOneWidget);
  });

  testWidgets('the All vehicles chip widens the scope to the fleet', (
    tester,
  ) async {
    await openFormAt(
      tester,
      '/insurance',
      seed: (db) async {
        final van = (await VehicleRepository(
          db,
        ).create(const NewVehicle(make: 'Ford', model: 'Transit')))!.id;
        await seedPolicy(db, 'Car policy');
        await seedPolicy(db, 'Van policy', vehicleId: van);
      },
    );
    expect(find.text('Car policy'), findsOneWidget);
    expect(find.text('Van policy'), findsNothing);
    await tapVisible(tester, find.bySemanticsLabel('All vehicles'));
    expect(find.text('Car policy'), findsOneWidget);
    expect(find.text('Van policy'), findsOneWidget);
    // Toggling back restores the vehicle scope.
    await tapVisible(tester, find.bySemanticsLabel('All vehicles'));
    expect(find.text('Van policy'), findsNothing);
  });

  testWidgets('long press cancels a policy; tap opens the form', (
    tester,
  ) async {
    final db = await openFormAt(
      tester,
      '/insurance',
      seed: (db) => seedPolicy(db, 'Acme', end: inDays(200)),
    );
    await tester.scrollUntilVisible(find.text('Acme'), 100, scrollable: _list);
    await tester.longPress(find.text('Acme'));
    await drainIo(tester);
    // The menu, then its confirmation.
    await tester.tap(find.text('Cancel policy').last);
    await drainIo(tester);
    expect(find.textContaining('Acme'), findsWidgets);
    await tester.tap(find.widgetWithText(TextButton, 'Cancel policy'));
    await drainIo(tester);
    final p = (await tester.runAsync(() => InsuranceRepository(db).list()))!
        .single;
    expect(p.status, PolicyStatus.cancelled);
    expect(find.text('Cancelled'), findsOneWidget);

    await tapVisible(tester, find.text('Acme'));
    expect(find.byType(InsuranceFormScreen), findsOneWidget);
    expect(find.text('Edit Policy'), findsOneWidget);
  });

  testWidgets('empty states', (tester) async {
    await openFormAt(tester, '/insurance');
    expect(find.text('No policies recorded'), findsOneWidget);
    expect(find.byType(Scaffold), findsWidgets);
  });
}
