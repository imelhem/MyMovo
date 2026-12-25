// The users screen, plus a port of
// legacy-rn/test/unit/components/app-lock-pin-reset.test.tsx.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/app/session.dart';
import 'package:mymovo/core/services/device_owner_auth.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/features/settings/users_screen.dart';
import 'package:mymovo/l10n/gen/app_localizations.dart';

import '../../support/pump_app.dart';

late List<String> prompts;
late Future<DeviceOwnerAuthResult> Function() verifyResult;

class _FakeAuth extends DeviceOwnerAuth {
  @override
  Future<DeviceOwnerAuthResult> verify(String prompt) {
    prompts.add(prompt);
    return verifyResult();
  }
}

Future<AppDatabase> open(WidgetTester tester) async {
  prompts = [];
  verifyResult = () async => DeviceOwnerAuthResult.verified;
  final db = await pumpMyMovo(
    tester,
    overrides: [deviceOwnerAuthProvider.overrideWithValue(_FakeAuth())],
  );
  GoRouter.of(tester.element(find.byType(Scaffold).first)).push('/users');
  await drainIo(tester);
  return db;
}

AppLocalizations l10n(WidgetTester tester) =>
    AppLocalizations.of(tester.element(find.byType(UsersScreen)));

ProviderContainer container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(UsersScreen)));

Future<String?> ownerPin(AppDatabase db) async =>
    (await db
            .customSelect("SELECT pin FROM users WHERE role = 'owner'")
            .getSingle())
        .read<String?>('pin');

Finder field(String label) => find.byWidgetPredicate(
  (w) => w is Semantics && w.properties.label == label,
);

Future<void> openReset(WidgetTester tester) async {
  final l = l10n(tester);
  await tester.tap(find.text(l.maintenanceLockResetPin));
  await tester.pumpAndSettle();
  await tester.enterText(
    find.descendant(
      of: field(l.maintenanceLockNewPin),
      matching: find.byType(TextField),
    ),
    '5678',
  );
  await tester.enterText(
    find.descendant(
      of: field(l.maintenanceLockConfirmPin),
      matching: find.byType(TextField),
    ),
    '5678',
  );
}

/// The submit button: the second "Reset PIN" text once the dialog is open.
Finder submit(WidgetTester tester) =>
    find.text(l10n(tester).maintenanceLockResetPin, findRichText: true).last;

