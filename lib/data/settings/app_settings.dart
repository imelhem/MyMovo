// Port of legacy-rn/src/db/settings.ts.
//
// Settings live in the legacy `app_settings` key/value table, in the legacy
// text encoding ('1'/'0' booleans, plain numbers), so a legacy-rn hotfix
// build reads exactly what this app writes.
import 'package:drift/drift.dart' show Variable;

import '../db/database.dart' show AppDatabase;
import 'currency_catalog.dart';

enum SettingKind { text, number, flag }

/// Every key the legacy `AppSettings` type has, with its legacy default.
/// The enum name is the stored `app_settings.key`.
enum SettingKey {
  theme(SettingKind.text, 'auto'),
  language(SettingKind.text, 'en'),
  dateFormat(SettingKind.text, 'YYYY-MM-DD'),
  currency(SettingKind.text, 'USD'),
  customCurrencyCode(SettingKind.text, ''),
  customCurrencySymbol(SettingKind.text, ''),
  showThreeDecimals(SettingKind.flag, true),
  showDecimalDigits(SettingKind.flag, true),
  odometerUnit(SettingKind.text, 'km'),
  fillUnit(SettingKind.text, 'liter'),
  efficiencyUnit(SettingKind.text, 'l100km'),
  reminderAdvanceKm(SettingKind.number, 500),
  reminderTime(SettingKind.text, '09:00'),
  reminderRefueling(SettingKind.flag, true),
  reminderTirePressure(SettingKind.flag, true),
  reminderGasStation(SettingKind.flag, false);

  const SettingKey(this.kind, this.defaultValue);
  final SettingKind kind;
  final Object defaultValue;

  /// Legacy `parseValue`.
  Object parse(String stored) => switch (kind) {
    SettingKind.text => stored,
    // JS Number(): blank is 0, unparseable is 0 (legacy maps NaN to 0).
    SettingKind.number => num.tryParse(stored.trim()) ?? 0,
    SettingKind.flag => stored == '1',
  };

  /// Legacy `saveSettings` encoding: booleans '1'/'0', everything else String().
  String encode(Object value) => switch (value) {
    bool b => b ? '1' : '0',
    // JS String(500) is '500', never '500.0'.
    double d when d == d.truncateToDouble() && d.isFinite =>
      d.toInt().toString(),
    _ => value.toString(),
  };

  static final _byName = SettingKey.values.asNameMap();
  static SettingKey? byName(String name) => _byName[name];
}

/// Immutable snapshot of the legacy settings (`AppSettings` in TS).
class AppSettings {
  const AppSettings._(this._values);

  static const defaults = AppSettings._({});

  /// Legacy `loadSettings`: unknown keys (seed versions, lastVehicleId,
  /// notification state) are ignored.
  factory AppSettings.fromRows(Map<String, String> rows) {
    final values = <SettingKey, Object>{};
    rows.forEach((name, stored) {
      final key = SettingKey.byName(name);
      if (key != null) values[key] = key.parse(stored);
    });
    return AppSettings._(values);
  }

  final Map<SettingKey, Object> _values;

  Object operator [](SettingKey key) => _values[key] ?? key.defaultValue;

  /// Whether [key] has a stored row (rather than its default).
  bool isStored(SettingKey key) => _values.containsKey(key);

  AppSettings withPatch(Map<SettingKey, Object> patch) =>
      AppSettings._({..._values, ...patch});

  String get theme => this[SettingKey.theme] as String;
  String get language => this[SettingKey.language] as String;
  String get dateFormat => this[SettingKey.dateFormat] as String;
  String get currency => this[SettingKey.currency] as String;
  String get customCurrencyCode =>
      this[SettingKey.customCurrencyCode] as String;
  String get customCurrencySymbol =>
      this[SettingKey.customCurrencySymbol] as String;
  bool get showThreeDecimals => this[SettingKey.showThreeDecimals] as bool;
  bool get showDecimalDigits => this[SettingKey.showDecimalDigits] as bool;
  String get odometerUnit => this[SettingKey.odometerUnit] as String;
  String get fillUnit => this[SettingKey.fillUnit] as String;
  String get efficiencyUnit => this[SettingKey.efficiencyUnit] as String;
  num get reminderAdvanceKm => this[SettingKey.reminderAdvanceKm] as num;
  String get reminderTime => this[SettingKey.reminderTime] as String;
  bool get reminderRefueling => this[SettingKey.reminderRefueling] as bool;
  bool get reminderTirePressure =>
      this[SettingKey.reminderTirePressure] as bool;
  bool get reminderGasStation => this[SettingKey.reminderGasStation] as bool;

