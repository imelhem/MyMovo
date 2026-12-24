// Port of legacy-rn/src/utils/date.ts, plus the JS number semantics the
// legacy date and schedule arithmetic relies on.

String _two(int v) => v.toString().padLeft(2, '0');

/// Legacy `toISODate` / `toISODateLocal`: the local calendar date.
String isoDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${_two(d.month)}-${_two(d.day)}';

/// Legacy `todayISO`.
String todayIso([DateTime? now]) => isoDate(now ?? DateTime.now());

/// Legacy `nowTime`: local HH:MM.
String nowTime([DateTime? now]) {
  final d = now ?? DateTime.now();
  return '${_two(d.hour)}:${_two(d.minute)}';
}

bool isValidIsoDate(String value) =>
    RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value.trim());

bool isValidTime(String value) {
  final m = RegExp(r'^(\d{2}):(\d{2})$').firstMatch(value.trim());
  if (m == null) return false;
  final h = int.parse(m.group(1)!);
  final min = int.parse(m.group(2)!);
  return h <= 23 && min <= 59;
}

/// JS `Math.round`: halves go toward +∞ (Math.round(-2.5) == -2), unlike
/// Dart's `round`, which goes away from zero.
int jsRound(num x) {
  final f = x.floorToDouble();
  return (x - f >= 0.5 ? f + 1 : f).toInt();
}

/// `Date.parse('${iso.slice(0, 10)}T00:00:00Z')` in ms, or null if invalid.
/// Like V8, a day up to 31 rolls over ('2026-02-30' is 2 March) and a
/// month or day out of that range is invalid.
int? utcDateMs(String iso) {
  final s = iso.length >= 10 ? iso.substring(0, 10) : iso;
  final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(s);
  if (m == null) return null;
  final (y, mo, d) = (
    int.parse(m.group(1)!),
    int.parse(m.group(2)!),
    int.parse(m.group(3)!),
  );
  if (mo < 1 || mo > 12 || d < 1 || d > 31) return null;
  return DateTime.utc(y, mo, d).millisecondsSinceEpoch;
}
