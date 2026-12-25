// SafetyCheckPopup (legacy-rn/src/components/safety-check-popup.tsx) over
// the Garage.
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/safety/safety_checks.dart';
import 'package:mymovo/data/vehicles/vehicles.dart';
import 'package:mymovo/features/reminders/safety_checks_screen.dart';
import 'package:mymovo/shared/widgets/safety_check_popup.dart';

import '../../support/pump_app.dart';

late int car;

/// A car whose checks started in 2020, so all are due now.
Future<void> seedDue(AppDatabase db) async {
  car = (await VehicleRepository(
    db,
  ).create(const NewVehicle(make: 'Toyota', model: 'Hilux')))!.id;
  await SafetyCheckRepository(db).sync(car);
  await db.customStatement(
    "UPDATE safety_check_plans SET last_checked_at = '2020-01-01'",
  );
}

/// The check icon pulses forever unless motion is reduced, which would
/// keep `pumpAndSettle` from settling.
void reduceMotion(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

Future<SafetyCheckPlan?> due(WidgetTester tester, AppDatabase db) async =>
    tester.runAsync<SafetyCheckPlan?>(
      () => SafetyCheckRepository(db).duePrompt(car),
    );

void main() {
  setUp(resetSafetyPromptSession);

  testWidgets('prompts once per app session for a due check', (tester) async {
    reduceMotion(tester);
    await pumpMyMovo(tester, seed: seedDue);
    await drainIo(tester);
    expect(find.byType(SafetyCheckPrompt), findsOneWidget);
    expect(find.text('Checked'), findsOneWidget);
    expect(find.text('Remind me tomorrow'), findsOneWidget);
    // An outside tap does nothing.
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.byType(SafetyCheckPrompt), findsOneWidget);
  });

  testWidgets('"later" snoozes this check for a day', (tester) async {
    reduceMotion(tester);
    final db = await pumpMyMovo(tester, seed: seedDue);
    await drainIo(tester);
    final first = (await due(tester, db))!;
    await tester.tap(find.text('Remind me tomorrow'));
    await drainIo(tester);
    await tester.pumpAndSettle();
    expect(find.byType(SafetyCheckPrompt), findsNothing);
    expect((await due(tester, db))?.id, isNot(first.id));
  });

  testWidgets('"checked" completes the check', (tester) async {
    reduceMotion(tester);
    final db = await pumpMyMovo(tester, seed: seedDue);
    await drainIo(tester);
    final first = (await due(tester, db))!;
    await tester.tap(find.text('Checked'));
    await drainIo(tester);
    await tester.pumpAndSettle();
    expect(find.byType(SafetyCheckPrompt), findsNothing);
    final plans = (await tester.runAsync(
      () => SafetyCheckRepository(db).sync(car),
    ))!;
    expect(plans.firstWhere((p) => p.id == first.id).due, isFalse);
  });

  testWidgets('Settings snoozes and opens the safety checks for the car', (
    tester,
  ) async {
    reduceMotion(tester);
    await pumpMyMovo(tester, seed: seedDue);
    await drainIo(tester);
    await tester.tap(find.text('Settings').last);
    await drainIo(tester);
    await tester.pumpAndSettle();
    expect(find.byType(SafetyCheckPrompt), findsNothing);
    final route = GoRouterState.of(
      tester.element(find.byType(SafetyChecksScreen)),
    );
    expect(route.uri.toString(), '/safety-checks?vehicleId=$car');
  });

  testWidgets('no prompt when nothing is due', (tester) async {
    await pumpMyMovo(
      tester,
      seed: (db) =>
          VehicleRepository(db)
              .create(const NewVehicle(make: 'Toyota', model: 'Hilux')),
    );
    await drainIo(tester);
    expect(find.byType(SafetyCheckPrompt), findsNothing);
  });
}
