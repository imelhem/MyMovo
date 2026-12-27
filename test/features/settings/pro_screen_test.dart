// The Pro screen against a scripted store.
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/core/platform/purchases/provider.dart';
import 'package:mymovo/features/settings/pro_screen.dart';
import 'package:mymovo/shared/widgets/brand_text.dart';

import '../../support/fake_store.dart';
import '../../support/pump_app.dart';

late FakeStore store;
late List<String> opened;

Future<void> open(WidgetTester tester) async {
  opened = [];
  await pumpMyMovo(
    tester,
    overrides: [
      purchasesSupportedProvider.overrideWithValue(true),
      storeClientProvider.overrideWithValue(store),
      openUrlProvider.overrideWithValue((url) async => opened.add(url)),
    ],
  );
  GoRouter.of(tester.element(find.byType(Scaffold).first)).push('/pro');
  await drainIo(tester);
}

Finder text(String s) => find.text(s, findRichText: true);

/// Scrolls the paywall until [s] is on screen, then taps it.
Future<void> tapText(WidgetTester tester, String s) async {
  await tester.ensureVisible(text(s));
  await tester.pumpAndSettle();
  await tester.tap(text(s));
}

void main() {
  setUp(() => store = FakeStore()..offered = const [monthly]);

  testWidgets('a free user sees the plans and can subscribe', (tester) async {
    await open(tester);
    expect(text('Pro, for every vehicle you run.'), findsOneWidget);
    // App UI design: each plan shows its price and billing period.
    expect(text(r'$2.99'), findsOneWidget);
    expect(text('Billed every month'), findsOneWidget);
    store.onPurchase = (_) async => proCustomer;
    await tapText(tester, 'Subscribe');
    await drainIo(tester);
    expect(text('Pro is active'), findsOneWidget);
    expect(text('Subscribe'), findsNothing);
    // The "myMovo - Pro/Free" title follows the entitlement.
    expect(
      ProviderScope.containerOf(tester.element(find.byType(ProScreen)))
          .read(hasProProvider),
      isTrue,
    );
  });

  testWidgets('a cancelled purchase is quiet', (tester) async {
    await open(tester);
    store.onPurchase = (_) async => null;
    await tapText(tester, 'Subscribe');
    await drainIo(tester);
    expect(text('Pro, for every vehicle you run.'), findsOneWidget);
    expect(
      text(
        'Purchases could not be loaded. Check your connection and try '
        'again.',
      ),
      findsNothing,
    );
  });

  testWidgets('a failed purchase shows the error', (tester) async {
    await open(tester);
    store.onPurchase = (_) async => throw StateError('billing');
    await tapText(tester, 'Subscribe');
    await drainIo(tester);
    expect(
      text(
        'Purchases could not be loaded. Check your connection and try '
        'again.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('restore reports what it found', (tester) async {
    await open(tester);
    store.onRestore = () async => freeCustomer;
    await tapText(tester, 'Restore purchases');
    await drainIo(tester);
    expect(
      text('No active Pro subscription found for this Google Play account.'),
      findsOneWidget,
    );
    store.onRestore = () async => proCustomer;
    await tapText(tester, 'Restore purchases');
    await drainIo(tester);
    expect(text('Purchases restored. Pro is active.'), findsOneWidget);
    expect(text('Pro is active'), findsOneWidget);
  });

  testWidgets('no plans offers a retry that refreshes the store', (
    tester,
  ) async {
    store.offered = const [];
    await open(tester);
    expect(
      text('Plans are currently unavailable. Please try again later.'),
      findsOneWidget,
    );
    final before = store.refreshes;
    store.offered = const [monthly];
    await tapText(tester, 'Try again');
    await drainIo(tester);
    expect(store.refreshes, before + 1);
    expect(text('Subscribe'), findsOneWidget);
  });

  testWidgets('the store links open externally', (tester) async {
    await open(tester);
    await tapText(tester, 'Manage subscription');
    await tapText(tester, 'Privacy policy');
    expect(opened, [proManageUrl, proPrivacyUrl]);
  });
}
