// Port of legacy-rn/test/unit/reports/reading.test.ts.
import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/logs/readings.dart';
import 'package:mymovo/domain/reports/reading.dart';
import 'package:mymovo/domain/reports/types.dart';

import 'fixtures.dart';

/// Legacy's fixture: 2026-01-01, 1000.
Reading rd(
  int id, {
  int vehicleId = 1,
  String date = '2026-01-01',
  num odometer = 1000,
}) => reading(id: id, vehicleId: vehicleId, date: date, odometer: odometer);

List<LinePoint> line(ReportResult r, String key) =>
    (r.chart(key) as LineChartSpec).points;
List<BarPoint> bar(ReportResult r, String key) =>
    (r.chart(key) as BarChartSpec).series[0].points;

final kmHours = [
  vehicle(1, name: 'Vito'),
  vehicle(2, name: 'Generator', unit: OdometerUnit.hours),
];

UnitBreakdown km(double v) =>
    UnitBreakdown(unit: OdometerUnit.km, value: v, vehicleCount: 1);
UnitBreakdown hours(double v) =>
    UnitBreakdown(unit: OdometerUnit.hours, value: v, vehicleCount: 1);

void main() {
  group('empty dataset', () {
    final result = buildReadingReport(dataset(allBounds: true));
    test('no data; documented widgets and charts', () {
      for (final x in result.widgets) {
        expect(x.value, isNull, reason: x.key);
      }
      expect(
        [for (final x in result.widgets) x.key],
        [
          'readingCount',
          'latestReading',
          'avgIntervalDays',
          'distancePerInterval',
          'minReading',
          'maxReading',
          'changeVsPrevious',
        ],
      );
      expect(
        [for (final c in result.charts) c.key],
        ['readingTrend', 'readingsPerMonth', 'intervalTrend'],
      );
    });
    test('every chart empty', () {
      expect(line(result, 'readingTrend'), isEmpty);
      final perMonth = result.chart('readingsPerMonth') as BarChartSpec;
      expect(perMonth.series[0].nameKey, 'reports.series.readings');
      expect(perMonth.series[0].points, isEmpty);
      expect(line(result, 'intervalTrend'), isEmpty);
    });
  });

  group('mixed dataset', () {
    final result = buildReadingReport(
      dataset(
        readings: [
          rd(1),
          rd(2, date: '2026-02-01', odometer: 1450),
          rd(3, date: '2026-03-01', odometer: 1900),
        ],
      ),
    );
    test('count, positions and gaps', () {
      expect(w(result, 'readingCount').value, 3);
      expect(w(result, 'readingCount').kind, MetricKind.count);
      expect(w(result, 'latestReading').value, 1900);
      expect(w(result, 'minReading').value, 1000);
      expect(w(result, 'maxReading').value, 1900);
      expect(w(result, 'avgIntervalDays').value, closeTo((31 + 28) / 2, 1e-10));
      expect(w(result, 'avgIntervalDays').kind, MetricKind.days);
      expect(w(result, 'distancePerInterval').value, 450);
      expect(w(result, 'changeVsPrevious').value, 450);
    });
    test('no byUnit for one vehicle', () {
      expect(w(result, 'latestReading').byUnit, isNull);
      expect(w(result, 'distancePerInterval').byUnit, isNull);
    });
    test('trend and intervals on the real day axis; per-month counts', () {
      expect(line(result, 'readingTrend'), [
        (x: 0.0, y: 1000.0),
        (x: 31.0, y: 1450.0),
        (x: 59.0, y: 1900.0),
      ]);
      expect(line(result, 'intervalTrend'), [
        (x: 31.0, y: 31.0),
        (x: 59.0, y: 28.0),
      ]);
      expect(bar(result, 'readingsPerMonth'), [
        (label: '2026-01', value: 1.0),
        (label: '2026-02', value: 1.0),
        (label: '2026-03', value: 1.0),
      ]);
    });
  });

  group('all vehicles across units', () {
    final result = buildReadingReport(
      dataset(
        scope: const VehicleScope.all(),
        vehicles: kmHours,
        readings: [
          rd(1, vehicleId: 1),
          rd(2, vehicleId: 1, date: '2026-02-01', odometer: 1450),
          rd(3, vehicleId: 2, odometer: 10),
          rd(4, vehicleId: 2, date: '2026-02-01', odometer: 50),
        ],
      ),
    );
    test('absolute readings are never summed', () {
      final x = w(result, 'latestReading');
      expect(x.value, isNull);
      expect(x.byUnit, [km(1450), hours(50)]);
    });
    test('min, max and change per unit group', () {
      expect(w(result, 'minReading').byUnit, [km(1000), hours(10)]);
      expect(w(result, 'maxReading').byUnit, [km(1450), hours(50)]);
      expect(w(result, 'distancePerInterval').byUnit, [km(450), hours(40)]);
      expect(w(result, 'changeVsPrevious').byUnit, [km(450), hours(40)]);
    });
    test('pooled cadence; no line for several vehicles', () {
      expect(w(result, 'avgIntervalDays').value, 31);
      expect(w(result, 'avgIntervalDays').byUnit, isNull);
      expect(w(result, 'readingCount').value, 4);
      expect(line(result, 'readingTrend'), isEmpty);
    });
  });

  group('backwards and duplicate readings', () {
    test('ignores a meter that moved backwards', () {
      final r = buildReadingReport(
        dataset(
          readings: [
            rd(1),
            rd(2, date: '2026-01-10', odometer: 1450),
            rd(3, date: '2026-02-01', odometer: 1200),
            rd(4, date: '2026-02-10', odometer: 1250),
          ],
        ),
      );
      expect(w(r, 'distancePerInterval').value, 250);
      expect(w(r, 'readingCount').value, 4);
      expect(w(r, 'minReading').value, 1000);
      expect(w(r, 'maxReading').value, 1450);
      expect(w(r, 'latestReading').value, 1250);
    });
    test('a correction is a negative change, never a negative distance', () {
      final r = buildReadingReport(
        dataset(
          readings: [
            rd(1),
            rd(2, date: '2026-02-01', odometer: 1200),
            rd(3, date: '2026-03-01', odometer: 900),
          ],
        ),
      );
      expect(w(r, 'changeVsPrevious').value, -300);
      expect(w(r, 'distancePerInterval').value, 200);
    });
    test('ignores a duplicate reading', () {
      final r = buildReadingReport(
        dataset(
          readings: [
            rd(1),
            rd(2),
            rd(3, date: '2026-01-11', odometer: 1100),
          ],
        ),
      );
      expect(w(r, 'readingCount').value, 3);
      expect(w(r, 'distancePerInterval').value, 100);
      expect(w(r, 'avgIntervalDays').value, 10);
      expect(w(r, 'latestReading').value, 1100);
    });
    test('vehicles are never paired with each other', () {
      final r = buildReadingReport(
        dataset(
          scope: const VehicleScope.all(),
          vehicles: [
            vehicle(1, name: 'Vito'),
            vehicle(2, name: 'Trailer'),
          ],
          readings: [
            rd(1, vehicleId: 1),
            rd(2, vehicleId: 2, date: '2026-02-01', odometer: 5000),
          ],
        ),
      );
      expect(w(r, 'avgIntervalDays').value, isNull);
      expect(w(r, 'distancePerInterval').value, isNull);
      expect(w(r, 'changeVsPrevious').value, isNull);
      expect(w(r, 'latestReading').value, 5000);
      expect(w(r, 'readingCount').value, 2);
    });
  });

  test('a single reading: position only', () {
    final r = buildReadingReport(dataset(readings: [rd(1)]));
    expect(w(r, 'readingCount').value, 1);
    expect(w(r, 'latestReading').value, 1000);
    expect(w(r, 'minReading').value, 1000);
    expect(w(r, 'maxReading').value, 1000);
    expect(w(r, 'avgIntervalDays').value, isNull);
    expect(w(r, 'distancePerInterval').value, isNull);
    expect(w(r, 'changeVsPrevious').value, isNull);
    expect(line(r, 'intervalTrend'), isEmpty);
    expect(line(r, 'readingTrend'), [(x: 0.0, y: 1000.0)]);
  });

  test('unbounded: months come from the data', () {
    final r = buildReadingReport(
      dataset(
        allBounds: true,
        readings: [
          rd(1),
          rd(2, date: '2026-02-18', odometer: 1450),
        ],
      ),
    );
    expect(w(r, 'readingCount').value, 2);
    expect(w(r, 'avgIntervalDays').value, 48);
    expect(w(r, 'distancePerInterval').value, 450);
    expect(bar(r, 'readingsPerMonth'), [
      (label: '2026-01', value: 1.0),
      (label: '2026-02', value: 1.0),
    ]);
  });
}
