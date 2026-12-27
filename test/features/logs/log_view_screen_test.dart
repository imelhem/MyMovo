import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/data/checklists/checklists.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/lists/lists.dart';
import 'package:mymovo/data/logs/expenses.dart';
import 'package:mymovo/data/logs/fuel_logs.dart';
import 'package:mymovo/data/logs/maintenance.dart';
import 'package:mymovo/data/logs/routes.dart';
import 'package:mymovo/features/logs/fuel_log_form_screen.dart';
import 'package:mymovo/features/logs/log_view_screen.dart';

import '../../support/form_helpers.dart';
import '../../support/pump_app.dart';

late int recordId;

Finder body() => find
    .descendant(
      of: find.byType(LogViewScreen),
      matching: find.byType(Scrollable),
    )
    .first;

void main() {
  testWidgets('fuel log: hero, fill-up rows, total and notes', (tester) async {
    await openFormAt(
      tester,
      '/log-view?kind=fuel&id=1',
      seed: (db) async {
        recordId = (await FuelLogRepository(db).create(
          FuelLogInput(
            vehicleId: testCar,
            date: '2026-12-01',
            time: '08:30',
            odometer: 1100,
            liters: 40,
            cost: 80,
            pricePerLiter: 2,
            fullTank: true,
            fuelType: 'Petrol',
            station: 'Shell Central',
            notes: 'Windscreen washer topped up',
          ),
        )).id;
      },
    );
    expect(recordId, 1);
    expect(find.byType(LogViewScreen), findsOneWidget);
    expect(find.text('2026-12-01 · 08:30'), findsOneWidget);
    expect(find.text('Toyota Corolla'), findsOneWidget);
    expect(find.text('Fill-up details'), findsOneWidget);
    expect(find.text('40.00 L'), findsOneWidget);
    expect(find.text('2.000'), findsOneWidget);
    expect(find.text('Shell Central'), findsOneWidget);
    expect(find.text('Full'), findsOneWidget);
    expect(find.text(r'$80.00'), findsOneWidget);
    // The detail rows push the notes below the fold.
    await tester.scrollUntilVisible(
      find.text('Windscreen washer topped up'),
      200,
      scrollable: body(),
    );
    expect(find.text('Windscreen washer topped up'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Edit'), 200, scrollable: body());
    await tester.tap(find.text('Edit'));
    await drainIo(tester);
    expect(find.byType(FuelLogFormScreen), findsOneWidget);
  });

  testWidgets('expense: items, discount, list names and details', (
    tester,
  ) async {
    Future<void> seed(AppDatabase db) async {
      final lists = ListRepository(db);
      final place = await lists.add(ListCategory.place, 'Airport lot');
      final driver = await lists.add(ListCategory.driver, 'Sam');
      await ExpenseRepository(db).create(
        ExpenseInput(
          vehicleId: testCar,
          date: '2026-12-02',
          category: 'Parking',
          categories: const ['Parking', 'Tolls'],
          items: const [
            (category: 'Parking', amount: 15),
            (category: 'Tolls', amount: 5),
          ],
          discount: 2,
          amount: 18,
          title: 'Trip to airport',
          locationId: place!.id,
          driverId: driver!.id,
          paymentMethod: 'Card',
          description: '',
        ),
      );
    }

    await openFormAt(tester, '/log-view?kind=expense&id=1', seed: seed);
    expect(find.text('Cost summary'), findsOneWidget);
    expect(find.text(r'$15.00'), findsOneWidget);
    expect(find.text(r'$5.00'), findsOneWidget);
    expect(find.text(r'−$2.00'), findsOneWidget);
    expect(find.text(r'$18.00'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Card'), 200, scrollable: body());
    expect(find.text('Trip to airport'), findsOneWidget);
    expect(find.text('Airport lot'), findsOneWidget);
    expect(find.text('Sam'), findsOneWidget);
  });

  testWidgets('service: back and edit header, nature row, no edit button', (
    tester,
  ) async {
    await openFormAt(
      tester,
      '/log-view?kind=service&id=1',
      seed: (db) => MaintenanceRepository(db).create(
        MaintenanceInput(
          vehicleId: testCar,
          date: '2026-12-03',
          serviceType: 'Oil change',
          serviceTypes: const ['Oil change'],
          items: const [(serviceType: 'Oil change', amount: 45)],
          type: MaintenanceKind.preventive,
          description: '',
          cost: 45,
          totalCost: 45,
        ),
      ),
    );
    expect(find.text('Service'), findsOneWidget);
    expect(find.bySemanticsLabel('Edit service'), findsOneWidget);
    expect(find.bySemanticsLabel('Back'), findsOneWidget);
    expect(find.text('Preventive'), findsOneWidget);
    expect(find.text('Oil change'), findsWidgets);
    expect(find.text('Edit'), findsNothing);
  });

  testWidgets('checklist items toggle and persist', (tester) async {
    final db = await openFormAt(
      tester,
      '/log-view?kind=checklist&id=1',
      seed: (db) => ChecklistRepository(db).createRun(
        ChecklistRunInput(
          vehicleId: testCar,
          date: '2026-12-04',
          items: const [
            (label: 'Tyres', checked: true),
            (label: 'Lights', checked: false),
          ],
        ),
      ),
    );
    expect(find.text('1/2'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Lights'));
    await drainIo(tester);
    expect(find.text('2/2'), findsOneWidget);
    final run = await tester.runAsync(() => ChecklistRepository(db).runById(1));
    expect(run!.items.every((i) => i.checked), isTrue);
  });

  testWidgets('trip shows place names and the driver', (tester) async {
    await openFormAt(
      tester,
      '/log-view?kind=route&id=1',
      seed: (db) async {
        final lists = ListRepository(db);
        final from = await lists.add(ListCategory.place, 'Depot');
        final to = await lists.add(ListCategory.place, 'Harbour');
        final driver = await lists.add(ListCategory.driver, 'Ana');
        await RouteRepository(db).create(
          RouteInput(
            vehicleId: testCar,
            routeType: RouteType.trip,
            originPlaceId: from!.id,
            destPlaceId: to!.id,
            startDate: '2026-12-05',
            startOdometer: 1000,
            endOdometer: 1042,
            distance: 42,
            driverId: driver!.id,
          ),
        );
      },
    );
    expect(find.text('Depot'), findsOneWidget);
    expect(find.text('Harbour'), findsOneWidget);
    expect(find.text('Ana'), findsOneWidget);
    expect(find.text('42 km'), findsOneWidget);
  });

  testWidgets('unknown kind or missing record is not found', (tester) async {
    await openFormAt(tester, '/log-view?kind=fuel&id=99');
    expect(find.text('Record not found'), findsOneWidget);
  });

  testWidgets('bad kind is not found', (tester) async {
    await openFormAt(tester, '/log-view?kind=bogus&id=1');
    expect(find.text('Record not found'), findsOneWidget);
  });
}
