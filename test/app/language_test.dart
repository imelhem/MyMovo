import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/app/bootstrap.dart';
import 'package:mymovo/app/language.dart';
import 'package:mymovo/app/providers.dart';
import 'package:mymovo/app/theme.dart';
import 'package:mymovo/data/db/database.dart' hide AppSettings;
import 'package:mymovo/data/db/open_database.dart';
import 'package:mymovo/data/settings/app_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('resolveStartupLanguage (legacy precedence)', () {
    ({String code, bool adoptedFromDb}) r({
      String? saved,
      String? db,
      List<Locale> device = const [],
    }) => resolveStartupLanguage(
      saved: saved,
      dbLanguage: db,
      deviceLocales: device,
    );

    test('the saved choice wins', () {
      expect(r(saved: 'ar', db: 'es', device: [const Locale('ru')]).code, 'ar');
    });
    test('then the SQLite setting, adopted', () {
      expect(r(db: 'es', device: [const Locale('ru')]), (
        code: 'es',
        adoptedFromDb: true,
      ));
    });
    test('then the first supported device locale', () {
      final res = r(
        device: [const Locale('fr', 'FR'), const Locale('ar', 'SA')],
      );
      expect(res, (code: 'ar', adoptedFromDb: false));
    });
    test('then English', () {
      expect(r(device: [const Locale('fr')]).code, 'en');
    });
    test('unsupported stored values are skipped', () {
      expect(r(saved: 'AR', db: 'xx', device: [const Locale('es')]).code, 'es');
    });
    test('normalize', () {
      expect(normalizeLanguage('ar-SA'), 'ar');
      expect(normalizeLanguage('ES_mx'), 'es');
      expect(normalizeLanguage('fr'), isNull);
    });
  });

  group('prepareSession', () {
    late AppDatabase db;
    setUp(() => db = openMemoryDatabase());
    tearDown(() => db.close());

    Future<SharedPreferences> prefs(Map<String, Object> v) async {
      SharedPreferences.setMockInitialValues(v);
      return SharedPreferences.getInstance();
    }

    test('fresh install follows the device and mirrors it to SQLite', () async {
      final p = await prefs({});
      final ready = await prepareSession(
        db,
        p,
        deviceLocales: const [Locale('ar')],
      );
      expect(ready.language, 'ar');
      expect((await SettingsRepository(db).load()).language, 'ar');
      // Device-detected is not an explicit choice (legacy).
      expect(p.getString(PrefKeys.language), isNull);
    });

    test('a legacy SQLite language becomes the saved choice', () async {
      await SettingsRepository(db).save({SettingKey.language: 'ru'});
      final p = await prefs({});
      final ready = await prepareSession(
        db,
        p,
        deviceLocales: const [Locale('en')],
      );
      expect(ready.language, 'ru');
      expect(p.getString(PrefKeys.language), 'ru');
    });

    test('the saved choice overwrites a stale mirror', () async {
      await SettingsRepository(db).save({SettingKey.language: 'ru'});
      final p = await prefs({PrefKeys.language: 'es'});
      final ready = await prepareSession(db, p, deviceLocales: const []);
      expect(ready.language, 'es');
      expect(ready.settings.language, 'es');
      expect((await SettingsRepository(db).load()).language, 'es');
    });
  });

  test('changing language and theme persists both stores', () async {
    final db = openMemoryDatabase();
    addTearDown(db.close);
    SharedPreferences.setMockInitialValues({});
    final p = await SharedPreferences.getInstance();
    final ready = await prepareSession(
      db,
      p,
      deviceLocales: const [Locale('en')],
    );
    final c = ProviderContainer(overrides: ready.overrides);
    addTearDown(c.dispose);

    await c.read(languageProvider.notifier).set('ar');
    expect(c.read(languageProvider), const Locale('ar'));
    expect(p.getString(PrefKeys.language), 'ar');
    expect(c.read(settingsProvider).language, 'ar');
    expect((await SettingsRepository(db).load()).language, 'ar');

    expect(c.read(themePreferenceProvider), ThemePreference.auto);
    await c.read(settingsProvider.notifier).update({SettingKey.theme: 'dark'});
    expect(c.read(themePreferenceProvider), ThemePreference.dark);
    expect((await SettingsRepository(db).load()).theme, 'dark');
  });

  test('reload re-reads a restored table and applies its language', () async {
    final db = openMemoryDatabase();
    addTearDown(db.close);
    SharedPreferences.setMockInitialValues({PrefKeys.language: 'en'});
    final p = await SharedPreferences.getInstance();
    final ready = await prepareSession(db, p, deviceLocales: const []);
    final c = ProviderContainer(overrides: ready.overrides);
    addTearDown(c.dispose);
    // As a backup restore would.
    await SettingsRepository(db)
        .save({SettingKey.language: 'es', SettingKey.currency: 'JPY'});
    await c.read(settingsProvider.notifier).reload();
    expect(c.read(settingsProvider).currency, 'JPY');
    expect(c.read(languageProvider), const Locale('es'));
    expect(p.getString(PrefKeys.language), 'es');
  });
}
