// Port of legacy-rn/test/unit/components/garage-loading.test.tsx, plus the
// picker return.
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/core/garage_selection.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/features/garage/garage_screen.dart';
import 'package:mymovo/features/vehicles/garage_list_screen.dart';

import '../../support/form_helpers.dart';
import '../../support/pump_app.dart';

Future<String?> lastVehicle(AppDatabase db) async =>
    (await db
            .customSelect(
              "SELECT value FROM app_settings WHERE key = 'lastVehicleId'",
            )
            .getSingleOrNull())
        ?.read<String>('value');

void main() {
  testWidgets('loads a populated Garage and selecting a vehicle goes home', (
    tester,
  ) async {
    final db = await openFormAt(tester, '/garage');
    expect(find.byType(GarageListScreen), findsOneWidget);
    expect(find.text('Toyota Corolla'), findsOneWidget);
    expect(
      find.text('Could not load your garage. Please try again.'),
      findsNothing,
    );
    await tapVisible(tester, find.bySemanticsLabel('Select: Toyota'));
    expect(find.byType(GarageListScreen), findsNothing);
    expect(find.byType(GarageScreen), findsOneWidget);
    expect(await lastVehicle(db), '$testCar');
  });

  testWidgets('a picker request gets the vehicle and the Garage closes', (
    tester,
  ) async {
    final picked = <int>[];
    final request = registerGarageSelection((v) => picked.add(v.id));
    final db = await openFormAt(tester, '/garage?pickerId=$request');
    await tapVisible(tester, find.bySemanticsLabel('Select: Toyota'));
    expect(picked, [testCar]);
    expect(find.byType(GarageListScreen), findsNothing);
    expect(await lastVehicle(db), '$testCar');
  });

  testWidgets('renders the empty Garage', (tester) async {
    await pumpMyMovo(tester);
    GoRouter.of(tester.element(find.byType(Scaffold).first)).push('/garage');
    await drainIo(tester);
    expect(find.text('No vehicles in the fleet'), findsOneWidget);
  });

  testWidgets('exits loading on a database error and recovers through Retry', (
    tester,
  ) async {
    final db = await pumpMyMovo(tester);
    await db.customStatement('ALTER TABLE vehicles RENAME TO vehicles_gone');
    GoRouter.of(tester.element(find.byType(Scaffold).first)).push('/garage');
    await drainIo(tester);
    expect(
      find.text('Could not load your garage. Please try again.'),
      findsOneWidget,
    );
    await db.customStatement('ALTER TABLE vehicles_gone RENAME TO vehicles');
    await tester.tap(find.text('Retry'));
    await drainIo(tester);
    expect(find.text('No vehicles in the fleet'), findsOneWidget);
    expect(
      find.text('Could not load your garage. Please try again.'),
      findsNothing,
    );
  });
}
