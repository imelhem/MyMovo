// Port of legacy-rn/test/unit/reports/service.test.ts.
import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/logs/maintenance.dart';
import 'package:mymovo/domain/reports/service.dart';
import 'package:mymovo/domain/reports/types.dart';

import 'fixtures.dart';

/// Legacy's service fixture: preventive, 2026-01-07, 50, 'Oil change'.
/// `types` stands for legacy `serviceTypes` (the Dart record derives it
/// from the line items).
MaintenanceRecord svc({
  required int id,
  int vehicleId = 1,
  String date = '2026-01-07',
  MaintenanceKind type = MaintenanceKind.preventive,
  String serviceType = 'Oil change',
  List<String>? types,
  num totalCost = 50,
}) => service(
  id: id,
  vehicleId: vehicleId,
  date: date,
  type: type,
  serviceType: serviceType,
  totalCost: totalCost,
  items: [
    for (final t in types ?? [serviceType]) (serviceType: t, amount: 0),
  ],
);

List<Slice> slices(ReportResult r, String key) =>
    (r.chart(key) as DonutChartSpec).slices;
double sliceTotal(List<Slice> s) => s.fold(0, (a, b) => a + b.value);

void main() {
  group('empty dataset', () {
    final result = buildServiceReport(dataset(allBounds: true));
    test('no data for every widget', () {
      for (final x in result.widgets) {
        expect(x.value, isNull, reason: x.key);
      }
    });
    test('widgets and charts in order', () {
      expect(
        [for (final x in result.widgets) x.key],
        [
          'serviceCostTotal',
          'serviceCostPerDay',
          'preventiveCost',
          'correctiveCost',
          'preventiveCount',
          'correctiveCount',
        ],
      );
      expect(
        [for (final c in result.charts) c.key],
        ['monthlyServiceCost', 'costByServiceType', 'serviceKindSplit'],
      );
    });
    test('every chart empty', () {
      final trend = result.chart('monthlyServiceCost') as BarChartSpec;
      expect(trend.series.every((s) => s.points.isEmpty), isTrue);
      expect(slices(result, 'costByServiceType'), isEmpty);
      expect(slices(result, 'serviceKindSplit'), isEmpty);
    });
  });

  group('mixed dataset', () {
    final result = buildServiceReport(
      dataset(
        services: [
          svc(id: 1, totalCost: 70),
          svc(id: 2, date: '2026-02-18', totalCost: 150, serviceType: 'Brakes'),
        ],
      ),
    );
    test('sums totalCost', () {
      expect(w(result, 'serviceCostTotal').value, 220);
      expect(w(result, 'serviceCostTotal').kind, MetricKind.money);
    });
    test('per day over the inclusive day count', () {
      expect(w(result, 'serviceCostPerDay').value, closeTo(220 / 90, 1e-10));
    });
    test('monthly cost across padded buckets', () {
      expect(
        (result.chart('monthlyServiceCost') as BarChartSpec).series[0].points,
        [
          (label: '2026-01', value: 70.0),
          (label: '2026-02', value: 150.0),
          (label: '2026-03', value: 0.0),
        ],
      );
    });
    test('donut by service type, largest first', () {
      final s = slices(result, 'costByServiceType');
      expect(s, [
        (label: 'Brakes', value: 150.0),
        (label: 'Oil change', value: 70.0),
      ]);
      expect(sliceTotal(s), 220);
    });
  });

  group('unbounded', () {
    test('no per-day average', () {
      final r = buildServiceReport(
        dataset(allBounds: true, services: [svc(id: 1, totalCost: 220)]),
      );
      expect(w(r, 'serviceCostTotal').value, 220);
      expect(w(r, 'serviceCostPerDay').value, isNull);
    });
    test('months come from the data', () {
      final r = buildServiceReport(
        dataset(
          allBounds: true,
          services: [
            svc(id: 1),
            svc(id: 2, date: '2026-02-18', serviceType: 'Brakes'),
          ],
        ),
      );
      expect((r.chart('monthlyServiceCost') as BarChartSpec).series[0].points, [
        (label: '2026-01', value: 50.0),
        (label: '2026-02', value: 50.0),
      ]);
    });
  });

  group('multi-type records', () {
    final result = buildServiceReport(
      dataset(
        services: [
          svc(id: 1, types: ['Oil change', 'Filters'], totalCost: 120),
          svc(id: 2, date: '2026-02-18', serviceType: 'Brakes', totalCost: 200),
        ],
      ),
    );
    test('split evenly, not charged twice', () {
      expect(slices(result, 'costByServiceType'), [
        (label: 'Brakes', value: 200.0),
        (label: 'Filters', value: 60.0),
        (label: 'Oil change', value: 60.0),
      ]);
    });
    test('donut sums back to the total', () {
      expect(w(result, 'serviceCostTotal').value, 320);
      expect(sliceTotal(slices(result, 'costByServiceType')), 320);
    });
    test('the types list wins over a stale single serviceType', () {
      final r = buildServiceReport(
        dataset(
          services: [
            svc(
              id: 1,
              types: ['Oil change', 'Brakes', 'Air filter'],
              totalCost: 90,
            ),
          ],
        ),
      );
      final s = slices(r, 'costByServiceType');
      expect(s, [
        (label: 'Air filter', value: 30.0),
        (label: 'Brakes', value: 30.0),
        (label: 'Oil change', value: 30.0),
      ]);
      expect(sliceTotal(s), 90);
    });
  });

  group('unattributed service types', () {
    test('falls back to serviceType when the list is empty', () {
      final r = buildServiceReport(
        dataset(
          services: [
            svc(id: 1, serviceType: 'Wipers', types: [], totalCost: 40),
          ],
        ),
      );
      expect(slices(r, 'costByServiceType'), [(label: 'Wipers', value: 40.0)]);
    });
    test('an untyped record goes to the fallback label', () {
      final r = buildServiceReport(
        dataset(
          services: [svc(id: 1, serviceType: '   ', types: [], totalCost: 45)],
        ),
      );
      final s = slices(r, 'costByServiceType');
      expect(s, [(label: unspecifiedServiceType, value: 45.0)]);
      expect(sliceTotal(s), w(r, 'serviceCostTotal').value);
    });
  });

  group('preventive vs corrective', () {
    test('cost and count by kind sum to the total', () {
      final r = buildServiceReport(
        dataset(
          services: [
            svc(id: 1, totalCost: 70),
            svc(id: 2, totalCost: 30),
            svc(
              id: 3,
              date: '2026-02-18',
              type: MaintenanceKind.corrective,
              totalCost: 150,
            ),
          ],
        ),
      );
      expect(w(r, 'preventiveCost').value, 100);
      expect(w(r, 'correctiveCost').value, 150);
      expect(w(r, 'preventiveCount').value, 2);
      expect(w(r, 'correctiveCount').value, 1);
      expect(
        w(r, 'preventiveCost').value! + w(r, 'correctiveCost').value!,
        w(r, 'serviceCostTotal').value,
      );
    });
    test('null for both kinds when nothing was serviced', () {
      final r = buildServiceReport(dataset());
      expect(w(r, 'serviceCostTotal').value, isNull);
      for (final key in [
        'preventiveCost',
        'correctiveCost',
        'preventiveCount',
        'correctiveCount',
      ]) {
        expect(w(r, key).value, isNull, reason: key);
      }
    });
    test('zero for a kind without records', () {
      final r = buildServiceReport(
        dataset(
          services: [svc(id: 1, totalCost: 70), svc(id: 2, totalCost: 30)],
        ),
      );
      expect(w(r, 'preventiveCost').value, 100);
      expect(w(r, 'preventiveCount').value, 2);
      expect(w(r, 'correctiveCost').value, 0);
      expect(w(r, 'correctiveCount').value, 0);
      expect(slices(r, 'serviceKindSplit'), [
        (label: 'reports.slices.preventive', value: 100.0),
      ]);
    });
    test('"other" counts in the total but in neither tile', () {
      final r = buildServiceReport(
        dataset(
          services: [
            svc(id: 1, totalCost: 70),
            svc(id: 2, type: MaintenanceKind.corrective, totalCost: 60),
            svc(
              id: 3,
              date: '2026-02-18',
              type: MaintenanceKind.other,
              totalCost: 50,
            ),
          ],
        ),
      );
      expect(w(r, 'serviceCostTotal').value, 180);
      expect(w(r, 'preventiveCost').value, 70);
      expect(w(r, 'correctiveCost').value, 60);
      expect(w(r, 'preventiveCount').value, 1);
      expect(w(r, 'correctiveCount').value, 1);
      final s = slices(r, 'serviceKindSplit');
      expect(s, [
        (label: 'reports.slices.preventive', value: 70.0),
        (label: 'reports.slices.corrective', value: 60.0),
      ]);
      expect(sliceTotal(s), 130);
    });
    test('fixed kind order, summing to the headline', () {
      final r = buildServiceReport(
        dataset(
          services: [
            svc(id: 1, totalCost: 70),
            svc(
              id: 2,
              date: '2026-02-18',
              type: MaintenanceKind.corrective,
              totalCost: 150,
            ),
          ],
        ),
      );
      final s = slices(r, 'serviceKindSplit');
      expect(s, [
        (label: 'reports.slices.preventive', value: 70.0),
        (label: 'reports.slices.corrective', value: 150.0),
      ]);
      expect(sliceTotal(s), w(r, 'serviceCostTotal').value);
    });
  });

  group('boundary cases', () {
    test('a recorded zero is a real zero', () {
      final r = buildServiceReport(
        dataset(services: [svc(id: 1, totalCost: 0)]),
      );
      expect(w(r, 'serviceCostTotal').value, 0);
      expect(w(r, 'serviceCostPerDay').value, 0);
      expect(slices(r, 'costByServiceType'), isEmpty);
    });
    test('a fleet-wide bill sums without splitting by unit', () {
      final r = buildServiceReport(
        dataset(
          scope: const VehicleScope.all(),
          vehicles: [
            vehicle(1, name: 'Vito'),
            vehicle(2, name: 'Generator', unit: OdometerUnit.hours),
          ],
          services: [
            svc(id: 1, vehicleId: 1, totalCost: 100),
            svc(id: 2, vehicleId: 2, serviceType: 'Serviced', totalCost: 60),
          ],
        ),
      );
      expect(w(r, 'serviceCostTotal').value, 160);
      expect(w(r, 'serviceCostPerDay').value, closeTo(160 / 90, 1e-10));
    });
  });
}
