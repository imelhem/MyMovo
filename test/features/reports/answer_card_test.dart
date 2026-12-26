// The Reports answer card says the result in words before any chart.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/features/reports/ui/summary_grid.dart';

import '../../support/pump_app.dart';

Future<void> pumpCard(WidgetTester tester, num earned, num spent) => pumpInApp(
  tester,
  AnswerCard(
    earnedLabel: 'Income',
    spentLabel: 'Costs',
    earned: earned,
    spent: spent,
  ),
);

void main() {
  testWidgets('a loss, a profit and break-even each read as a sentence', (
    tester,
  ) async {
    await pumpCard(tester, 50, 177.73);
    expect(find.text(r'You spent $127.73 more than you earned.'), findsOne);
    await pumpCard(tester, 200, 50);
    expect(find.text(r'You earned $150.00 more than you spent.'), findsOne);
    await pumpCard(tester, 80, 80);
    expect(find.text('Income and costs are even.'), findsOne);
  });

  testWidgets('the larger figure fills its bar', (tester) async {
    await pumpCard(tester, 50, 200);
    final bars = tester
        .widgetList<FractionallySizedBox>(find.byType(FractionallySizedBox))
        .map((b) => b.widthFactor)
        .toList();
    expect(bars, [0.25, 1.0]);
  });
}
