import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/core/dates.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/logs/expenses.dart';
import 'package:mymovo/data/safety/safety_checks.dart';
import 'package:mymovo/features/reminders/safety_checks_screen.dart';

import '../../support/form_helpers.dart';
import '../../support/pump_app.dart';

Future<List<SafetyCheckPlan>> plans(
  WidgetTester tester,
  AppDatabase db,
) async =>
    (await tester.runAsync(() => SafetyCheckRepository(db).sync(testCar)))!;

SafetyCheckPlan tires(List<SafetyCheckPlan> all) =>
    all.firstWhere((p) => p.kind == 'tires');

/// The check icons pulse forever otherwise, so nothing would settle.
void reduceMotion(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

void main() {
  testWidgets('lists the plans and reconfigures one', (tester) async {
    reduceMotion(tester);
    final db = await openFormAt(tester, '/safety-checks');
    expect(find.byType(SafetyChecksScreen), findsOneWidget);
    // App UI design: only the screen header carries the title.
    expect(find.text('Routine safety checks'), findsOneWidget);
    expect(find.text('Tire pressure'), findsOneWidget);
    expect(find.text('Every 3 logs or 30 days'), findsNWidgets(2));

    await tapVisible(
      tester,
      find.bySemanticsLabel('Adjust Tire pressure reminder'),
    );
    await tester.enterText(field('Saved logs (1-100)'), '0');
    await tester.tap(find.text('Save'));
    await drainIo(tester);
    expect(
      find.text('Enter whole numbers within the indicated ranges.'),
      findsOneWidget,
    );
    await tester.enterText(field('Saved logs (1-100)'), '5');
    await tester.enterText(field('Days (1-365)'), '60');
    await tester.tap(find.text('Save'));
    await drainIo(tester);
    expect(find.text('Every 5 logs or 60 days'), findsOneWidget);
    final t = tires(await plans(tester, db));
    expect((t.logInterval, t.dayInterval), (5, 60));
  });

  testWidgets('pauses a plan', (tester) async {
    reduceMotion(tester);
    final db = await openFormAt(tester, '/safety-checks');
    await tapVisible(
      tester,
      find.bySemanticsLabel('Adjust Tire pressure reminder'),
    );
    await tester.tap(find.text('Pause this reminder'));
    await drainIo(tester);
    expect(find.text('Paused - adjust to resume'), findsOneWidget);
    expect(tires(await plans(tester, db)).enabled, isFalse);
  });

  testWidgets('a due check can be marked checked', (tester) async {
    reduceMotion(tester);
    final db = await openFormAt(
      tester,
      '/safety-checks',
      seed: (db) async {
        await SafetyCheckRepository(db).sync(testCar);
        for (var i = 0; i < 3; i++) {
          await ExpenseRepository(db).create(
            ExpenseInput(
              vehicleId: testCar,
              date: todayIso(),
              category: 'Wash',
              description: 'Wash $i',
              amount: 5,
            ),
          );
        }
      },
    );
    expect(find.text('Check due now'), findsWidgets);
    await tapVisible(tester, find.bySemanticsLabel('Checked: Tire pressure'));
    final t = tires(await plans(tester, db));
    expect(t.due, isFalse);
    expect(t.logsSinceCheck, 0);
  });
}
