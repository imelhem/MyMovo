// Port of legacy-rn/src/reports/pdf-document.ts: the printable HTML of one
// report. Every metric and every chart is included, off-screen ones too.
import '../../app/format.dart';
import '../../domain/reports/types.dart';
import 'ui/tile_metrics.dart';

class ReportPdfInput {
  const ReportPdfInput({
    required this.title,
    required this.vehicle,
    required this.period,
    required this.entries,
    required this.result,
    required this.tab,
    required this.rtl,
    required this.translate,
    required this.empty,
    required this.format,
    this.unit,
  });

  final String title;
  final String vehicle;
  final String period;
  final String entries;
  final ReportResult result;
  final String tab;

  /// The selected vehicle's odometer unit (`km`, `mi`, `hours`).
  final String? unit;
  final bool rtl;
  final String Function(String key) translate;
  final String empty;
  final AppFormat format;
}

const _entities = {
  '&': '&amp;',
  '<': '&lt;',
  '>': '&gt;',
  '"': '&quot;',
  "'": '&#39;',
};

String _escape(Object? value) =>
    '$value'.replaceAllMapped(RegExp('[&<>"\']'), (m) => _entities[m[0]]!);

const _colors = [
  '#00717e',
  '#dd7134',
  '#33a57a',
  '#8b67b1',
  '#467cb8',
  '#a84f59',
];

String _color(int index) => _colors[index % _colors.length];

/// SVG coordinates print as JS numbers do.
String _n(num value) => jsNumberString(value);

String _chartHtml(
  ChartSpec chart,
  String Function(String) translate,
  String empty,
  String Function(num) number,
) {
  switch (chart) {
    case BarChartSpec(:final series):
      var scale = 1.0;
      for (final s in series) {
        for (final p in s.points) {
          if (p.value.abs() > scale) scale = p.value.abs();
        }
      }
      final body = [
        for (final (index, s) in series.indexed)
          '<h3>${_escape(translate(s.nameKey))}</h3>${[for (final p in s.points) '<div class="barrow"><div class="barlabel">${_escape(p.label)} <b dir="ltr">${_escape(number(p.value))}</b></div><div class="track"><div style="background:${_color(index)};width:${_n((p.value.abs() / scale * 100).clamp(0, double.infinity))}%"></div></div></div>'].join()}',
      ].join();
      return body.isEmpty ? '<p>${_escape(empty)}</p>' : body;
    case DonutChartSpec(:final slices):
      final shown = [
        for (final s in slices)
          if (s.value.isFinite && s.value > 0) s,
      ];
      final total = shown.fold(0.0, (sum, s) => sum + s.value);
      if (total <= 0) return '<p>${_escape(empty)}</p>';
      var offset = 0.0;
      final rings = StringBuffer();
      for (final (index, s) in shown.indexed) {
        final length = s.value / total * 100;
        rings.write(
          '<circle cx="110" cy="110" r="75" fill="none" stroke="${_color(index)}" stroke-width="32" pathLength="100" stroke-dasharray="${_n(length)} ${_n(100 - length)}" stroke-dashoffset="${_n(-offset)}" transform="rotate(-90 110 110)"/>',
        );
        offset += length;
      }
      final rows = [
        for (final (index, s) in shown.indexed)
          '<tr><td><span style="color:${_color(index)}">●</span> ${_escape(s.label)}</td><td dir="ltr">${_escape(number(s.value))} · ${number(s.value / total * 100)}%</td></tr>',
      ].join();
      return '<svg viewBox="0 0 220 220" class="donut">$rings</svg><table>$rows</table>';
    case LineChartSpec(:final points, :final unitKey):
      final shown = [
        for (final p in points)
          if (p.x.isFinite && p.y.isFinite) p,
      ];
      if (shown.length < 2) return '<p>${_escape(empty)}</p>';
      final xs = shown.map((p) => p.x);
      final ys = shown.map((p) => p.y);
      final minX = xs.reduce((a, b) => a < b ? a : b);
      final maxX = xs.reduce((a, b) => a > b ? a : b);
      final minY = [0.0, ...ys].reduce((a, b) => a < b ? a : b);
      final maxY = [...ys, minY + 1].reduce((a, b) => a > b ? a : b);
      final spanX = maxX - minX < 1 ? 1 : maxX - minX;
      final line = [
        for (final p in shown)
          '${_n(45 + (p.x - minX) / spanX * 500)},${_n(190 - (p.y - minY) / (maxY - minY) * 165)}',
      ].join(' ');
      final unit = unitKey == null
          ? ''
          : '<p>${_escape(translate(unitKey))}</p>';
      final rows = [
        for (final p in shown)
          '<tr><td dir="ltr">${_escape(number(p.x))}</td><td dir="ltr">${_escape(number(p.y))}</td></tr>',
      ].join();
      return '<svg viewBox="0 0 580 230" class="line" dir="ltr"><path d="M45 20 V190 H550" stroke="#b7c8ca" fill="none"/><polyline points="$line" fill="none" stroke="#00717e" stroke-width="3"/><text x="5" y="25">${_escape(number(maxY))}</text><text x="5" y="190">${_escape(number(minY))}</text><text x="45" y="217">${_escape(number(minX))}</text><text x="490" y="217">${_escape(number(maxX))}</text></svg>$unit<table>$rows</table>';
  }
}

