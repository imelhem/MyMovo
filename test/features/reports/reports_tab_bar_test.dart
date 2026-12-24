// Port of legacy-rn/test/unit/reports/reports-tab-bar.test.tsx.
import 'dart:ui' show Tristate;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/app/theme.dart';
import 'package:mymovo/domain/reports/types.dart';
import 'package:mymovo/features/reports/ui/reports_tab_bar.dart';
import 'package:mymovo/l10n/gen/app_localizations.dart';

Future<List<ReportTab>> pumpStrip(
  WidgetTester tester, [
  ReportTab value = ReportTab.general,
  Locale locale = const Locale('en'),
]) async {
  final changes = <ReportTab>[];
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      theme: buildTheme(Brightness.light),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: SizedBox(
          width: 360,
          child: StatefulBuilder(
            builder: (context, setState) => ReportsTabBar(
              value: value,
              onChange: (t) {
                changes.add(t);
                setState(() => value = t);
              },
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return changes;
}

/// The underline's left edge and width on screen.
(double, double) indicator(WidgetTester tester) {
  final paint = find.byKey(const Key('reports-category-indicator'));
  final painter =
      tester.widget<CustomPaint>(paint).painter! as ReportsIndicatorPainter;
  return (
    tester.getTopLeft(paint).dx + painter.rect!.left,
    painter.rect!.width,
  );
}

void main() {
  testWidgets('offers every category, in a horizontal strip', (tester) async {
    await pumpStrip(tester);
    for (final label in [
      'General',
      'Refueling',
      'Expenses',
      'Income',
      'Service',
      'Routes',
      'Readings',
      'Maintenance',
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    final strip = tester.widget<SingleChildScrollView>(
      find.byKey(const Key('reports-category-strip')),
    );
    expect(strip.scrollDirection, Axis.horizontal);
  });

  testWidgets('underlines the active label', (tester) async {
    await pumpStrip(tester);
    final (left, width) = indicator(tester);
    expect(left, tester.getTopLeft(find.text('General')).dx);
    expect(width, tester.getSize(find.text('General')).width);
  });

  testWidgets('the underline moves with the strip', (tester) async {
    await pumpStrip(tester);
    await tester.drag(
      find.byKey(const Key('reports-category-strip')),
      const Offset(-100, 0),
    );
    await tester.pumpAndSettle();
    expect(indicator(tester).$1, tester.getTopLeft(find.text('General')).dx);
  });

  testWidgets('marks only the active category as selected', (tester) async {
    await pumpStrip(tester, ReportTab.refueling);
    expect(
      tester.getSemantics(find.text('Refueling')).flagsCollection.isSelected,
      Tristate.isTrue,
    );
    expect(
      tester.getSemantics(find.text('General')).flagsCollection.isSelected,
      Tristate.isFalse,
    );
  });

  testWidgets('reports the category that was tapped', (tester) async {
    final changes = await pumpStrip(tester);
    await tester.ensureVisible(find.text('Maintenance'));
    await tester.tap(find.text('Maintenance'));
    await tester.pumpAndSettle();
    expect(changes, [ReportTab.maintenance]);
    final (left, width) = indicator(tester);
    final label = tester.getRect(find.text('Maintenance'));
    expect(left, label.left);
    expect(width, label.width);
  });

  testWidgets('an active category off screen is scrolled into view', (
    tester,
  ) async {
    await pumpStrip(tester, ReportTab.maintenance);
    final label = tester.getRect(find.text('Maintenance'));
    expect(label.right, lessThanOrEqualTo(360));
    expect(indicator(tester).$1, label.left);
  });

  testWidgets('right to left, the underline still sits under the label', (
    tester,
  ) async {
    await pumpStrip(tester, ReportTab.income, const Locale('ar'));
    final label = find.byType(Text).at(3);
    expect(indicator(tester).$1, tester.getTopLeft(label).dx);
  });
}
