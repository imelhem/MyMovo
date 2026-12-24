import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/app/session.dart';
import 'package:mymovo/core/utils/device_media.dart';
import 'package:mymovo/data/users/users.dart';
import 'package:mymovo/features/maintenance/drivers_screen.dart';
import 'package:mymovo/features/settings/settings_screen.dart';

import '../../support/fake_media.dart';
import '../../support/pump_app.dart';

SessionState sessionAs(UserRole role) => SessionState(
  user: AppUser(
    id: 1,
    name: 'Rana',
    role: role,
    pin: null,
    isActive: true,
    createdAt: '',
  ),
  lockEnabled: true,
  personalMode: false,
  ready: true,
);

class _Fixed extends SessionController {
  _Fixed(this.fixed);
  final SessionState fixed;
  @override
  SessionState build() => fixed;
}

Finder list() => find
    .descendant(
      of: find.byType(SettingsScreen),
      matching: find.byType(Scrollable),
    )
    .first;

Future<void> openSettings(WidgetTester tester) async {
  GoRouter.of(tester.element(find.byType(Scaffold).first)).go('/settings');
  await drainIo(tester);
}

void main() {
  testWidgets('personal mode: every section, language name, no user row', (
    tester,
  ) async {
    await pumpMyMovo(tester);
    await openSettings(tester);
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.text('GENERAL'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(find.text('myMovo Pro'.toUpperCase()), findsNothing);
    await tester.scrollUntilVisible(
      find.text('Back up and restore'),
      200,
      scrollable: list(),
    );
    expect(find.text('App Lock'), findsOneWidget);
  });

  testWidgets('a viewer sees their role, without users or backup', (
    tester,
  ) async {
    await pumpMyMovo(
      tester,
      overrides: [
        sessionProvider.overrideWith(() => _Fixed(sessionAs(UserRole.viewer))),
      ],
    );
    await openSettings(tester);
    expect(find.text('Rana'), findsOneWidget);
    expect(find.text('Viewer'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Privacy policy'),
      200,
      scrollable: list(),
    );
    expect(find.text('App Lock'), findsNothing);
    expect(find.text('Back up and restore'), findsNothing);
  });

  testWidgets('share app sends the store link; failure shows a notice', (
    tester,
  ) async {
    final media = FakeMedia();
    await pumpMyMovo(
      tester,
      overrides: [deviceMediaProvider.overrideWithValue(media)],
    );
    await openSettings(tester);
    await tester.scrollUntilVisible(
      find.text('Privacy policy'),
      200,
      scrollable: list(),
    );
    await tester.drag(list(), const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Share app'));
    await tester.pump();
    expect(media.sharedTexts.single, endsWith('\n$appStoreUrl'));

    media.onShareText = (_) async => throw Exception('no share sheet');
    await tester.tap(find.text('Share app'));
    await tester.pump();
    expect(
      find.text('Could not share the app. Please try again.'),
      findsOneWidget,
    );
  });

  testWidgets('drivers row opens the drivers screen', (tester) async {
    await pumpMyMovo(tester);
    await openSettings(tester);
    await tester.scrollUntilVisible(
      find.text('Drivers'),
      200,
      scrollable: list(),
    );
    await tester.tap(find.text('Drivers'));
    await drainIo(tester);
    expect(find.byType(DriversScreen), findsOneWidget);
  });
}
