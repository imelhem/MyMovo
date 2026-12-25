// Port of legacy-rn/test/unit/i18n/rtl-direction.test.ts. Flutter takes
// the direction from the locale, so legacy's I18nManager.forceRTL and web
// document.dir have no counterpart; what still matters is that the app
// ends in the last requested direction, both ways.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/app/bootstrap.dart';
import 'package:mymovo/app/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/pump_app.dart';

TextDirection direction(WidgetTester tester) =>
    Directionality.of(tester.element(find.byType(Scaffold).first));

void main() {
  testWidgets('switching to Arabic and back sets the direction each time', (
    tester,
  ) async {
    await pumpMyMovo(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(Scaffold).first),
    );
    for (final (code, expected) in [
      ('ar', TextDirection.rtl),
      ('en', TextDirection.ltr),
      ('ar', TextDirection.rtl),
    ]) {
      await tester.runAsync(
        () => container.read(languageProvider.notifier).set(code),
      );
      await settle(tester);
      expect(direction(tester), expected, reason: code);
    }
  });

  testWidgets('rapid requests end in the last requested language', (
    tester,
  ) async {
    await pumpMyMovo(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(Scaffold).first),
    );
    final notifier = container.read(languageProvider.notifier);
    await tester.runAsync(
      () => Future.wait([
        notifier.set('ar'),
        notifier.set('en'),
        notifier.set('ar'),
        notifier.set('es'),
      ]),
    );
    await settle(tester);
    expect(direction(tester), TextDirection.ltr);
    expect(container.read(languageProvider).languageCode, 'es');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(PrefKeys.language), 'es');
  });
}
