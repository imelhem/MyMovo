// Pumps the whole app over an in-memory database, as a fresh install
// would start (legacy seed rows included), with optional data and theme.
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/app/app.dart';
import 'package:mymovo/app/bootstrap.dart';
import 'package:mymovo/app/theme.dart';
import 'package:mymovo/l10n/gen/app_localizations.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/db/open_database.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppDatabase> pumpMyMovo(
  WidgetTester tester, {
  String language = 'en',
  String theme = 'light',
  Future<void> Function(AppDatabase db)? seed,
  List<Override> overrides = const [],
  String initialLocation = '/',
  bool onboarded = true,
}) async {
  SharedPreferences.setMockInitialValues({
    PrefKeys.language: language,
    if (onboarded) PrefKeys.onboardingCompleted: '1',
  });
  final prefs = await SharedPreferences.getInstance();
  final db = openMemoryDatabase(
    seedJson: File('assets/seed/legacy_seed.json').readAsStringSync(),
  );
  addTearDown(db.close);
  final ready = await tester.runAsync(() async {
    await seed?.call(db);
    await db.customStatement(
      "INSERT INTO app_settings (key, value) VALUES ('theme', ?) ON CONFLICT(key) DO UPDATE SET value = excluded.value",
      [theme],
    );
    return prepareSession(db, prefs, deviceLocales: [Locale(language)]);
  });
  await tester.pumpWidget(
    ProviderScope(
      overrides: [...ready!.overrides, ...overrides],
      child: MyMovoApp(initialLocation: initialLocation),
    ),
  );
  await settle(tester);
  return db;
}

/// Lets the dashboard's database reads finish, then settles the frames.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pumpAndSettle();
  }
}

/// Pumps one widget with the app's theme, localizations and providers over
/// a seeded in-memory database (for shared widgets and fields).
Future<AppDatabase> pumpInApp(
  WidgetTester tester,
  Widget child, {
  String language = 'en',
  List<Override> overrides = const [],
  AppDatabase? database,
}) async {
  SharedPreferences.setMockInitialValues({PrefKeys.language: language});
  final prefs = await SharedPreferences.getInstance();
  final AppDatabase db;
  if (database != null) {
    db = database;
  } else {
    db = openMemoryDatabase(
      seedJson: File('assets/seed/legacy_seed.json').readAsStringSync(),
    );
    addTearDown(db.close);
  }
  final ready = await tester.runAsync(
    () => prepareSession(db, prefs, deviceLocales: [Locale(language)]),
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [...ready!.overrides, ...overrides],
      child: MaterialApp(
        locale: Locale(language),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        theme: buildTheme(Brightness.light),
        home: Scaffold(body: SingleChildScrollView(child: child)),
      ),
    ),
  );
  await settle(tester);
  return db;
}

/// Lets real database and file IO started by the UI finish, then renders.
/// Like [drainIo], but keeps going (up to about 5s of real time) until
/// [done] holds, for real file IO that can be slow under a loaded test run.
Future<void> pumpUntil(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < 250 && !done(); i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

Future<void> drainIo(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
  }
  await tester.pumpAndSettle();
}