void main() {
  testWidgets('shows the owner without a PIN and sets one', (tester) async {
    final db = await open(tester);
    final l = l10n(tester);
    expect(find.text(l.maintenanceUsersNoPinSet), findsOneWidget);
    await tester.tap(find.text(l.maintenanceUsersSetPin));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, ' 4321 ');
    await tester.tap(find.text(l.commonSave));
    await drainIo(tester);
    expect(await ownerPin(db), '4321');
    expect(find.text(l.maintenanceUsersPinSet), findsOneWidget);
    expect(find.text(l.maintenanceUsersChangePin), findsOneWidget);

    // Clearing the field removes the PIN, as legacy's `null`.
    await tester.tap(find.text(l.maintenanceUsersChangePin));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField).last).controller!.text,
      '4321',
    );
    await tester.enterText(find.byType(TextField).last, '');
    await tester.tap(find.text(l.commonSave));
    await drainIo(tester);
    expect(await ownerPin(db), isNull);
  });

  testWidgets('the lock switch persists and ends the session', (tester) async {
    final db = await open(tester);
    final c = container(tester);
    await tester.tap(find.byType(Switch));
    await drainIo(tester);
    expect(c.read(sessionProvider).lockEnabled, isTrue);
    final row = await db
        .customSelect(
          "SELECT value FROM app_settings WHERE key = 'app_lock_enabled'",
        )
        .getSingle();
    expect(row.read<String>('value'), '1');
  });

  testWidgets('a session without manageUsers sees no access', (tester) async {
    await open(tester);
    final l = l10n(tester);
    await container(tester).read(sessionProvider.notifier).signOut();
    await tester.pump();
    expect(find.text(l.maintenanceUsersNoAccess), findsOneWidget);
    expect(find.byType(Switch), findsNothing);
  });

  group('PIN reset', () {
    testWidgets('submits the confirmed PIN and clears secrets on success', (
      tester,
    ) async {
      final db = await open(tester);
      final l = l10n(tester);
      await openReset(tester);
      await tester.tap(submit(tester));
      await drainIo(tester);
      await tester.pumpAndSettle();
      expect(prompts, [l.maintenanceLockResetPrompt]);
      expect(await ownerPin(db), '5678');
      expect(find.text(l.maintenanceLockResetSuccess), findsOneWidget);
      expect(field(l.maintenanceLockNewPin), findsNothing);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      // The card refreshed after the reset.
      expect(find.text(l.maintenanceUsersPinSet), findsOneWidget);
    });

    testWidgets('shows cancellation without reporting a reset', (tester) async {
      final db = await open(tester);
      final l = l10n(tester);
      verifyResult = () async => DeviceOwnerAuthResult.cancelled;
      await openReset(tester);
      await tester.tap(submit(tester));
      await drainIo(tester);
      expect(find.text(l.maintenanceLockCancelled), findsOneWidget);
      expect(find.text(l.maintenanceLockResetSuccess), findsNothing);
      expect(await ownerPin(db), isNull);
    });

    testWidgets('rejects a mismatched confirmation before authentication', (
      tester,
    ) async {
      await open(tester);
      final l = l10n(tester);
      await openReset(tester);
      await tester.enterText(
        find.descendant(
          of: field(l.maintenanceLockConfirmPin),
          matching: find.byType(TextField),
        ),
        '5679',
      );
      await tester.tap(submit(tester));
      await drainIo(tester);
      expect(find.text(l.maintenanceLockPinMismatch), findsOneWidget);
      expect(prompts, isEmpty);
    });

    testWidgets('handles a failure and allows retry', (tester) async {
      await open(tester);
      final l = l10n(tester);
      var calls = 0;
      verifyResult = () async {
        calls++;
        if (calls == 1) throw StateError('database is locked');
        return DeviceOwnerAuthResult.cancelled;
      };
      await openReset(tester);
      await tester.tap(submit(tester));
      await drainIo(tester);
      expect(find.text(l.maintenanceLockResetFailed), findsOneWidget);
      await tester.tap(submit(tester));
      await drainIo(tester);
      expect(calls, 2);
    });

    testWidgets('blocks duplicate submissions while verifying', (tester) async {
      await open(tester);
      final l = l10n(tester);
      final pending = Completer<DeviceOwnerAuthResult>();
      verifyResult = () => pending.future;
      await openReset(tester);
      await tester.tap(submit(tester));
      await tester.pump();
      expect(find.text(l.maintenanceLockVerifying), findsOneWidget);
      await tester.tap(find.text(l.maintenanceLockVerifying));
      await tester.pump();
      expect(prompts, hasLength(1));
      pending.complete(DeviceOwnerAuthResult.cancelled);
      await drainIo(tester);
      expect(find.text(l.maintenanceLockCancelled), findsOneWidget);
    });

    testWidgets('cancelling the form does not request authentication', (
      tester,
    ) async {
      final db = await open(tester);
      final l = l10n(tester);
      await openReset(tester);
      await tester.tap(find.text(l.commonCancel, findRichText: true).last);
      await tester.pumpAndSettle();
      expect(prompts, isEmpty);
      expect(field(l.maintenanceLockNewPin), findsNothing);
      expect(await ownerPin(db), isNull);
    });

    testWidgets('the device Back action closes the dialog and clears both '
        'fields', (tester) async {
      await open(tester);
      final l = l10n(tester);
      await openReset(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(field(l.maintenanceLockNewPin), findsNothing);
      expect(find.byType(UsersScreen), findsOneWidget);
      await tester.tap(find.text(l.maintenanceLockResetPin));
      await tester.pumpAndSettle();
      for (final f in [l.maintenanceLockNewPin, l.maintenanceLockConfirmPin]) {
        final input = tester.widget<TextField>(
          find.descendant(of: field(f), matching: find.byType(TextField)),
        );
        expect(input.controller!.text, '');
      }
      expect(prompts, isEmpty);
    });
  });
}
