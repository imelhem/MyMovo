// JS `Number(text)` and `parseFloat(text)`, which the legacy forms use to
// read numeric inputs. Dart's `num.tryParse` differs: it rejects '' (JS 0),
// accepts different literals and has no partial parse.

final _decimal = RegExp(r'^[+-]?(\d+\.?\d*|\.\d+)([eE][+-]?\d+)?$');
final _radix = RegExp(r'^0([xXoObB])([0-9a-fA-F]+)$');
final _prefix = RegExp(r'^[+-]?(\d+\.?\d*|\.\d+)([eE][+-]?\d+)?');
// JS trims all whitespace and line terminators, as Dart's trim() does.

/// JS `Number(text)`: NaN when the whole (trimmed) text isn't a number;
/// '' and whitespace are 0.
double jsNumber(String text) {
  final t = text.trim();
  if (t.isEmpty) return 0;
  if (_decimal.hasMatch(t)) return double.parse(t);
  if (t == 'Infinity' || t == '+Infinity') return double.infinity;
  if (t == '-Infinity') return double.negativeInfinity;
  final radix = _radix.firstMatch(t);
  if (radix != null) {
    final base = switch (radix[1]!.toLowerCase()) {
      'x' => 16,
      'o' => 8,
      _ => 2,
    };
    final v = int.tryParse(radix[2]!, radix: base);
    return v?.toDouble() ?? double.nan;
  }
  return double.nan;
}

/// JS `parseFloat(text)`: the longest leading decimal number, else NaN.
double jsParseFloat(String text) {
  final t = text.trimLeft();
  for (final (sign, value) in const [
    ('', double.infinity),
    ('+', double.infinity),
    ('-', double.negativeInfinity),
  ]) {
    if (t.startsWith('${sign}Infinity')) return value;
  }
  final m = _prefix.firstMatch(t);
  return m == null ? double.nan : double.parse(m[0]!);
}

/// JS `Number.isFinite(n) && n > 0 ? n : 0`.
double positiveOrZero(double n) => n.isFinite && n > 0 ? n : 0;