const _style =
    '@page{size:A4;margin:16mm}*{box-sizing:border-box}body{font-family:Arial,sans-serif;color:#19272b;font-size:12px;margin:0;line-height:1.5}header{border-bottom:3px solid #00717e;padding-bottom:14px;margin-bottom:18px}header small{color:#00717e;letter-spacing:2px}h1{font-size:24px;margin:5px 0}header p{margin:3px 0;color:#526369}.metrics{display:flex;flex-wrap:wrap;gap:10px}.metric{width:48%;padding:12px;border:1px solid #cedbdd;border-radius:12px;break-inside:avoid}.metric h2{font-size:11px;color:#526369;font-weight:normal;margin:0 0 8px}.metric strong{font-size:19px;overflow-wrap:anywhere}.chart{margin-top:20px;border-top:1px solid #cedbdd;padding-top:12px}h2{font-size:17px;break-after:avoid}h3{font-size:12px;margin:8px 0}.barrow{margin:8px 0;break-inside:avoid}.barlabel{display:flex;justify-content:space-between;gap:14px}.track{height:12px;background:#e9f0f1;border-radius:3px}.track div{height:12px;border-radius:3px;print-color-adjust:exact;-webkit-print-color-adjust:exact}svg{display:block;max-width:100%;break-inside:avoid}.donut{width:220px;margin:auto}.line{width:100%;max-height:230px}table{border-collapse:collapse;width:100%;font-size:11px}td{padding:6px;border-bottom:1px solid #e2e9eb;overflow-wrap:anywhere}tr{break-inside:avoid}footer{margin-top:24px;border-top:1px solid #cedbdd;padding-top:10px;color:#526369}body{print-color-adjust:exact;-webkit-print-color-adjust:exact}';

const _brand =
    '<span style="color:#127774">my</span><b style="color:#000">Movo</b>';

String buildReportPdfHtml(ReportPdfInput input) {
  final t = input.translate;
  final f = input.format;
  String number(num v) => v.isFinite ? f.number(v, maxFraction: 2) : '—';

  final widgets = input.result.widgets.map((w) {
    String format(double value, String? unit) => switch (w.kind) {
      MetricKind.distance => f.km(
        value,
        unit == 'hours' ? 'hours' : (unit == 'mi' ? 'mi' : 'km'),
      ),
      MetricKind.volume =>
        w.key == 'totalEnergyKwh'
            ? '${number(value)} kWh'
            : '${formatFillAmount(value)} ${f.fillUnitSuffix}',
      _ => fullValue(f, w.kind, value, unit),
    };
    final general = input.tab == 'general';
    final byUnit = w.byUnit;
    final String value;
    if (byUnit != null && byUnit.isNotEmpty) {
      value = byUnit
          .map((row) {
            final unit = row.unit?.name ?? 'volume';
            final v = row.value;
            return '$unit: ${v == null ? (general ? format(0, unit) : '—') : format(v, unit)}';
          })
          .join(' · ');
    } else {
      final v = w.value;
      value = v == null
          ? (general ? format(0, input.unit) : '—')
          : format(v, input.unit);
    }
    return '<div class="metric"><h2>${_escape(t('reports.widgets.${input.tab}.${w.key}'))}</h2><strong dir="auto">${_escape(value)}</strong></div>';
  }).join();

  final charts = input.result.charts
      .map(
        (c) =>
            '<section class="chart"><h2>${_escape(t('reports.charts.${input.tab}.${c.key}'))}</h2>${_chartHtml(c, t, input.empty, number)}</section>',
      )
      .join();

  return '<!doctype html><html dir="${input.rtl ? 'rtl' : 'ltr'}"><head><meta charset="utf-8"><title>${_escape(input.title)}</title><style>\n  $_style\n  </style></head><body><header><small>$_brand</small><h1>${_escape(input.title)}</h1><p>${_escape(input.vehicle)}</p><p dir="auto">${_escape(input.period)}</p><p>${_escape(input.entries)}</p></header><div class="metrics">$widgets</div>$charts<footer>$_brand · ${_escape(input.vehicle)} · ${_escape(input.period)}</footer></body></html>';
}
