import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/db/open_database.dart';
import 'package:mymovo/data/settings/app_settings.dart';
import 'package:path/path.dart' as p;

void main() {
  test('a fresh database loads the legacy defaults', () async {
    final db = openMemoryDatabase();
    addTearDown(db.close);
    final s = await SettingsRepository(db).load();
    expect(s, AppSettings.defaults);
    expect(s.theme, 'auto');
    expect(s.currency, 'USD');
    expect(s.reminderAdvanceKm, 500);
    expect(s.reminderGasStation, isFalse);
    expect(s.isStored(SettingKey.language), isFalse);
  });

  test('values are stored in the legacy encoding', () async {
    final db = openMemoryDatabase();
    addTearDown(db.close);
    final repo = SettingsRepository(db);
    await repo.save({
      SettingKey.showThreeDecimals: false,
      SettingKey.reminderGasStation: true,
      SettingKey.reminderAdvanceKm: 750.0,
      SettingKey.currency: 'EUR',
    });
    final rows = await db
        .customSelect('SELECT "key", value FROM app_settings ORDER BY "key"')
        .get();
    final stored = {
      for (final r in rows) r.read<String>('key'): r.read<String>('value'),
    };
    expect(stored, containsPair('showThreeDecimals', '0'));
    expect(stored, containsPair('reminderGasStation', '1'));
    expect(stored, containsPair('reminderAdvanceKm', '750'));
    expect(stored, containsPair('currency', 'EUR'));
    final s = await repo.load();
    expect(s.showThreeDecimals, isFalse);
    expect(s.reminderGasStation, isTrue);
    expect(s.reminderAdvanceKm, 750);
    expect(s.currencySymbol, '€');
  });

  test('parsing matches legacy parseValue', () {
    final s = AppSettings.fromRows({
      'reminderAdvanceKm': 'abc',
      'showDecimalDigits': 'true', // only '1' is true in legacy
      'theme': 'dark',
      'data_lists_seed_version': '2', // not a setting: ignored
    });
    expect(s.reminderAdvanceKm, 0);
    expect(s.showDecimalDigits, isFalse);
    expect(s.theme, 'dark');
    expect(
      AppSettings.fromRows({'reminderAdvanceKm': ''}).reminderAdvanceKm,
      0,
    );
  });

  test('currency symbol follows legacy currencySymbolFor', () {
    AppSettings with_(Map<SettingKey, Object> p) =>
        AppSettings.defaults.withPatch(p);
    expect(with_({}).currencySymbol, r'$');
    expect(with_({SettingKey.currency: 'GBP'}).currencySymbol, '£');
    expect(with_({SettingKey.currency: 'XYZ'}).currencySymbol, r'$');
    expect(with_({SettingKey.currency: 'custom'}).currencySymbol, r'$');
    expect(
      with_({
        SettingKey.currency: 'custom',
        SettingKey.customCurrencySymbol: 'ر.س',
      }).currencySymbol,
      'ر.س',
    );
  });

  test('last vehicle id round-trips and clears', () async {
    final db = openMemoryDatabase();
    addTearDown(db.close);
    final repo = SettingsRepository(db);
    expect(await repo.lastVehicleId(), isNull);
    await repo.setLastVehicleId(7);
    expect(await repo.lastVehicleId(), 7);
    await repo.setLastVehicleId(null);
    expect(await repo.lastVehicleId(), isNull);
  });

  test('settings written by the production legacy build are read', () async {
    final dir = Directory.systemTemp.createTempSync('mymovo_settings_');
    addTearDown(() => dir.deleteSync(recursive: true));
    for (final f in Directory(
      'test/fixtures/legacy/device_1.0.16/files/SQLite',
    ).listSync().whereType<File>()) {
      f.copySync(p.join(dir.path, p.basename(f.path)));
    }
    final db = openDatabaseFile(File(p.join(dir.path, 'vehico.db')));
    addTearDown(db.close);
    final repo = SettingsRepository(db);
    final s = await repo.load();
    expect(s.language, 'es');
    expect(s.isStored(SettingKey.language), isTrue);
    expect(s.theme, 'auto');
    expect(await repo.lastVehicleId(), 1);
  });
}
