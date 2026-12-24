// Pumps the whole app over an in-memory database, as a fresh install
// would start, with optional seed data and theme.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/app/app.dart';
import 'package:mymovo/app/bootstrap.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/db/open_database.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppDatabase> pumpMyMovo(
  WidgetTester tester, {
  String language = 'en',
  String theme = 'light',
  Future<void> Function(AppDatabase db)? seed,
}) async {
  SharedPreferences.setMockInitialValues({PrefKeys.language: language});
  final prefs = await SharedPreferences.getInstance();
  final db = openMemoryDatabase();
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
    ProviderScope(overrides: ready!.overrides, child: const MyMovoApp()),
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
