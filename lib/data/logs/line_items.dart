// The item rules legacy expenses.ts and maintenance.ts each wrote out
// (`cleanCategoryName`/`cleanServiceType` and `normalizeItems`).

/// Trimmed, with inner whitespace collapsed to single spaces.
String cleanItemName(String name) =>
    name.trim().replaceAll(RegExp(r'\s+'), ' ');

/// Legacy `normalizeItems`: [items], then [extraNames], then [primaryName];
/// blanks dropped; the first spelling of a name wins (case-insensitive);
/// amounts that aren't positive become 0.
///
/// Legacy quirk, kept: extra names come before the primary one, so with any
/// extra names the first of them becomes the primary.
List<({String name, num amount})> normalizeLineItems(
  String primaryName, {
  Iterable<String> extraNames = const [],
  Iterable<({String name, num amount})> items = const [],
}) {
  final seen = <String>{};
  final out = <({String name, num amount})>[];
  void push(String name, num amount) {
    final clean = cleanItemName(name);
    if (clean.isEmpty || !seen.add(clean.toLowerCase())) return;
    out.add((name: clean, amount: amount.isFinite && amount > 0 ? amount : 0));
  }

  for (final item in items) {
    push(item.name, item.amount);
  }
  for (final name in extraNames) {
    push(name, 0);
  }
  push(primaryName, 0);
  return out;
}

/// Legacy `mapExpense`/`mapMaintenance` ordering: the primary name's item
/// first, else a zero item for it in front of the others.
List<T> primaryFirst<T>(
  String primary,
  List<T> items,
  String Function(T) nameOf,
  T Function(String name) zero,
) {
  final key = primary.toLowerCase();
  final match = items.where((i) => nameOf(i).toLowerCase() == key);
  if (match.isEmpty) return [zero(primary), ...items];
  return [match.first, ...items.where((i) => nameOf(i).toLowerCase() != key)];
}
