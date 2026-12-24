import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/lists/lists.dart';
import 'package:mymovo/data/logs/routes.dart';
import 'package:mymovo/features/logs/route_form_screen.dart';

import '../../support/form_helpers.dart';

Future<List<Route>> routes(WidgetTester tester, AppDatabase db) async =>
    (await tester.runAsync(() => RouteRepository(db).list(testCar)))!;

Future<void> seedPlaces(AppDatabase db) async {
  final lists = ListRepository(db);
  await lists.add(ListCategory.place, 'Depot');
  await lists.add(ListCategory.place, 'Harbour');
}

void main() {
  test('parseRouteNum follows legacy parseNum', () {
    expect(parseRouteNum(''), isNull);
    expect(parseRouteNum(' 12.5 '), 12.5);
    expect(parseRouteNum('abc'), isNull);
    expect(parseRouteNum('Infinity'), isNull);
  });

  testWidgets('adds a trip: distance, rate total and net', (tester) async {
    final db = await openFormAt(tester, '/route-form', seed: seedPlaces);
    expect(find.byType(RouteFormScreen), findsOneWidget);
    expect(find.text('New Route'), findsOneWidget);
    expect(fieldText(tester, 'Start odometer'), '1001');

    await pickListItem(tester, 'Origin', 'Depot');
    await pickListItem(tester, 'Destination', 'Harbour');
    await tester.enterText(field('End odometer'), '1101');
    await tester.enterText(field('Value per km'), '0.5');
    await tester.pump();
    expect(find.text('Distance: 100 km'), findsOneWidget);
    expect(find.text(r'$50.00'), findsOneWidget);
    await tester.enterText(field('Trip income'), '80');
    await tester.enterText(field('Driver reimbursement'), '30');
    await tester.pump();
    expect(find.text(r'Trip net: $50.00'), findsOneWidget);
    await tapVisible(tester, find.text('Add route'));

    final route = (await routes(tester, db)).single;
    expect(route.routeType, RouteType.trip);
    expect(route.startOdometer, 1001);
    expect(route.endOdometer, 1101);
    expect(route.distance, 100);
    expect(route.total, 50);
    expect(route.income, 80);
    expect(route.driverPay, 30);
    expect(route.cargoType, isNull);
    expect(find.byType(RouteFormScreen), findsNothing);
  });

  testWidgets('validates places, odometers and freight cargo', (tester) async {
    final db = await openFormAt(tester, '/route-form');
    await tapVisible(tester, find.bySemanticsLabel('Freight'));
    await tester.enterText(field('End odometer'), '900');
    await tester.enterText(field('Installments (empty = full payment)'), '1.5');
    await tapVisible(tester, find.text('Add route'));
    expect(find.text('Select the origin place.'), findsOneWidget);
    expect(find.text('Select the destination place.'), findsOneWidget);
    expect(
      find.text('End odometer must be greater than start odometer.'),
      findsNWidgets(2),
    );
    expect(find.text('Select a cargo type.'), findsOneWidget);
    expect(find.text('Enter a whole number of installments.'), findsOneWidget);
    expect(await routes(tester, db), isEmpty);
  });

  testWidgets('edits a freight route and keeps its fields', (tester) async {
    final db = await openFormAt(
      tester,
      '/route-form?id=1',
      seed: (db) async {
        await seedPlaces(db);
        await ListRepository(db).add(ListCategory.cargoType, 'Grain');
        await RouteRepository(db).create(
          RouteInput(
            vehicleId: testCar,
            routeType: RouteType.freight,
            originPlaceId: 1,
            destPlaceId: 2,
            startDate: '2026-12-01',
            endDate: '2026-12-01',
            startOdometer: 1000,
            endOdometer: 1200,
            distance: 200,
            total: 100,
            cargoType: 'Grain',
            freightValue: 900,
            installments: 3,
          ),
        );
      },
    );
    expect(find.text('Edit Route'), findsOneWidget);
    expect(fieldText(tester, 'Start odometer'), '1000');
    expect(fieldText(tester, 'Freight value'), '900');
    expect(find.text('Grain'), findsOneWidget);
    await tester.enterText(field('Installments (empty = full payment)'), '');
    await tapVisible(tester, find.text('Save changes'));
    final route = (await routes(tester, db)).single;
    expect(route.cargoType, 'Grain');
    expect(route.installments, isNull);
    expect(route.freightValue, 900);
    expect(route.distance, 200);
    // Legacy prefills the rate from total/distance, even for freight.
    expect(route.total, 100);
  });
}
