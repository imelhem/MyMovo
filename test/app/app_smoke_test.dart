import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/app/app.dart';
import 'package:mymovo/app/ionicons.dart';
import 'package:mymovo/app/bootstrap.dart';
import 'package:mymovo/data/db/open_database.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> pumpApp(
  WidgetTester tester, {
  Map<String, Object> prefs = const {},
}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final p = await SharedPreferences.getInstance();
  final db = openMemoryDatabase();
  addTearDown(db.close);
  final ready = await tester.runAsync(
    () => prepareSession(db, p, deviceLocales: const [Locale('en')]),
  );
  await tester.pumpWidget(
    ProviderScope(overrides: ready!.overrides, child: const MyMovoApp()),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shell shows the four tabs and opens the add-record sheet', (
    tester,
  ) async {
    await pumpApp(
      tester,
      prefs: {PrefKeys.language: 'en', PrefKeys.onboardingCompleted: '1'},
    );
    // The first tab is "Garage" (App UI design; legacy showed the brand).
    expect(find.text('Garage'), findsWidgets);
    expect(find.text('Reports'), findsWidgets);
    expect(find.text('Settings'), findsWidgets);
    // The bar must stay a bar: it once filled the screen and hid every page.
    final bar = tester.getSize(find.byKey(const Key('tab-bar')));
    expect(bar.height, lessThan(120));
    // The Garage is migrated: an empty database shows the first-vehicle call.
    expect(find.text('Add your first Vehicle'), findsOneWidget);
    await tester.tap(find.byIcon(Ionicons.add).last);
    await tester.pumpAndSettle();
    expect(find.text('Add Operational Record'), findsOneWidget);
    expect(find.text('Fuel / Charging'), findsOneWidget);
  });

  testWidgets('a fresh install opens onboarding', (tester) async {
    await pumpApp(tester, prefs: {PrefKeys.language: 'en'});
    expect(find.text('Continue'), findsOneWidget);
    expect(find.byKey(const Key('tab-bar')), findsNothing);
  });

  testWidgets('Arabic runs right to left', (tester) async {
    await pumpApp(tester, prefs: {PrefKeys.language: 'ar'});
    final dir = Directionality.of(tester.element(find.byType(Scaffold).first));
    expect(dir, TextDirection.rtl);
  });

  test('legacy preferences are imported once and never overwrite', () async {
    SharedPreferences.setMockInitialValues({PrefKeys.language: 'es'});
    final p = await SharedPreferences.getInstance();
    await importLegacyPreferences(
      p,
      legacyValues: {
        PrefKeys.language: 'ar',
        PrefKeys.onboardingCompleted: 'true',
      },
    );
    expect(p.getString(PrefKeys.language), 'es');
    expect(p.getString(PrefKeys.onboardingCompleted), 'true');
    await importLegacyPreferences(
      p,
      legacyValues: {PrefKeys.onboardingCompleted: 'false'},
    );
    expect(p.getString(PrefKeys.onboardingCompleted), 'true');
  });
}