  /// Legacy `currencySymbolFor`.
  String get currencySymbol {
    if (currency == 'custom') {
      return customCurrencySymbol.isEmpty ? r'$' : customCurrencySymbol;
    }
    // Legacy's eight first, then the full catalog.
    final symbol =
        currencies[currency] ?? CurrencyCatalog.find(currency)?.symbol;
    return symbol == null || symbol.isEmpty ? r'$' : symbol;
  }

  @override
  bool operator ==(Object other) =>
      other is AppSettings &&
      SettingKey.values.every((k) => this[k] == other[k]);

  @override
  int get hashCode => Object.hashAll(SettingKey.values.map((k) => this[k]));
}

/// Legacy `CURRENCIES` (code → symbol), in legacy order. The rest of the
/// world's currencies come from [CurrencyCatalog].
const currencies = {
  'USD': r'$',
  'EUR': '€',
  'GBP': '£',
  'JPY': '¥',
  'CAD': r'C$',
  'AUD': r'A$',
  'CHF': 'CHF',
  'CNY': '¥',
};

const dateFormats = ['YYYY-MM-DD', 'DD-MM-YYYY', 'MM-DD-YYYY'];

/// Legacy `FILL_UNITS` keys with their (untranslated, as legacy) labels.
const fillUnits = {
  'liter': 'Liter',
  'gallon_us': 'Gallon US',
  'gallon_imperial': 'Gallon Imperial',
  'kg': 'Weight (kg)',
  'm3': 'Cubic meter (m³)',
  'gge': 'GGE',
};

/// Legacy `EFFICIENCY_UNITS`.
const efficiencyUnits = {
  'l100km': 'L/100km',
  'kml': 'km/L',
  'km_us_gal': 'km/US gal',
  'km_imp_gal': 'km/Imperial gal',
  'mile_l': 'mile/L',
  'mile_us_gal': 'mile/US gal',
  'mile_imp_gal': 'mile/Imperial gal',
  'liter_100mi': 'Liter/100mi',
  'gal_us_100mi': 'Gal US/100mi',
  'gal_imp_100mi': 'Imperial Gal/100mi',
};

/// Reads and writes `app_settings` (legacy `loadSettings`, `saveSettings`,
/// `getLastVehicleId`, `setLastVehicleId`).
class SettingsRepository {
  SettingsRepository(this._db);
  final AppDatabase _db;

  static const lastVehicleKey = 'lastVehicleId';

  Future<AppSettings> load() async {
    final rows = await _db
        .customSelect('SELECT "key", value FROM app_settings')
        .get();
    return AppSettings.fromRows({
      for (final r in rows) r.read<String>('key'): r.read<String>('value'),
    });
  }

  Future<void> save(Map<SettingKey, Object> patch) => _db.transaction(() async {
    for (final MapEntry(:key, :value) in patch.entries) {
      await _upsert(key.name, key.encode(value));
    }
  });

  Future<int?> lastVehicleId() async {
    final row = await _db
        .customSelect(
          'SELECT value FROM app_settings WHERE "key" = ?',
          variables: [Variable.withString(lastVehicleKey)],
        )
        .getSingleOrNull();
    if (row == null) return null;
    // JS Number(): '12' → 12, '1.0' → 1; anything not a positive integer is null.
    final id = num.tryParse(row.read<String>('value').trim());
    return id != null && id > 0 && id == id.truncate() ? id.toInt() : null;
  }

  Future<void> setLastVehicleId(int? id) async {
    if (id == null) {
      await _db.customStatement('DELETE FROM app_settings WHERE "key" = ?', [
        lastVehicleKey,
      ]);
      return;
    }
    await _upsert(lastVehicleKey, '$id');
  }

  Future<void> _upsert(String key, String value) => _db.customStatement(
    '''INSERT INTO app_settings ("key", value, updated_at)
       VALUES (?, ?, datetime('now'))
       ON CONFLICT("key") DO UPDATE SET value = excluded.value,
         updated_at = datetime('now')''',
    [key, value],
  );
}
