// Ports legacy-rn/test/unit/utils/format-conversion.test.ts and
// format-compact.test.ts. The fill factors are display units per litre:
// volume multiplies base -> display, price (a ratio) divides. Mixing the
// two up inflated every non-litre record by 1/F².
import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/app/format.dart';
import 'package:mymovo/data/settings/app_settings.dart';

const units = ['liter', 'gallon_us', 'gallon_imperial', 'kg', 'm3', 'gge'];

/// Mirrors the private factor table.
const factors = {
  'liter': 1.0,
  'gallon_us': 1 / 3.78541,
  'gallon_imperial': 1 / 4.54609,
  'kg': 0.74,
  'm3': 1 / 1000,
  'gge': 1 / 3.78541,
};

AppFormat use(String unit) =>
    AppFormat(AppSettings.fromRows({'fillUnit': unit}), 'en');

Matcher near(num v, int digits) => closeTo(v, 0.5 * _pow10(-digits));
double _pow10(int e) {
  var r = 1.0;
  for (var i = 0; i < e.abs(); i++) {
    r *= 10;
  }
  return e < 0 ? 1 / r : r;
}

void main() {
  group('the cost the user sees equals the cost stored', () {
    for (final unit in units) {
      test(unit, () {
        final f = use(unit);
        expect(f.toBaseLiters(10) * f.pricePerBaseLiter(3.5), near(35, 6));
        for (final (d, p) in [
          (0.01, 900),
          (1, 1.5),
          (10, 3.5),
          (55.5, 0.92),
          (200, 12.75),
        ]) {
          expect(f.toBaseLiters(d) * f.pricePerBaseLiter(p), near(d * p, 6));
        }
      });
    }
  });

  group('round trips', () {
    for (final unit in units) {
      test(unit, () {
        final f = use(unit);
        expect(f.pricePerFillUnit(f.pricePerBaseLiter(3.7)), near(3.7, 9));
        expect(
          f.pricePerBaseLiter(f.pricePerFillUnit(0.9246)),
          near(0.9246, 9),
        );
        expect(f.convertLiters(f.toBaseLiters(10)), near(10, 9));
        expect(f.toBaseLiters(f.convertLiters(37.85)), near(37.85, 9));
      });
    }
  });

  group('price and volume conversions differ', () {
    for (final unit in units.where((u) => factors[u] != 1)) {
      test(unit, () {
        final f = use(unit);
        expect(f.pricePerFillUnit(7), isNot(near(f.convertLiters(7), 6)));
        expect(f.pricePerBaseLiter(7), isNot(near(f.toBaseLiters(7), 6)));
      });
    }
  });

  group('real-world units', () {
    test(r'US gallon: $3.50/gal is $0.9246/L; 10 gal is 37.854 L', () {
      final f = use('gallon_us');
      expect(f.pricePerBaseLiter(3.5), near(0.9246, 4));
      expect(f.pricePerFillUnit(0.9246), near(3.5, 4));
      expect(f.toBaseLiters(10), near(37.854, 3));
      expect(f.convertLiters(37.854), near(10, 3));
    });
    test(r'imperial gallon: $3.20 is $0.7039/L', () {
      expect(use('gallon_imperial').pricePerBaseLiter(3.2), near(0.7039, 4));
    });
    test(r'm3: $900/m3 is $0.90/L', () {
      final f = use('m3');
      expect(f.pricePerBaseLiter(900), near(0.9, 9));
      expect(f.pricePerFillUnit(0.9), near(900, 6));
    });
    test('litre is the identity', () {
      final f = use('liter');
      expect(f.pricePerBaseLiter(1.5), 1.5);
      expect(f.pricePerFillUnit(1.5), 1.5);
      expect(f.toBaseLiters(10), 10);
      expect(f.convertLiters(10), 10);
    });
  });

  group('the edit path is idempotent', () {
    for (final unit in units) {
      test('$unit: 100 edit cycles do not drift', () {
        final f = use(unit);
        var litres = 37.8541;
        for (var i = 0; i < 100; i++) {
          litres = f.toBaseLiters(
            double.parse(formatFillAmount(f.convertLiters(litres))),
          );
        }
        expect(litres, near(37.8541, 6));
      });
    }
  });

  group('degenerate input', () {
    test('an unknown fill unit is litres, never NaN', () {
      final f = use('gallonus');
      expect(f.toBaseLiters(10), 10);
      expect(f.pricePerBaseLiter(3.5), 3.5);
      expect(f.convertLiters(10).isFinite, isTrue);
      expect(f.pricePerFillUnit(3.5).isFinite, isTrue);
    });
    test('zero and negative stay finite', () {
      for (final unit in units) {
        final f = use(unit);
        expect(f.pricePerBaseLiter(0).isFinite, isTrue);
        expect(f.toBaseLiters(0).isFinite, isTrue);
      }
      expect(use('gallon_us').pricePerBaseLiter(-3.5).isFinite, isTrue);
    });
  });

  group('compact', () {
    final f = use('liter');
    test('the specified examples', () {
      expect(f.compact(41139675), '41.1M');
      expect(f.compact(123309), '123.3k');
      expect(f.compact(8909.6), '8.9k');
    });
    test('the currency symbol stays outside the compact group', () {
      expect(f.moneyCompact(41139675), endsWith('41.1M'));
      expect(f.moneyCompact(41139675), isNot(startsWith('41')));
    });
    test('below 1k groups instead of compacting', () {
      expect(f.compact(0), '0');
      expect(f.compact(999), '999');
      expect(f.compact(890.9), '890.9');
    });
    test('drops a trailing .0; the sign stays outside', () {
      expect(f.compact(12000), '12k');
      expect(f.compact(-1200), '-1.2k');
    });
    test('billions and non-finite input', () {
      expect(f.compact(2500000000), '2.5B');
      expect(f.compact(double.nan), '—');
    });
  });
}
