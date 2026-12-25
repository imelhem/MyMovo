// Ports legacy-rn/test/unit/ads/consent.test.tsx and banner.test.tsx, plus
// the in-feed slot rule of record-timeline.tsx.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/app/session.dart';
import 'package:mymovo/core/platform/ads/ad_widgets.dart';
import 'package:mymovo/core/platform/ads/ads.dart';
import 'package:mymovo/core/platform/ads/config.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

import '../../../support/pump_app.dart';

class FakeSdk implements AdsSdk {
  var gathers = 0, initializes = 0, privacyForms = 0, infos = 0;
  Future<ConsentInfo> Function() onGather = () async =>
      (canRequestAds: true, privacyOptionsRequired: false);
  Future<ConsentInfo> Function() onInfo = () async =>
      (canRequestAds: false, privacyOptionsRequired: true);

  @override
  Future<ConsentInfo> gatherConsent() {
    gathers++;
    return onGather();
  }

  @override
  Future<ConsentInfo> consentInfo() {
    infos++;
    return onInfo();
  }

  @override
  Future<void> initialize() async => initializes++;

  @override
  Future<void> showPrivacyOptionsForm() async => privacyForms++;
}

class _Locked extends SessionController {
  @override
  SessionState build() => const SessionState(
    user: null,
    lockEnabled: true,
    personalMode: false,
    ready: true,
  );
}

