// Every currency the app offers, read from assets/data/currencies.json
// (ISO 4217 legal tender from CLDR; regenerate with
// tool/currencies/generate.py). Stored settings keep the ISO code, as
// legacy did, so the legacy eight read exactly as before.
import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle, rootBundle;

const currencyCatalogAsset = 'assets/data/currencies.json';

class CurrencyInfo {
  const CurrencyInfo({
    required this.code,
    required this.symbol,
    required this.decimals,
    required this.names,
  });

  factory CurrencyInfo.fromJson(Map<String, Object?> json) => CurrencyInfo(
    code: json['code']! as String,
    symbol: json['symbol']! as String,
    decimals: (json['decimals'] as num?)?.toInt() ?? 2,
    names: {
      for (final e in (json['name']! as Map<String, Object?>).entries)
        e.key: e.value! as String,
    },
  );

  /// ISO 4217 code, as stored in settings ("USD").
  final String code;

  /// Display symbol ("$", "₹", or the code where there is no sign).
  final String symbol;

  /// ISO 4217 minor units (JPY 0, JOD 3). Informational: amounts follow
  /// the decimals settings, as in legacy.
  final int decimals;

  /// Name per app language code (en, ar, es, ru).
  final Map<String, String> names;

  /// The name in [language], else English, else the code.
  String name(String language) => names[language] ?? names['en'] ?? code;

  /// True when [query] is part of the code, the symbol or any name.
  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return code.toLowerCase().contains(q) ||
        symbol.toLowerCase().contains(q) ||
        names.values.any((n) => n.toLowerCase().contains(q));
  }
}

abstract final class CurrencyCatalog {
  static List<CurrencyInfo>? _all;
  static Map<String, CurrencyInfo> _byCode = const {};

  /// The catalog, once [load] has run; empty before.
  static List<CurrencyInfo> get all => _all ?? const [];

  /// The currency with [code], once loaded.
  static CurrencyInfo? find(String code) => _byCode[code];

  /// Reads the asset once; later calls return the cached list.
  static Future<List<CurrencyInfo>> load([AssetBundle? bundle]) async {
    final cached = _all;
    if (cached != null) return cached;
    final text = await (bundle ?? rootBundle).loadString(currencyCatalogAsset);
    return use(parse(text));
  }

  static List<CurrencyInfo> parse(String text) {
    final json = jsonDecode(text) as Map<String, Object?>;
    return [
      for (final row in json['currencies']! as List<Object?>)
        CurrencyInfo.fromJson(row! as Map<String, Object?>),
    ];
  }

  /// Installs [list] as the catalog (startup and tests).
  static List<CurrencyInfo> use(List<CurrencyInfo> list) {
    _all = list;
    _byCode = {for (final c in list) c.code: c};
    return list;
  }
}
