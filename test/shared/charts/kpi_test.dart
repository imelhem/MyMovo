import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/shared/charts/bullet_chart.dart';
import 'package:mymovo/shared/widgets/kpi_card.dart';

void main() {
  test('bands are read from the sorted ranges', () {
    expect(kpiBandIndex(-5, [0, -10, 20]), 1);
    expect(kpiBandIndex(-10, [0, -10, 20]), 0);
    expect(kpiBandIndex(1, [0, -10, 20]), 2);
  });

  test('tone mirrors for lower-is-better metrics', () {
    expect(
      kpiStatus(value: 0, target: 0, ranges: [0, 2, 10], lowerIsBetter: true),
      (band: 0, tone: BulletStatusTone.good),
    );
    expect(
      kpiStatus(value: 5, target: 0, ranges: [0, 2, 10], lowerIsBetter: true),
      (band: 2, tone: BulletStatusTone.bad),
    );
    expect(kpiStatus(value: -1, target: 0, ranges: [-500, 0, 2000]), (
      band: 1,
      tone: BulletStatusTone.warn,
    ));
    expect(
      kpiStatus(
        value: 3,
        target: 3,
        ranges: [0, 1, 2],
        compareToTarget: true,
      ).band,
      1,
    );
  });

  test('the axis contains the value, target and band edges', () {
    final g = BulletGeometry(value: -100, target: 0, ranges: [-50, 0, 1000]);
    expect(g.axisMin, -100);
    expect(g.axisSpan, 1100);
    expect(g.valueX, 2);
    expect(g.scaleX(1000), 278);
    final bands = g.bands;
    expect(bands[0].$1, 2);
    expect(bands.every((b) => b.$2 >= 0), isTrue);
  });
}
