// Colour themes are a Pro feature, picked on the Pro screen and kept in
// preferences.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/app/providers.dart';
import 'package:mymovo/app/theme.dart';
import 'package:mymovo/core/platform/app_icon.dart';
import 'package:mymovo/core/platform/purchases/provider.dart';

import '../../support/fake_store.dart';
import '../../support/pump_app.dart';

late FakeStore store;
late List<AppColorTheme> icons;

class _RecordingIcon implements AppIconSwitcher {
  @override
  Future<bool> apply(AppColorTheme theme) async {
    icons.add(theme);
    return true;
  }
}

Future<ProviderContainer> openPro(WidgetTester tester) async {
  await pumpMyMovo(
    tester,
    overrides: [
      purchasesSupportedProvider.overrideWithValue(true),
      storeClientProvider.overrideWithValue(store),
      appIconProvider.overrideWithValue(_RecordingIcon()),
    ],
  );
  final context = tester.element(find.byType(Scaffold).first);
  GoRouter.of(context).push('/pro');
  await drainIo(tester);
  return ProviderScope.containerOf(context);
}

Color background(WidgetTester tester) =>
    Theme.of(tester.element(find.byKey(const Key('color-theme-picker'))))
        .scaffoldBackgroundColor;

void main() {
  setUp(() {
    store = FakeStore()..offered = const [monthly];
    icons = [];
  });

  testWidgets('with Pro, picking Teal repaints the app and is kept', (
    tester,
  ) async {
    store.info = proCustomer;
    final container = await openPro(tester);
    expect(background(tester), AppPalette.light.background);

    await tester.ensureVisible(find.bySemanticsLabel('Teal'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Teal'));
    await drainIo(tester);
    expect(container.read(effectiveColorThemeProvider), AppColorTheme.teal);
    expect(background(tester), AppPalette.brandLight.background);
    expect(
      container.read(preferencesProvider).getString(ColorThemeController.key),
      'teal',
    );
    // The tap also switched the home screen icon, and only the tap did.
    expect(icons, [AppColorTheme.teal]);
    expect(AppColorTheme.teal.iosIconName, isNull);
    expect(AppColorTheme.plum.iosIconName, 'AppIcon-Plum');
  });

  testWidgets('without Pro the themes are locked and classic applies', (
    tester,
  ) async {
    final container = await openPro(tester);
    await tester.ensureVisible(find.byKey(const Key('color-theme-picker')));
    await tester.pumpAndSettle();
    await container.read(colorThemeProvider.notifier).set(AppColorTheme.teal);
    await drainIo(tester);
    expect(find.text('Colour themes come with Pro.'), findsOneWidget);
    expect(container.read(effectiveColorThemeProvider), AppColorTheme.classic);
    expect(background(tester), AppPalette.light.background);

    await tester.tap(find.bySemanticsLabel('Teal'));
    await drainIo(tester);
    expect(container.read(effectiveColorThemeProvider), AppColorTheme.classic);
    expect(icons, isEmpty);
  });

  test('every option\'s text colours read at 4.5:1 on their surfaces', () {
    double ratio(Color a, Color b) {
      final x = a.computeLuminance(), y = b.computeLuminance();
      return (x > y ? x + 0.05 : y + 0.05) / (x > y ? y + 0.05 : x + 0.05);
    }

    for (final p in [
      for (final t in AppColorTheme.values)
        if (t != AppColorTheme.classic) ...[t.light, t.dark],
    ]) {
      for (final text in [
        p.foreground,
        p.foregroundMuted,
        p.brand,
        p.amber,
        p.danger,
      ]) {
        expect(ratio(text, p.card), greaterThanOrEqualTo(4.5));
      }
      expect(ratio(p.onAmberFill, p.amberFill), greaterThanOrEqualTo(4.5));
      expect(ratio(p.onBrand, p.brand), greaterThanOrEqualTo(4.5));
      expect(ratio(const Color(0xFFFFFFFF), p.hero), greaterThanOrEqualTo(4.5));
    }
  });
}
