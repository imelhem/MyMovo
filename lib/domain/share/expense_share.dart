// Flutter-only (Pro, owner request 2026-12-27): an expense, fuel fill-up
// (an expense too) or income as plain
// text for the system share sheet, so an expense app such as Milleem, a chat
// or notes can take it in.
//
// The first line is one localized sentence: paid or received, the amount,
// where (expenses with a location), the date and the category, e.g.
// "Paid ILS 170 at Al-Ersal on 2026-12-27, category: Fuel". The amount is
// "<ISO code> <amount>" with ASCII digits and a dot whatever the app
// language, and the date stays YYYY-MM-DD, so another app can read them. The
// lines below repeat the record for people, in the app language and format.

/// The record's labels, already localized.
typedef ShareLabels = ({
  String total,
  String date,
  String vehicle,
  String odometer,
  String location,
  String driver,
  String payment,
  String description,
  String notes,
  String discount,
});

/// The headline sentences, from the ARB strings.
typedef ShareSentences = ({
  String Function(String amount, String place, String date, String category)
  paidAt,
  String Function(String amount, String date, String category) paid,
  String Function(String amount, String date, String category) received,
});

/// One expense, fill-up or income, as plain text. [extra] lines (already
/// labelled) follow the date. [money] formats an amount in the
/// app's currency and digits; [currencyCode] is the ISO code (empty if
/// unknown).
String recordShareText({
  required bool income,
  required ShareLabels labels,
  required ShareSentences sentences,
  required String category,
  required num amount,
  required String currencyCode,
  required String Function(num) money,
  required String date,
  String? time,
  String? title,
  List<({String category, num amount})> items = const [],
  List<String> extra = const [],
  num discount = 0,
  String? vehicle,
  String? odometer,
  String? location,
  String? driver,
  String? payment,
  String? description,
  String? notes,
}) {
  bool has(String? v) => (v ?? '').trim().isNotEmpty;
  final value = shareAmount(amount, currencyCode);
  final what = category.trim();
  final headline = income
      ? sentences.received(value, date, what)
      : has(location)
      ? sentences.paidAt(value, location!.trim(), date, what)
      : sentences.paid(value, date, what);
  final lines = <String>[
    headline,
    '',
    if (has(title)) title!.trim(),
    '${labels.total}: ${money(amount)}',
    '${labels.date}: ${date + (has(time) ? ' $time' : '')}',
    for (final line in extra)
      if (line.trim().isNotEmpty) line,
    if (items.length > 1)
      for (final item in items) '• ${item.category}: ${money(item.amount)}',
    if (discount > 0) '${labels.discount}: ${money(discount)}',
    if (has(vehicle)) '${labels.vehicle}: $vehicle',
    if (has(odometer)) '${labels.odometer}: $odometer',
    if (has(location)) '${labels.location}: $location',
    if (has(driver)) '${labels.driver}: $driver',
    if (has(payment)) '${labels.payment}: $payment',
    if (has(description)) '${labels.description}: $description',
    if (has(notes)) '${labels.notes}: $notes',
  ];
  return lines.join('\n');
}

/// "ILS 170": the ISO code, then [plainAmount]; the amount alone without a
/// code.
String shareAmount(num amount, String currencyCode) => [
  currencyCode.trim().toUpperCase(),
  plainAmount(amount),
].where((x) => x.isNotEmpty).join(' ');

/// The amount with ASCII digits, a dot and no grouping: 1234.5 → "1234.50",
/// 40 → "40".
String plainAmount(num amount) {
  final cents = (amount * 100).round();
  if (cents % 100 == 0) return (cents ~/ 100).toString();
  return (cents / 100).toStringAsFixed(2);
}
