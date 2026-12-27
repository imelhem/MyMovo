// Legacy `daysBetweenToday` / `shortDayLabel`: the day headings of the
// record feeds (garage home, history).
import 'package:intl/intl.dart' show DateFormat;

import '../core/dates.dart';
import '../l10n/gen/app_localizations.dart';

/// Whole local days from today to [iso]; null if it does not parse.
int? daysFromToday(String iso) {
  final d = DateTime.tryParse('${iso}T00:00:00');
  if (d == null) return null;
  final t = DateTime.parse('${todayIso()}T00:00:00');
  return jsRound(d.difference(t).inMilliseconds / 86400000);
}

/// "Dec 3", "3 dic", ...; the raw date if invalid.
String shortDay(String iso, String lang) {
  final d = DateTime.tryParse('${iso}T00:00:00');
  return d == null ? iso : DateFormat.MMMd(lang).format(d);
}

/// Today, Yesterday, else the short day.
String dayHeading(AppLocalizations l, String iso, String lang) =>
    switch (daysFromToday(iso)) {
      0 => l.vehiclesDashboardToday,
      -1 => l.vehiclesDashboardYesterday,
      _ => shortDay(iso, lang),
    };
