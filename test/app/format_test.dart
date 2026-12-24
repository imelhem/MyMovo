import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/app/format.dart';
import 'package:mymovo/data/settings/app_settings.dart';

import 'format_cases.dart';

void main() {
  test('numbers match legacy toLocaleString in every language', () {
    for (final (lang, v, mn, mx, expected) in localeNumberCases) {
      expect(
        formatLocaleNumber(v, lang, minFraction: mn, maxFraction: mx),
        expected,
        reason: '$lang $v {$mn,$mx}',
      );
    }
  });

  AppFormat fmt(Map<String, String> rows, [String lang = 'en']) =>
      AppFormat(AppSettings.fromRows(rows), lang);

  test('money and price follow the decimal settings', () {
    expect(fmt({}).money(1234.5), r'$1,234.50');
    expect(
      fmt({'showDecimalDigits': '0', 'currency': 'EUR'}).money(1234.5),
      '€1,235',
    );
    expect(fmt({}).price(1.5), r'$1.500');
    expect(fmt({'showThreeDecimals': '0'}, 'ru').price(1.5), '\$1,50');
  });

  test('compact', () {
    final f = fmt({});
    expect(f.compact(41139675), '41.1M');
    expect(f.compact(123309), '123.3k');
    expect(f.compact(12000), '12k');
    expect(f.compact(-1200000), '-1.2M');
    expect(f.compact(890.94), '890.9');
    expect(f.compact(double.nan), '—');
    expect(f.moneyCompact(8909.6), r'$8.9k');
  });

  test('distance, efficiency, fill units and dates', () {
    expect(fmt({}).km(12345.6), '12,345.6 km');
    expect(fmt({}).km(12345.66, 'mi'), '12,345.7 mi');
    expect(fmt({}, 'es').km(1234, 'hours'), '1234 hrs');
    expect(fmt({}).efficiency(8), '8 L/100km');
    expect(fmt({'efficiencyUnit': 'kml'}).efficiency(8), '12.5 km/L');
    expect(fmt({'efficiencyUnit': 'bogus'}).efficiency(8), '—');
    expect(fmt({}).efficiency(0), '—');
    final gal = fmt({'fillUnit': 'gallon_us'});
    expect(gal.fillUnitSuffix, 'US gal');
    expect(
      gal.toBaseLiters(gal.convertLiters(37.8541)),
      closeTo(37.8541, 1e-9),
    );
    expect(fmt({'fillUnit': '__proto__'}).convertLiters(5), 5);
    expect(
      fmt({'dateFormat': 'DD-MM-YYYY'}).date('2026-12-23T10:00'),
      '23-12-2026',
    );
    expect(fmt({}).date('not a date'), 'not a date');
    expect(formatFillAmount(0.0378541), '0.0378541');
    expect(formatFillAmount(37.0), '37');
    expect(ltrIsolate('5 km'), '\u20665 km\u2069');
  });

  test('compact rounding matches legacy toFixed(1)', () {
    for (final (v, expected) in compactCases) {
      expect(fmt({}).compact(v), expected, reason: '$v');
    }
  });
}
