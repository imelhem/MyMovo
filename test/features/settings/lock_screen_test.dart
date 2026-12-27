// The lock screen and the router's App Lock redirect, plus a port of
// legacy-rn/test/unit/components/widget-unlock.test.tsx.
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/app/router.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/users/users.dart';
import 'package:mymovo/features/settings/lock_screen.dart';

import '../../support/pump_app.dart';

Future<void> Function(AppDatabase) locked({String? pin}) => (db) async {
  await UserRepository(db).ensureDefaultOwner();
  await db.customStatement(
    "UPDATE users SET pin = ?, name = 'Maya' WHERE role = 'owner'",
    [pin],
  );
  await db.customStatement(
    'INSERT OR REPLACE INTO app_settings (key, value) '
    "VALUES ('app_lock_enabled', '1')",
  );
};

String location(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(Navigator).first))
        .routerDelegate
        .currentConfiguration
        .uri
        .toString();

Future<void> unlock(WidgetTester tester, String pin) async {
  await tester.enterText(find.byType(TextField), pin);
  // The keypad puts Unlock below the fold on the test surface.
  await tester.ensureVisible(find.text('Unlock', findRichText: true));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Unlock', findRichText: true));
  await drainIo(tester);
}

void main() {
  group('lockRedirect', () {
    test('does nothing while unlocked', () {
      expect(lockRedirect(false, Uri.parse('/settings')), isNull);
    });
    test('sends every location to /lock, and leaves /lock alone', () {
      expect(lockRedirect(true, Uri.parse('/settings')), '/lock');
      expect(lockRedirect(true, Uri.parse('/lock')), isNull);
    });
    test('carries a valid widget destination only', () {
      expect(
        lockRedirect(true, Uri.parse('/widget?vehicleId=6&action=fuel')),
        '/lock?widgetReturnTo=%2Fwidget%3FvehicleId%3D6%26action%3Dfuel',
      );
      expect(
        lockRedirect(true, Uri.parse('/widget?vehicleId=6&action=delete')),
        '/lock',
      );
    });
  });

  testWidgets('a locked app opens on the lock screen, never the dashboard', (
    tester,
  ) async {
    await pumpMyMovo(tester, seed: locked(pin: '1234'));
    expect(find.byType(LockScreen), findsOneWidget);
    expect(location(tester), '/lock');
    expect(find.text('Maya', findRichText: true), findsOneWidget);
  });

  testWidgets('a wrong PIN shows the error and stays locked; the right one '
      'opens home', (tester) async {
    await pumpMyMovo(tester, seed: locked(pin: '1234'));
    await unlock(tester, '9999');
    expect(
      find.text('Wrong PIN. Try again.', findRichText: true),
      findsOneWidget,
    );
    expect(location(tester), '/lock');
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      isEmpty,
    );
    await unlock(tester, '1234');
    expect(find.byType(LockScreen), findsNothing);
    expect(location(tester), '/');
  });

  testWidgets('an owner without a PIN unlocks with the button alone', (
    tester,
  ) async {
    await pumpMyMovo(tester, seed: locked());
    expect(find.byType(TextField), findsNothing);
    await tester.tap(find.text('Unlock', findRichText: true));
    await drainIo(tester);
    expect(location(tester), '/');
  });

  for (final action in ['fuel', 'open']) {
    testWidgets('resumes the widget $action action after unlock', (
      tester,
    ) async {
      await pumpMyMovo(
        tester,
        seed: locked(pin: '1234'),
        initialLocation: '/widget?vehicleId=6&action=$action',
      );
      expect(find.byType(LockScreen), findsOneWidget);
      await unlock(tester, '1234');
      expect(location(tester), '/widget?vehicleId=6&action=$action');
    });
  }

  testWidgets('does not follow the widget destination after a wrong PIN', (
    tester,
  ) async {
    await pumpMyMovo(
      tester,
      seed: locked(pin: '1234'),
      initialLocation: '/widget?vehicleId=6&action=fuel',
    );
    await unlock(tester, '0000');
    expect(location(tester), startsWith('/lock'));
  });

  testWidgets('rejects an external return destination', (tester) async {
    await pumpMyMovo(
      tester,
      seed: locked(pin: '1234'),
      initialLocation: '/lock?widgetReturnTo=https://example.com',
    );
    await unlock(tester, '1234');
    expect(location(tester), '/');
  });
}
