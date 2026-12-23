import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/app/app.dart';
import 'package:mymovo/app/bootstrap.dart';
import 'package:mymovo/app/providers.dart';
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
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        preferencesProvider.overrideWithValue(p),
      ],
      child: const MyMovoApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shell shows the four tabs and opens the add-record sheet', (
    tester,
  ) async {
    await pumpApp(tester, prefs: {PrefKeys.language: 'en'});
    // Legacy tab labels: common.tabs.garage is the brand name.
    expect(find.text('myMovo'), findsWidgets);
    expect(find.text('Reports'), findsWidgets);
    expect(find.text('Settings'), findsWidgets);
    // The bar must stay a bar: it once filled the screen and hid every page.
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    final bar = tester.getSize(find.byWidget(scaffold.bottomNavigationBar!));
    expect(bar.height, lessThan(120));
    expect(
      find.textContaining('legacy-rn/src/app/(tabs)/index.tsx'),
      findsOneWidget,
    );
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.local_gas_station_rounded), findsOneWidget);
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
