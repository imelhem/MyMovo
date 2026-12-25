// The language screen and selector, plus a port of
// legacy-rn/test/unit/i18n/language-switch.test.tsx.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/app/providers.dart';
import 'package:mymovo/data/settings/app_settings.dart';
import 'package:mymovo/features/settings/language_screen.dart';

import '../../support/pump_app.dart';

Future<void> open(WidgetTester tester) async {
  await pumpMyMovo(tester);
  GoRouter.of(tester.element(find.byType(Scaffold).first)).push('/language');
  await drainIo(tester);
}

ProviderContainer container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(LanguageScreen)));

void main() {
  testWidgets('lists every language in legacy order with the RTL badge', (
    tester,
  ) async {
    await open(tester);
    final names = ['English', 'Español', 'العربية', 'Русский'];
    final ys = [for (final n in names) tester.getCenter(find.text(n).first).dy];
    expect(ys, orderedEquals([...ys]..sort()));
    expect(find.text('RTL'), findsOneWidget);
    expect(find.text('Arabic · RTL'), findsOneWidget);
  });

  testWidgets('keeps translations and direction synchronized on repeated '
      'changes, and mirrors each choice into settings', (tester) async {
    await open(tester);
    const titles = {
      'en': 'Language',
      'ar': 'اللغة',
      'es': 'Idioma',
      'ru': 'Язык',
    };
    for (final (code, name) in [
      ('ar', 'العربية'),
      ('en', 'English'),
      ('ar', 'العربية'),
      ('es', 'Español'),
      ('en', 'English'),
    ]) {
      await tester.tap(find.text(name).first);
      await drainIo(tester);
      expect(container(tester).read(languageProvider).languageCode, code);
      expect(container(tester).read(settingsProvider).language, code);
      expect(
        Directionality.of(tester.element(find.byType(LanguageScreen))),
        code == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      );
      expect(find.text(titles[code]!), findsOneWidget);
    }
  });

  testWidgets('the setting row mirrors the saved choice', (tester) async {
    await open(tester);
    await tester.tap(find.text('Русский'));
    await drainIo(tester);
    final s = container(tester).read(settingsProvider);
    expect(s.isStored(SettingKey.language), isTrue);
    expect(s.language, 'ru');
  });
}
