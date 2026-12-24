// Port of legacy-rn/src/utils/format.ts and src/i18n/formatting.ts.
//
// Legacy formats numbers with `toLocaleString` (V8 + ICU) for the tags
// en-US, es-ES, ar-EG-u-nu-latn and ru-RU, always with Latin digits.
// `formatLocaleNumber` reproduces that output exactly: ICU symbols per
// language, half-away-from-zero rounding of the shortest decimal form, and
// es-ES's two-digit minimum grouping ("1234" but "12.345").
import '../data/settings/app_settings.dart';

typedef _Symbols = ({
  String group,
  String decimal,
  String minus,
  int minGrouping,
});

const _symbols = <String, _Symbols>{
  'en': (group: ',', decimal: '.', minus: '-', minGrouping: 1),
  'es': (group: '.', decimal: ',', minus: '-', minGrouping: 2),
  'ar': (group: ',', decimal: '.', minus: '\u200E-', minGrouping: 1),
  'ru': (group: '\u00A0', decimal: ',', minus: '-', minGrouping: 1),
};

/// `value.toLocaleString(tag, {minimumFractionDigits, maximumFractionDigits})`.
/// Defaults match JS (0 and 3). Non-finite values print as JS does.
String formatLocaleNumber(
  num value,
  String language, {
  int minFraction = 0,
  int maxFraction = 3,
}) {
  if (value.isNaN) return 'NaN';
  if (value.isInfinite) return value.isNegative ? '-∞' : '∞';
  final s = _symbols[language] ?? _symbols['en']!;
  final negative = value.isNegative; // keeps -0 as "-0", like ICU
  var (whole, fraction) = _roundHalfExpand(
    _plainDecimal(value.abs()),
    maxFraction,
  );
  while (fraction.length > minFraction && fraction.endsWith('0')) {
    fraction = fraction.substring(0, fraction.length - 1);
  }
  fraction = fraction.padRight(minFraction, '0');
  final grouped = whole.length >= 3 + s.minGrouping
      ? _group(whole, s.group)
      : whole;
  return '${negative ? s.minus : ''}$grouped'
      '${fraction.isEmpty ? '' : '${s.decimal}$fraction'}';
}

String _group(String digits, String sep) {
  final out = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) out.write(sep);
    out.write(digits[i]);
  }
  return out.toString();
}

/// The shortest round-trip decimal of a non-negative double, without an
/// exponent (what ICU starts from).
String _plainDecimal(num v) {
  final s = v.toDouble().toString();
  if (!s.contains('e')) return s;
  final m = RegExp(r'^(\d)(?:\.(\d+))?e([+-]\d+)$').firstMatch(s)!;
  final digits = '${m.group(1)}${m.group(2) ?? ''}';
  final exp = int.parse(m.group(3)!);
  if (exp >= 0) {
    final intLen = 1 + exp;
    return digits.length <= intLen
        ? digits.padRight(intLen, '0')
        : '${digits.substring(0, intLen)}.${digits.substring(intLen)}';
  }
  return '0.${'0' * (-exp - 1)}$digits';
}

(String, String) _roundHalfExpand(String decimal, int maxFraction) {
  final parts = decimal.split('.');
  var whole = parts[0];
  var fraction = parts.length > 1 ? parts[1] : '';
  if (fraction.length <= maxFraction) return (whole, fraction);
  final roundUp = fraction.codeUnitAt(maxFraction) >= 0x35; // '5'
  fraction = fraction.substring(0, maxFraction);
  if (!roundUp) return (whole, fraction);
  final digits = '$whole$fraction'.split('').map(int.parse).toList();
  var i = digits.length - 1;
  while (i >= 0) {
    if (digits[i] < 9) {
      digits[i]++;
      break;
    }
    digits[i] = 0;
    i--;
  }
  var joined = digits.join();
  if (i < 0) joined = '1$joined';
  final cut = joined.length - maxFraction;
  whole = joined.substring(0, cut);
  fraction = joined.substring(cut);
  return (whole.isEmpty ? '0' : whole, fraction);
}

const _kmToMi = 0.621371;

const _fillFactors = {
  'liter': 1.0,
  'gallon_us': 1 / 3.78541,
  'gallon_imperial': 1 / 4.54609,
  'kg': 0.74,
  'm3': 1 / 1000,
  'gge': 1 / 3.78541,
};

/// Display labels (these differ from the settings picker labels; legacy).
const _efficiencyLabels = {
  'l100km': 'L/100km',
  'kml': 'km/L',
  'km_us_gal': 'km/US gal',
  'km_imp_gal': 'km/Imp gal',
  'mile_l': 'mile/L',
  'mile_us_gal': 'mile/US gal',
  'mile_imp_gal': 'mile/Imp gal',
  'liter_100mi': 'L/100mi',
  'gal_us_100mi': 'US gal/100mi',
  'gal_imp_100mi': 'Imp gal/100mi',
};

/// Legacy `ltrIsolate`: LRI…PDI around left-to-right runs in RTL text.
String ltrIsolate(String text) => text.isEmpty ? text : '\u2066$text\u2069';

/// Legacy `formatFillAmount`: 12 significant digits, trailing zeros trimmed.
String formatFillAmount(num value) {
  if (!value.isFinite) return '';
  final d = double.parse(value.toDouble().toStringAsPrecision(12));
  return d == d.truncateToDouble() && d.abs() < 1e21
      ? d.toInt().toString()
      : d.toString();
}

