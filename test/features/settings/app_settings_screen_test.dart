// The app settings screen. Legacy had no test for it; these cover each kind
// of control saving to `app_settings`.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/app/providers.dart';
import 'package:mymovo/data/settings/app_settings.dart';
import 'package:mymovo/features/settings/app_settings_screen.dart';

import '../../support/form_helpers.dart' show tapVisible;
import '../../support/pump_app.dart';

Future<void> open(WidgetTester tester) async {
  await pumpMyMovo(tester);
  GoRouter.of(tester.element(find.byType(Scaffold).first))
      .push('/app-settings');
  await drainIo(tester);
}

AppSettings settings(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(AppSettingsScreen)))
        .read(settingsProvider);

void main() {
  testWidgets('shows every section with the current values', (tester) async {
    await open(tester);
    expect(find.text('Formats'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(find.text('YYYY-MM-DD'), findsOneWidget);
    expect(find.text('\u2066\$ USD\u2069'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('KM'), 200);
    expect(find.text('KM'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('500'), 200);
    expect(find.text('500'), findsOneWidget);
  });

  testWidgets('theme, date format and fill unit save on tap', (tester) async {
    await open(tester);
    await tapVisible(tester, find.text('Dark'));
    expect(settings(tester).theme, 'dark');

    await tapVisible(tester, find.text('Date format'));
    await tapVisible(tester, find.text('DD-MM-YYYY'));
    expect(settings(tester).dateFormat, 'DD-MM-YYYY');
    expect(find.text('DD-MM-YYYY'), findsOneWidget); // sheet closed

    await tapVisible(tester, find.text('Fill-up units'));
    await tapVisible(tester, find.text('Gallon US').last);
    expect(settings(tester).fillUnit, 'gallon_us');
  });

  testWidgets('decimal checkboxes toggle', (tester) async {
    await open(tester);
    final before = settings(tester).showDecimalDigits;
    await tapVisible(tester, find.text('Display decimal digits'));
    expect(settings(tester).showDecimalDigits, !before);
  });

  testWidgets('every currency is offered, found by name in any language', (
    tester,
  ) async {
    await open(tester);
    await tapVisible(tester, find.text('Currency'));
    await drainIo(tester);
    await tester.enterText(find.byKey(const Key('currency-search')), 'riyal');
    await tester.pumpAndSettle();
    expect(find.text('Saudi Riyal'), findsOneWidget);
    expect(find.text('US Dollar'), findsNothing);
    // Arabic names match too.
    await tester.enterText(
      find.byKey(const Key('currency-search')),
      'دينار أردني',
    );
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Jordanian Dinar'));
    expect(settings(tester).currency, 'JOD');
    expect(settings(tester).currencySymbol, 'JOD');
  });

  testWidgets('a custom currency needs both fields, then becomes current', (
    tester,
  ) async {
    await open(tester);
    await tapVisible(tester, find.text('Currency'));
    await tapVisible(tester, find.text('Add custom currency'));
    await tapVisible(tester, find.text('Add'));
    expect(find.text('Enter a currency symbol.'), findsOneWidget);
    expect(settings(tester).currency, 'USD');

    // The sheet's symbol and code fields come after the page's own two.
    final fields = find.byType(TextField);
    final n = fields.evaluate().length;
    await tester.enterText(fields.at(n - 2), '₪');
    await tester.enterText(fields.at(n - 1), 'ILS');
    await tapVisible(tester, find.text('Add'));
    final s = settings(tester);
    expect(
      (s.currency, s.customCurrencySymbol, s.customCurrencyCode),
      ('custom', '₪', 'ILS'),
    );
    expect(find.text('Edit custom currency'), findsOneWidget);
  });

  testWidgets('advance notice saves numbers; the time saves only HH:MM', (
    tester,
  ) async {
    await open(tester);
    final advance = find.widgetWithText(TextField, '500');
    await tester.scrollUntilVisible(advance, 200);
    await tester.enterText(advance, '750');
    await tester.pump();
    expect(settings(tester).reminderAdvanceKm, 750);
    expect(find.textContaining('750 km'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, '750'), 'abc');
    expect(settings(tester).reminderAdvanceKm, 750);

    final time = find.widgetWithText(TextField, settings(tester).reminderTime);
    await tester.enterText(time, '25:00');
    expect(settings(tester).reminderTime, isNot('25:00'));
    await tester.enterText(find.widgetWithText(TextField, '25:00'), '7:30');
    expect(settings(tester).reminderTime, '7:30');
  });

  test('reminder time pattern matches legacy', () {
    for (final ok in ['09:00', '9:00', '23:59', '00:00']) {
      expect(reminderTimePattern.hasMatch(ok), isTrue, reason: ok);
    }
    for (final bad in ['24:00', '9:60', '0900', '']) {
      expect(reminderTimePattern.hasMatch(bad), isFalse, reason: bad);
    }
  });
}
