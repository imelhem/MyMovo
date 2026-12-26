import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/logs/readings.dart';
import 'package:mymovo/features/logs/reading_form_screen.dart';

import '../../support/form_helpers.dart';

Future<List<Reading>> readings(WidgetTester tester, AppDatabase db) async =>
    (await tester.runAsync(() => ReadingRepository(db).list(testCar)))!;

void main() {
  testWidgets('adds a reading one above the last, with a driver', (
    tester,
  ) async {
    final db = await openFormAt(tester, '/reading-form');
    expect(find.byType(ReadingFormScreen), findsOneWidget);
    // App UI design: the stepper line says how far past the last reading.
    expect(find.text('1 km more than last time'), findsOneWidget);
    expect(fieldText(tester, 'Odometer (km)'), '1001');
    await tapVisible(tester, find.bySemanticsLabel('Increase Odometer (km)'));
    expect(fieldText(tester, 'Odometer (km)'), '1002');
    expect(find.text('2 km more than last time'), findsOneWidget);
    await tapVisible(tester, find.bySemanticsLabel('Decrease Odometer (km)'));
    await tapVisible(tester, find.bySemanticsLabel('Decrease Odometer (km)'));
    // At the last reading the line falls back to the legacy hint.
    expect(
      find.text('Last recorded: 1,000 km (must be greater)'),
      findsOneWidget,
    );
    await tester.enterText(field('Odometer (km)'), '1250.5');
    await pickListItem(tester, 'Driver', 'Sam');
    await tester.enterText(field('Note'), ' After the trip ');
    await tapVisible(tester, find.text('Add reading'));
    final r = (await readings(tester, db)).single;
    expect(r.odometer, 1250.5);
    expect(r.notes, 'After the trip');
    expect(r.driverId, isNotNull);
    expect(find.byType(ReadingFormScreen), findsNothing);
  });

  testWidgets('needs a positive meter reading', (tester) async {
    final db = await openFormAt(tester, '/reading-form');
    for (final value in ['', '0', 'abc']) {
      await tester.enterText(field('Odometer (km)'), value);
      await tapVisible(tester, find.text('Add reading'));
      expect(find.text('Enter a valid odometer reading.'), findsOneWidget);
    }
    expect(await readings(tester, db), isEmpty);
  });

  testWidgets('edits a reading in place', (tester) async {
    final db = await openFormAt(
      tester,
      '/reading-form?id=1',
      seed: (db) async {
        await ReadingRepository(db).create(
          ReadingInput(
            vehicleId: testCar,
            date: '2026-12-01',
            odometer: 1500,
            notes: 'Old',
          ),
        );
      },
    );
    expect(find.text('Edit Reading'), findsOneWidget);
    expect(fieldText(tester, 'Odometer (km)'), '1500');
    // The hint includes the vehicle's stored meter, which this reading
    // already moved to 1500 (legacy `getLatestOdometerReading`).
    expect(
      find.text('Last recorded: 1,500 km (must be greater)'),
      findsOneWidget,
    );
    await tester.enterText(field('Odometer (km)'), '1600');
    await tapVisible(tester, find.text('Save changes'));
    final r = (await readings(tester, db)).single;
    expect(r.odometer, 1600);
    expect(r.notes, 'Old');
  });
}