/// The settings-dependent formatters (legacy reads a settings snapshot and
/// the active language; here both are passed in).
class AppFormat {
  const AppFormat(this.settings, this.language);
  final AppSettings settings;
  final String language;

  String number(num value, {int minFraction = 0, int maxFraction = 3}) =>
      formatLocaleNumber(
        value,
        language,
        minFraction: minFraction,
        maxFraction: maxFraction,
      );

  /// Legacy `formatNumber` (i18n/formatting.ts): '—' for non-finite.
  String decimal(num value, {int maxFraction = 2}) =>
      value.isFinite ? number(value, maxFraction: maxFraction) : '—';

  /// Legacy `formatInteger`.
  String integer(num value) => decimal(value, maxFraction: 0);

  String money(num value) {
    final d = settings.showDecimalDigits ? 2 : 0;
    return '${settings.currencySymbol}${number(value, minFraction: d, maxFraction: d)}';
  }

  String price(num value) {
    final d = settings.showThreeDecimals ? 3 : 2;
    return '${settings.currencySymbol}${number(value, minFraction: d, maxFraction: d)}';
  }

  /// Legacy `formatCompact`: 8909.6 → "8.9k", 41139675 → "41.1M".
  String compact(num value) {
    if (!value.isFinite) return '—';
    final magnitude = value.abs();
    String group(num scaled, String suffix) {
      final text = _toFixed1(scaled);
      return '${text.endsWith('.0') ? text.substring(0, text.length - 2) : text}$suffix';
    }

    if (magnitude >= 1e9) return group(value / 1e9, 'B');
    if (magnitude >= 1e6) return group(value / 1e6, 'M');
    if (magnitude >= 1e3) return group(value / 1e3, 'k');
    return number(value, maxFraction: 1);
  }

  String moneyCompact(num value) =>
      value.isFinite ? '${settings.currencySymbol}${compact(value)}' : '—';

  /// Legacy `formatKm`: never converts, only attaches the unit.
  String km(num value, [String? unit]) =>
      switch (unit ?? settings.odometerUnit) {
        'mi' => '${number(value, maxFraction: 1)} mi',
        'hours' => '${number(value)} hrs',
        _ => '${number(value)} km',
      };

  String odometerUnitSuffix([String? unit]) =>
      switch (unit ?? settings.odometerUnit) {
        'mi' => 'mi',
        'hours' => 'hrs',
        _ => 'km',
      };

  double get _fillFactor {
    final f = _fillFactors[settings.fillUnit];
    return f == null || !f.isFinite || f <= 0 ? 1 : f;
  }

  double convertLiters(num liters) => liters * _fillFactor;
  double toBaseLiters(num display) => display / _fillFactor;
  double pricePerFillUnit(num pricePerLiter) => pricePerLiter / _fillFactor;
  double pricePerBaseLiter(num displayPrice) => displayPrice * _fillFactor;

  String get fillUnitSuffix => switch (settings.fillUnit) {
    'gallon_us' => 'US gal',
    'gallon_imperial' => 'Imp gal',
    'kg' => 'kg',
    'm3' => 'm³',
    'gge' => 'GGE',
    _ => 'L',
  };

  String efficiency(num litersPer100km) {
    final unit = settings.efficiencyUnit;
    final value = convertEfficiency(litersPer100km, unit);
    if (!value.isFinite) return '—';
    return '${number(value, maxFraction: 2)} ${_efficiencyLabels[unit] ?? 'undefined'}';
  }

  /// Legacy `formatDateForDisplay`.
  String date(String iso) {
    if (iso.isEmpty) return iso;
    final clean = iso.split('T').first;
    final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(clean);
    if (m == null) return iso;
    final (y, mo, d) = (m.group(1), m.group(2), m.group(3));
    return switch (settings.dateFormat) {
      'DD-MM-YYYY' => '$d-$mo-$y',
      'MM-DD-YYYY' => '$mo-$d-$y',
      _ => clean,
    };
  }
}

/// Legacy `convertEfficiency`; NaN for a non-positive input.
double convertEfficiency(num litersPer100km, String unit) {
  if (!litersPer100km.isFinite || litersPer100km <= 0) return double.nan;
  final l = litersPer100km.toDouble();
  final kmPerLiter = 100 / l;
  return switch (unit) {
    'kml' => kmPerLiter,
    'km_us_gal' => kmPerLiter * 3.78541,
    'km_imp_gal' => kmPerLiter * 4.54609,
    'mile_l' => kmPerLiter * _kmToMi,
    'mile_us_gal' => kmPerLiter * _kmToMi * 3.78541,
    'mile_imp_gal' => kmPerLiter * _kmToMi * 4.54609,
    'liter_100mi' => l * 1.60934,
    'gal_us_100mi' => l * 1.60934 / 3.78541,
    'gal_imp_100mi' => l * 1.60934 / 4.54609,
    'l100km' => l,
    // Legacy's switch fell through to undefined → NaN for unknown units.
    _ => double.nan,
  };
}

/// JS `Number.prototype.toFixed(1)`: rounds the exact binary value, unlike
/// toLocaleString. Dart's toStringAsFixed does the same.
String _toFixed1(num v) => v.toDouble().toStringAsFixed(1);

/// JS `String(n)` for ordinary values: 30.0 prints as "30".
String jsNumberString(num n) {
  if (n.isNaN) return 'NaN';
  if (n.isInfinite) return n.isNegative ? '-Infinity' : 'Infinity';
  if (n == n.truncateToDouble() && n.abs() < 1e21) return n.toInt().toString();
  return n.toString();
}
