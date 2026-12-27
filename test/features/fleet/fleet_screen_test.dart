import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/features/fleet/fleet_screen.dart';

import '../../support/form_helpers.dart';

void main() {
  test('monthStartIso', () {
    expect(monthStartIso(DateTime(2026, 3, 17)), '2026-03-01');
  });

  testWidgets('shows each vehicle with its month, drivers and rollup', (
    tester,
  ) async {
    final month = monthStartIso();
    await openFormAt(
      tester,
      '/fleet',
      seed: (AppDatabase db) async {
        await db.customStatement(
          'INSERT INTO incomes (vehicle_id, date, amount) '
          "VALUES ($testCar, '$month', 200)",
        );
        await db.customStatement(
          'INSERT INTO expenses (vehicle_id, date, category, amount) '
          "VALUES ($testCar, '$month', 'Other', 50)",
        );
        await db.customStatement("INSERT INTO drivers (name) VALUES ('Rami')");
        await db.customStatement(
          'INSERT INTO vehicle_drivers (vehicle_id, driver_id) '
          'VALUES ($testCar, 1)',
        );
      },
    );
    expect(find.byType(FleetScreen), findsOneWidget);
    // Once in the earned/spent bars, once in the vehicle list.
    expect(find.text('Toyota Corolla'), findsNWidgets(2));
    expect(find.textContaining('Rami · '), findsOneWidget);
    expect(find.text('Rami'), findsOneWidget); // driver rollup
    expect(find.textContaining('150'), findsWidgets); // net
    expect(find.text('Cost / km'), findsOneWidget);
  });
}
