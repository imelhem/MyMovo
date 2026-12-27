import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/core/platform/purchases/provider.dart';
import 'package:mymovo/core/utils/device_media.dart';
import 'package:mymovo/data/checklists/checklists.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/lists/lists.dart';
import 'package:mymovo/data/logs/expenses.dart';
import 'package:mymovo/data/logs/fuel_logs.dart';
import 'package:mymovo/data/logs/incomes.dart';
import 'package:mymovo/data/logs/maintenance.dart';
import 'package:mymovo/data/logs/routes.dart';
import 'package:mymovo/features/logs/fuel_log_form_screen.dart';
import 'package:mymovo/features/logs/log_view_screen.dart';

import '../../support/fake_media.dart';
import '../../support/fake_store.dart';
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

  group('share expense (Pro)', () {
    Future<void> seed(AppDatabase db) async {
      final place = await ListRepository(db)
          .add(ListCategory.place, 'Al-Ersal');
      await ExpenseRepository(db).create(
        ExpenseInput(
          vehicleId: testCar,
          locationId: place!.id,
          date: '2026-12-02',
          category: 'Parking',
          categories: const ['Parking'],
          items: const [(category: 'Parking', amount: 15)],
          amount: 15,
          title: 'Airport',
          paymentMethod: 'Card',
          description: '',
        ),
      );
      await IncomeRepository(db).create(
        IncomeInput(
          vehicleId: testCar,
          date: '2026-12-27',
          source: 'Delivery',
          amount: 170,
          paymentMethod: 'Cash',
        ),
      );
    }

    Finder share([String label = 'Share expense']) => find.byWidgetPredicate(
      (w) => w is Semantics && w.properties.label == label,
    );

    testWidgets('shares the expense as text where purchases are unsupported', (
      tester,
    ) async {
      final media = FakeMedia();
      await openFormAt(
        tester,
        '/log-view?kind=expense&id=1',
        seed: seed,
        overrides: [deviceMediaProvider.overrideWithValue(media)],
      );
      await tester.tap(share());
      await tester.pumpAndSettle();
      expect(media.sharedTexts, hasLength(1));
      final lines = media.sharedTexts.single.split('\n');
      expect(
        lines.first,
        'Paid USD 15 at Al-Ersal on 2026-12-02, category: Parking',
      );
      expect(lines, contains('Airport'));
      expect(lines, contains('Location: Al-Ersal'));
      expect(lines, contains(r'Total Cost: $15.00'));
      expect(lines, contains('Payment: Card'));
      expect(lines, contains('Vehicle: Toyota Corolla'));
    });

    testWidgets('shares an income as received', (tester) async {
      final media = FakeMedia();
      await openFormAt(
        tester,
        '/log-view?kind=income&id=1',
        seed: seed,
        overrides: [deviceMediaProvider.overrideWithValue(media)],
      );
      await tester.tap(share('Share income'));
      await tester.pumpAndSettle();
      final lines = media.sharedTexts.single.split('\n');
      expect(lines.first, 'Received USD 170 on 2026-12-27, category: Delivery');
      expect(lines, contains('Payment: Cash'));
    });

    testWidgets('without Pro it opens the paywall and shares nothing', (
      tester,
    ) async {
      final media = FakeMedia();
      await openFormAt(
        tester,
        '/log-view?kind=expense&id=1',
        seed: seed,
        overrides: [
          deviceMediaProvider.overrideWithValue(media),
          purchasesSupportedProvider.overrideWithValue(true),
          storeClientProvider.overrideWithValue(FakeStore()),
        ],
      );
      await tester.tap(share());
      await drainIo(tester);
      expect(media.sharedTexts, isEmpty);
      expect(
        find.text('Pro, for every vehicle you run.', findRichText: true),
        findsOneWidget,
      );
    });

    testWidgets('a fill-up shares as a fuel expense at the station', (
      tester,
    ) async {
      final media = FakeMedia();
      await openFormAt(
        tester,
        '/log-view?kind=fuel&id=1',
        seed: (db) => FuelLogRepository(db).create(
          FuelLogInput(
            vehicleId: testCar,
            date: '2026-12-27',
            odometer: 1100,
            liters: 40,
            cost: 170,
            pricePerLiter: 4.25,
            fullTank: true,
            fuelType: 'Petrol',
            station: 'Al-Ersal',
          ),
        ),
        overrides: [deviceMediaProvider.overrideWithValue(media)],
      );
      await tester.tap(share('Share fill-up'));
      await tester.pumpAndSettle();
      final lines = media.sharedTexts.single.split('\n');
      expect(
        lines.first,
        'Paid USD 170 at Al-Ersal on 2026-12-27, category: Fuel',
      );
      expect(lines, contains('Location: Al-Ersal'));
    });

    testWidgets('a service shares as an expense', (tester) async {
      final media = FakeMedia();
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
        overrides: [deviceMediaProvider.overrideWithValue(media)],
      );
      await tester.tap(share('Share service'));
      await tester.pumpAndSettle();
      expect(
        media.sharedTexts.single.split('\n').first,
        'Paid USD 45 on 2026-12-03, category: Oil change',
      );
    });

    testWidgets('the expense edit form shares the saved record', (
      tester,
    ) async {
      final media = FakeMedia();
      await openFormAt(
        tester,
        '/expense-form?id=1',
        seed: seed,
        overrides: [deviceMediaProvider.overrideWithValue(media)],
      );
      await tester.tap(share());
      await tester.pumpAndSettle();
      expect(
        media.sharedTexts.single.split('\n').first,
        'Paid USD 15 at Al-Ersal on 2026-12-02, category: Parking',
      );
    });

    testWidgets('the income edit form shares; a new form has no button', (
      tester,
    ) async {
      final media = FakeMedia();
      await openFormAt(
        tester,
        '/income-form?id=1',
        seed: seed,
        overrides: [deviceMediaProvider.overrideWithValue(media)],
      );
      await tester.tap(share('Share income'));
      await tester.pumpAndSettle();
      expect(
        media.sharedTexts.single.split('\n').first,
        'Received USD 170 on 2026-12-27, category: Delivery',
      );
      await tester.tap(find.bySemanticsLabel('Close').last);
      await tester.pumpAndSettle();
      GoRouter.of(tester.element(find.byType(Scaffold).first))
          .push('/expense-form');
      await drainIo(tester);
      expect(share(), findsNothing);
    });

    testWidgets('no share button when the expense is missing', (tester) async {
      await openFormAt(tester, '/log-view?kind=expense&id=99', seed: seed);
      expect(share(), findsNothing);
    });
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
