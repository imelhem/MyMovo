// Port of legacy-rn/test/unit/reports/pdf-document.test.ts. Legacy mocked
// the formatters; these run the real ones with default (en, km) settings.
import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/app/format.dart';
import 'package:mymovo/data/settings/app_settings.dart';
import 'package:mymovo/domain/reports/types.dart';
import 'package:mymovo/features/reports/pdf_document.dart';

ReportPdfInput input({
  String title = 'General report',
  String vehicle = 'Selected car',
  String tab = 'general',
  bool rtl = false,
  String? unit,
  List<ReportWidget> widgets = const [],
  List<ChartSpec> charts = const [],
}) => ReportPdfInput(
  title: title,
  vehicle: vehicle,
  period: '2026-10-01 – 2026-10-28',
  entries: '7 entries',
  tab: tab,
  rtl: rtl,
  unit: unit,
  translate: (key) => key,
  empty: 'No data',
  format: const AppFormat(AppSettings.defaults, 'en'),
  result: ReportResult(widgets: widgets, charts: charts),
);

void main() {
  test('exports the selected report, scope, period, all metrics and '
      'off-screen charts', () {
    final html = buildReportPdfHtml(
      input(
        widgets: const [
          ReportWidget(key: 'balance', kind: MetricKind.money, value: -403.05),
          ReportWidget(
            key: 'distanceTotal',
            kind: MetricKind.distance,
            value: null,
            byUnit: [
              UnitBreakdown(unit: OdometerUnit.km, value: 100, vehicleCount: 1),
              UnitBreakdown(unit: OdometerUnit.mi, value: 50, vehicleCount: 1),
            ],
          ),
        ],
        charts: const [
          BarChartSpec('comparison', [
            ChartSeries(
              nameKey: 'Cost',
              points: [(label: 'Car A', value: 403.05)],
            ),
          ]),
          LineChartSpec('trend', [(x: 1, y: 5), (x: 2, y: 10)]),
          DonutChartSpec('split', [(label: 'Fuel', value: 100)]),
        ],
      ),
    );
    for (final text in [
      'Selected car',
      '2026-10-01',
      '7 entries',
      '403.05',
      '100 km',
      '50 mi',
      'Car A',
      'Fuel',
      'polyline',
      'circle',
      'reports.widgets.general.balance',
      'reports.charts.general.trend',
    ]) {
      expect(html, contains(text));
    }
  });

  test('escapes user data and chart labels', () {
    final html = buildReportPdfHtml(
      input(
        title: '<script>alert(1)</script>',
        vehicle: 'Car <img src=x onerror=alert(1)>',
        charts: const [
          DonutChartSpec('split', [
            (label: '<script>bad()</script>', value: 10),
          ]),
        ],
      ),
    );
    expect(html, isNot(contains('<script>')));
    expect(html, isNot(contains('<img')));
    expect(html, contains('&lt;script&gt;'));
  });

  test('supports RTL and preserves zero versus missing data outside '
      'General', () {
    expect(buildReportPdfHtml(input(rtl: true)), contains('dir="rtl"'));
    const widgets = [
      ReportWidget(key: 'balance', kind: MetricKind.money, value: null),
    ];
    expect(
      buildReportPdfHtml(input(widgets: widgets)),
      contains(r'<strong dir="auto">$0.00</strong>'),
    );
    expect(
      buildReportPdfHtml(input(widgets: widgets, tab: 'income')),
      contains('<strong dir="auto">—</strong>'),
    );
  });

  test('uses the selected vehicle odometer unit without a fleet '
      'breakdown', () {
    final html = buildReportPdfHtml(
      input(
        unit: 'mi',
        widgets: const [
          ReportWidget(
            key: 'distanceTotal',
            kind: MetricKind.distance,
            value: 50,
          ),
        ],
      ),
    );
    expect(html, contains('<strong dir="auto">50 mi</strong>'));
  });

  test('empty charts print the empty text; donut rings tile the circle', () {
    final html = buildReportPdfHtml(
      input(
        charts: const [
          BarChartSpec('a', []),
          LineChartSpec('b', [(x: 1, y: 1)]),
          DonutChartSpec('c', [(label: 'x', value: 1), (label: 'y', value: 3)]),
        ],
      ),
    );
    expect(RegExp('<p>No data</p>').allMatches(html), hasLength(2));
    expect(html, contains('stroke-dasharray="25 75" stroke-dashoffset="0"'));
    expect(html, contains('stroke-dasharray="75 25" stroke-dashoffset="-25"'));
  });
}
