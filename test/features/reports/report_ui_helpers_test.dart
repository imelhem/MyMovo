// Layout and formatting helpers of the Reports UI (legacy had no tests for
// these; they pin the ported arithmetic).
import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/domain/reports/types.dart';
import 'package:mymovo/features/reports/ui/report_parts.dart';
import 'package:mymovo/features/reports/ui/reports_tab_bar.dart';
import 'package:mymovo/features/reports/ui/reveal.dart';
import 'package:mymovo/features/reports/ui/summary_grid.dart';
import 'package:mymovo/features/reports/ui/tile_metrics.dart';

void main() {
  test('cards per row never squeeze a card under 180', () {
    expect(cardsPerRow(360), 1);
    expect(cardsPerRow(412), 2);
    expect(cardsPerRow(1000), 5);
    expect(kpiCardWidth(360), 240);
    expect(kpiCardWidth(412), 184);
  });

  test('reveal windows overlap and end by progress 1', () {
    expect(Reveal.local(0, 0, 4), 0);
    expect(Reveal.local(0.25, 0, 4), 0.5);
    expect(Reveal.local(0.125, 1, 4), 0);
    expect(Reveal.local(1, 3, 4), 1);
    expect(Reveal.local(0.5, 0, 1), 1);
  });

  test('bullet ranges for the General summary', () {
    expect(balanceRanges(-300), [0, 0, 1000]);
    expect(balanceRanges(800), [0, 0, 1600]);
    expect(coverageRanges(500, 400), [200, 400, 625]);
    expect(coverageRanges(0, 0), [0, 0, 1.25]);
  });

  test('unit suffixes and the widget unit', () {
    expect(unitSuffix(OdometerUnit.hours), 'hrs');
    expect(unitSuffix(null), 'L');
    expect(unitSuffix(OdometerUnit.mi), 'mi');
    const w = ReportWidget(
      key: 'x',
      kind: MetricKind.distance,
      value: null,
      byUnit: [UnitBreakdown(unit: null, value: 1, vehicleCount: 1)],
    );
    expect(widgetUnit(w), 'volume');
    expect(widgetUnit(null), isNull);
  });

  test('the tab strip scrolls only as far as needed', () {
    double? target(double x, double current) => scrollTargetFor(
      x: x,
      width: 100,
      viewport: 360,
      content: 1000,
      current: current,
    );
    expect(target(16, 0), isNull);
    expect(target(500, 0), 500 + 100 + 8 - 360);
    expect(target(100, 300), 92);
    expect(target(950, 0), 640);
  });
}