void main() {
  late FakeSdk sdk;
  late ProviderContainer container;

  setUp(() {
    sdk = FakeSdk();
    container = ProviderContainer(
      overrides: [adsSdkProvider.overrideWithValue(sdk)],
    );
  });
  tearDown(() => container.dispose());

  AdsState state() => container.read(adsProvider);
  AdsController ads() => container.read(adsProvider.notifier);

  group('consent', () {
    test('nothing is requested just because the app starts', () {
      expect(state().ready, isFalse);
      expect(sdk.gathers, 0);
      expect(sdk.initializes, 0);
    });

    test(
      'consent comes before initialisation; concurrent starts coalesce',
      () async {
        final consent = Completer<ConsentInfo>();
        sdk.onGather = () => consent.future;
        final a = ads().start();
        final b = ads().start();
        expect(sdk.gathers, 1);
        expect(sdk.initializes, 0);
        consent.complete((canRequestAds: true, privacyOptionsRequired: true));
        await Future.wait([a, b]);
        expect(state().ready, isTrue);
        expect(sdk.initializes, 1);
        expect(state().privacyOptionsRequired, isTrue);
      },
    );

    test('ads stay off without permission', () async {
      sdk.onGather = () async =>
          (canRequestAds: false, privacyOptionsRequired: true);
      await ads().start();
      expect(sdk.initializes, 0);
      expect(state().ready, isFalse);
    });

    test('a consent error keeps ads off and allows a later retry', () async {
      var first = true;
      sdk.onGather = () async {
        if (first) {
          first = false;
          throw Exception('offline');
        }
        return (canRequestAds: true, privacyOptionsRequired: false);
      };
      await ads().start();
      expect(sdk.initializes, 0);
      expect(state().ready, isFalse);
      await ads().start();
      expect(sdk.gathers, 2);
      expect(state().ready, isTrue);
    });

    test('privacy choices are rechecked; a withdrawal removes ads', () async {
      await ads().start();
      expect(state().ready, isTrue);
      await ads().showPrivacyOptions();
      expect(sdk.privacyForms, 1);
      expect(sdk.infos, 1);
      expect(state().ready, isFalse);
    });

    test('permission granted later through the choices enables ads', () async {
      sdk.onGather = () async =>
          (canRequestAds: false, privacyOptionsRequired: true);
      sdk.onInfo = () async =>
          (canRequestAds: true, privacyOptionsRequired: true);
      await ads().start();
      expect(sdk.initializes, 0);
      await ads().showPrivacyOptions();
      expect(sdk.initializes, 1);
      expect(state().ready, isTrue);
    });

    test('off-Android there is no SDK and start does nothing', () async {
      final none = ProviderContainer(
        overrides: [adsSdkProvider.overrideWithValue(null)],
      );
      addTearDown(none.dispose);
      await none.read(adsProvider.notifier).start();
      expect(none.read(adsProvider).ready, isFalse);
    });
  });

  group('banner', () {
    final views = <({String unitId, int maxHeight})>[];
    Widget fakeView({
      required String unitId,
      required int width,
      required int maxHeight,
      required VoidCallback onFailed,
    }) {
      views.add((unitId: unitId, maxHeight: maxHeight));
      return Text('ad $unitId');
    }

    setUp(views.clear);

    Future<void> pumpBanner(
      WidgetTester tester, {
      List<Override> extra = const [],
    }) => pumpInApp(
      tester,
      const InlineAdBanner(),
      overrides: [
        adsSdkProvider.overrideWithValue(sdk),
        adViewBuilderProvider.overrideWithValue(fakeView),
        ...extra,
      ],
    );

    testWidgets('debug builds use test inventory, non-personalised, at most '
        '100 high', (tester) async {
      await pumpBanner(tester);
      await tester.pumpAndSettle();
      expect(find.text('Advertisement'), findsOneWidget);
      expect(views.last.unitId, testBannerId);
      expect(views.last.unitId, isNot(dashboardBannerId));
      expect(views.last.maxHeight, 100);
    });

    testWidgets('nothing shows before consent allows it', (tester) async {
      sdk.onGather = () async =>
          (canRequestAds: false, privacyOptionsRequired: false);
      await pumpBanner(tester);
      await tester.pumpAndSettle();
      expect(find.text('Advertisement'), findsNothing);
    });

    testWidgets('a locked app neither asks for consent nor shows an ad', (
      tester,
    ) async {
      await pumpBanner(
        tester,
        extra: [sessionProvider.overrideWith(_Locked.new)],
      );
      await tester.pumpAndSettle();
      expect(sdk.gathers, 0);
      expect(find.text('Advertisement'), findsNothing);
    });
  });

  group('privacy choices row', () {
    testWidgets('shows only when required and reopens the form', (
      tester,
    ) async {
      sdk.onGather = () async =>
          (canRequestAds: true, privacyOptionsRequired: true);
      await pumpInApp(
        tester,
        const AdPrivacyOptions(),
        overrides: [adsSdkProvider.overrideWithValue(sdk)],
      );
      expect(find.text('Ad privacy choices'), findsNothing);
      final element = tester.element(find.byType(AdPrivacyOptions));
      await ProviderScope.containerOf(element)
          .read(adsProvider.notifier)
          .start();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ad privacy choices'));
      await tester.pumpAndSettle();
      expect(sdk.privacyForms, 1);
    });
  });

  group('in-feed slots', () {
    Widget nothing({
      required String unitId,
      required int width,
      required int maxHeight,
      required VoidCallback onFailed,
    }) => const SizedBox(height: 1);

    Finder feedBanners() => find.byWidgetPredicate(
      (w) => w is InlineAdBanner && w.unitId == logListBannerId,
    );

    for (final (records, banners) in [(4, 0), (5, 0), (6, 1), (11, 2)]) {
      testWidgets('$records records in History get $banners in-feed banners', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(1200, 12000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await pumpMyMovo(
          tester,
          initialLocation: '/history',
          overrides: [
            adsSdkProvider.overrideWithValue(sdk),
            adViewBuilderProvider.overrideWithValue(nothing),
          ],
          seed: (db) async {
            await db.customStatement(
              "INSERT INTO vehicles (make, model) VALUES ('A', 'B')",
            );
            for (var i = 0; i < records; i++) {
              await db.customStatement(
                "INSERT INTO expenses (vehicle_id, date, category, amount) VALUES (1, ?, 'Parking', 5)",
                ['2026-10-${(i + 1).toString().padLeft(2, '0')}'],
              );
            }
          },
        );
        await drainIo(tester);
        expect(feedBanners(), findsNWidgets(banners));
      });
    }
  });
}
