// The Reports screen: deep-link tab and vehicle, URL-driven tab switches,
// donut filters and label translation. Legacy had no screen test.
import 'dart:ui' show Tristate;

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/core/dates.dart';
import 'package:mymovo/data/logs/expenses.dart';
import 'package:mymovo/domain/reports/types.dart';
import 'package:mymovo/features/reports/reports_screen.dart';
import 'package:mymovo/features/reports/ui/report_parts.dart';
import 'package:mymovo/features/reports/ui/summary_grid.dart';
import 'package:mymovo/l10n/gen/app_localizations_en.dart';

import '../../support/form_helpers.dart';
import '../../support/pump_app.dart';

GoRouter router(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(Scaffold).first));

Future<void> openReports(WidgetTester tester, String location) async {
  await openFormAt(
    tester,
    '/',
    seed: (db) async {
      for (final (category, amount) in [('Parking', 7), ('Tolls', 3)]) {
        await ExpenseRepository(db).create(
          ExpenseInput(
            vehicleId: testCar,
            date: isoDate(DateTime.now()),
            category: category,
            categories: [category],
            description: null,
            amount: amount,
          ),
        );
      }
    },
  );
  router(tester).go(location);
  await drainIo(tester);
}

bool selected(WidgetTester tester, String label) =>
    tester.getSemantics(find.text(label)).flagsCollection.isSelected ==
    Tristate.isTrue;

void main() {
  testWidgets('the budget card asks for a budget, then compares the costs', (
    tester,
  ) async {
    await openReports(tester, '/reports');
    final card = find.byKey(const Key('budget-card'));
    expect(
      find.text('Set a monthly budget to see how your spending compares.'),
      findsOneWidget,
    );
    await tester.tap(card);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('budget-field')), '25');
    await tester.tap(find.text('Save'));
    await drainIo(tester);
    // This year to date: the two expenses ($10) against $25 a month.
    final budget = 25 * DateTime.now().month;
    expect(
      find.textContaining('left of your \$$budget.00 budget.'),
      findsOneWidget,
    );
    expect(find.text(r'$10.00 spent'), findsOneWidget);

    // Remove clears it.
    await tester.tap(card);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await drainIo(tester);
    expect(find.text('Set budget'), findsOneWidget);
  });

  testWidgets('opens on General with the entry count and summary grid', (
    tester,
  ) async {
    await openReports(tester, '/reports');
    expect(find.byType(ReportsScreen), findsOneWidget);
    expect(selected(tester, 'General'), isTrue);
    expect(find.bySemanticsLabel(RegExp('2 entries')), findsOneWidget);
    expect(find.byType(SummaryGrid), findsOneWidget);
  });

  testWidgets('an unknown tab falls back to General', (tester) async {
    await openReports(tester, '/reports?tab=nope');
    expect(selected(tester, 'General'), isTrue);
  });

  testWidgets('a tab tap rewrites the URL and shows the carousel', (
    tester,
  ) async {
    await openReports(tester, '/reports');
    await tester.tap(find.text('Expenses'));
    await drainIo(tester);
    final uri = router(tester).routeInformationProvider.value.uri;
    expect(uri.path, '/reports');
    expect(uri.queryParameters['tab'], 'expense');
    expect(selected(tester, 'Expenses'), isTrue);
    expect(find.byType(KpiRow), findsOneWidget);
  });

  testWidgets('a tab opens on its lead sum; blank figures stay hidden', (
    tester,
  ) async {
    await openReports(tester, '/reports?tab=expense');
    final headline = find.byKey(const Key('report-headline'));
    expect(headline, findsOne);
    expect(
      find.descendant(of: headline, matching: find.text(r'$10.00')),
      findsOne,
    );
    for (final tile in tester.widgetList<StatTile>(find.byType(StatTile))) {
      expect(tile.widget.value, isNotNull, reason: tile.widget.key);
    }
  });

  testWidgets('a category deep link narrows the expense donut', (tester) async {
    await openReports(tester, '/reports?tab=expense&category=Tolls');
    final donut = find.byWidgetPredicate(
      (w) => w is ChartCard && w.chart.key == 'expenseByCategory',
    );
    await tester.scrollUntilVisible(
      donut,
      300,
      scrollable: find
          .descendant(
            of: find.byType(ReportsScreen),
            matching: find.byWidgetPredicate(
              (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
            ),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: donut, matching: find.text('Tolls')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: donut, matching: find.text('Parking')),
      findsNothing,
    );
  });

  testWidgets('a vehicle deep link scopes the header', (tester) async {
    await openReports(tester, '/reports?vehicle=$testCar');
    expect(find.text('Toyota Corolla'), findsWidgets);
  });

  test('report keys used as labels are translated; names pass through', () {
    final l = AppLocalizationsEn();
    final chart = translateChartLabels(
      l,
      const DonutChartSpec('serviceKindSplit', [
        (label: 'reports.slices.preventive', value: 2),
        (label: 'Shell', value: 1),
      ]),
    );
    expect((chart as DonutChartSpec).slices.map((s) => s.label), [
      'Preventive',
      'Shell',
    ]);
  });

  test('donut filters apply only to their chart and ignore blanks', () {
    expect(donutFilterFor('expenseByCategory', {'category': 'Fuel'}), 'Fuel');
    expect(donutFilterFor('expenseByCategory', {'category': ' '}), isNull);
    expect(donutFilterFor('monthlyExpenseTrend', {'category': 'Fuel'}), isNull);
    expect(
      donutFilterFor('costByServiceType', {'serviceType': 'Brakes'}),
      'Brakes',
    );
  });
}
