// Port of legacy-rn/src/reports/refueling.ts: fuel spend, volume, price and
// efficiency; electric charging, consumption and battery health; and the
// engine-hours figures for hour-metered vehicles. Distance-based figures are
// per unit group.
import 'dart:math' as math;

import '../../data/activity/dashboard.dart';
import '../../data/logs/fuel_logs.dart';
import 'series.dart';
import 'types.dart';

double? _totalOrNull(Iterable<num> values) =>
    values.isEmpty ? null : sum(values.toList());

double? _extreme(List<double> values, num Function(num, num) pick) {
  final usable = values.where((v) => v.isFinite);
  return usable.isEmpty ? null : usable.reduce((a, b) => pick(a, b).toDouble());
}

/// Fuel logs per vehicle, in first-seen vehicle order.
Map<int, List<FuelLog>> _perVehicle(List<FuelLog> logs) {
  final out = <int, List<FuelLog>>{};
  for (final log in logs) {
    (out[log.vehicleId] ??= []).add(log);
  }
  return out;
}

List<FuelLog> _ordered(Iterable<FuelLog> logs) =>
    byDateAsc(logs, (l) => l.date, (l) => l.id);

// ------------------------------------------------------------------ refuels

double? _priceOf(FuelLog log) {
  final p = log.pricePerLiter;
  if (p != null && p > 0) return p.toDouble();
  final derived = divide(log.cost, log.liters);
  return derived != null && derived > 0 ? derived : null;
}

typedef _Refuel = ({
  int vehicleId,
  String date,
  double liters,
  double cost,
  String? fuelType,
  String? station,
  double? price,
  double? distance,
});

List<_Refuel> _refuelSamples(ReportDataset dataset) {
  final samples = <_Refuel>[];
  for (final logs in _perVehicle(dataset.fuelLogs).values) {
    final ordered = _ordered(logs);
    final withOdometer = [
      for (final l in ordered)
        if (l.odometer != null) l,
    ];
    final distances = consecutiveDistances([
      for (final l in withOdometer) l.odometer!,
    ]);
    // Legacy pairs the i-th forward gap with the (i+1)-th reading, even when
    // a backwards reading was skipped.
    final distanceById = {
      for (final (i, d) in distances.indexed) withOdometer[i + 1].id: d,
    };
    for (final l in ordered) {
      samples.add((
        vehicleId: l.vehicleId,
        date: l.date,
        liters: l.liters.toDouble(),
        cost: l.cost.toDouble(),
        fuelType: l.fuelType,
        station: l.station,
        price: _priceOf(l),
        distance: distanceById[l.id],
      ));
    }
  }
  return samples;
}

double? _efficiencyOf(_Refuel s) =>
    s.distance == null || s.liters <= 0 ? null : divide(s.distance!, s.liters);

List<double> _efficiencies(Iterable<_Refuel> samples) => [
  for (final s in samples) ?_efficiencyOf(s),
];

_Refuel? _latestOf(Iterable<_Refuel> samples) {
  _Refuel? latest;
  for (final s in samples) {
    if (latest == null || s.date.compareTo(latest.date) > 0) latest = s;
  }
  return latest;
}

double? _latestEfficiencyOf(Iterable<_Refuel> samples) {
  ({String date, double efficiency})? latest;
  for (final s in samples) {
    final e = _efficiencyOf(s);
    if (e == null) continue;
    if (latest == null || s.date.compareTo(latest.date) > 0) {
      latest = (date: s.date, efficiency: e);
    }
  }
  return latest?.efficiency;
}

/// Fill order: by date, ties by vehicle.
List<_Refuel> _inFillOrder(List<_Refuel> samples) =>
    stableSorted(samples, (a, b) {
      final c = a.date.compareTo(b.date);
      return c != 0 ? c : a.vehicleId - b.vehicleId;
    });

Map<String, double> _totalsBy(
  List<_Refuel> samples,
  String? Function(_Refuel) label,
  double Function(_Refuel) value,
) {
  final totals = <String, double>{};
  for (final s in samples) {
    final key = label(s);
    if (key == null || key.trim().isEmpty) continue;
    totals[key] = (totals[key] ?? 0) + value(s);
  }
  return totals;
}

/// Largest first, ties by label.
List<Slice> _sortedTotals(Map<String, double> totals) => stableSorted(
  [for (final e in totals.entries) (label: e.key, value: e.value)],
  (a, b) {
    final c = b.value.compareTo(a.value);
    return c != 0 ? c : a.label.compareTo(b.label);
  },
);

double? _projectedMonthCost(ReportDataset dataset) {
  final bounds = dataset.bounds;
  if (bounds == null) return null;
  final current = monthKey(bounds.to.substring(0, 10));
  final monthly = <String, double>{};
  for (final l in dataset.fuelLogs) {
    final key = monthKey(l.date);
    monthly[key] = (monthly[key] ?? 0) + l.cost;
  }
  return mean([
    for (final e in monthly.entries)
      if (e.key.compareTo(current) < 0 && e.value > 0) e.value,
  ]);
}

// ----------------------------------------------------------------- charging

typedef _Charge = ({
  int vehicleId,
  String date,
  double kwh,
  double cost,
  double? distance,
  double? rate,
  ChargingLocation? location,
});

double? _chargeRateOf(FuelLog l) {
  final r = l.chargingCostPerKwh;
  if (r != null && r > 0) return r.toDouble();
  final kwh = l.chargingKwh;
  if (l.cost > 0 && kwh != null && kwh > 0) return divide(l.cost, kwh);
  return null;
}

/// Forward odometer gaps keyed by the fuel log that closes them.
Map<int, double> _distancesByLogId(ReportDataset dataset) {
  final distances = <int, double>{};
  for (final logs in _perVehicle(dataset.fuelLogs).values) {
    final readings = [
      for (final l in _ordered(logs))
        if (l.odometer != null) l,
    ];
    final gaps = consecutiveDistances([for (final l in readings) l.odometer!]);
    var next = 0;
    num? previous;
    for (final l in readings) {
      if (previous != null && l.odometer! > previous && next < gaps.length) {
        distances[l.id] = gaps[next++];
      }
      previous = l.odometer;
    }
  }
  return distances;
}

List<_Charge> _chargeSamples(ReportDataset dataset) {
  final distances = _distancesByLogId(dataset);
  return [
    for (final l in dataset.fuelLogs)
      if (l.fuelType == 'Electric' &&
          l.chargingKwh != null &&
          l.chargingKwh! > 0)
        (
          vehicleId: l.vehicleId,
          date: l.date,
          kwh: l.chargingKwh!.toDouble(),
          cost: l.cost.toDouble(),
          distance: distances[l.id],
          rate: _chargeRateOf(l),
          location: l.chargingLocation,
        ),
  ];
}

double? _chargingEfficiencyOf(_Charge s) =>
    s.distance == null ? null : divide(s.distance!, s.kwh);

List<double> _rates(Iterable<_Charge> samples) => [
  for (final s in samples) ?s.rate,
];

List<LinePoint> _chargingEfficiencyPoints(List<_Charge> samples) {
  final ordered = stableSorted(samples, (a, b) {
    final c = a.date.compareTo(b.date);
    return c != 0 ? c : a.vehicleId - b.vehicleId;
  });
  return [
    for (final s in ordered)
      if (s.distance != null)
        if (_chargingEfficiencyOf(s) case final e?) (x: s.distance!, y: e),
  ];
}

typedef _Battery = ({double odometer, double capacityKwh});

List<_Battery> _batteryReadings(ReportDataset dataset) {
  final logs = [
    for (final l in dataset.fuelLogs)
      if (l.batteryCapacityKwh != null &&
          l.batteryCapacityKwh! > 0 &&
          l.odometer != null)
        l,
  ];
  return [
    for (final l in stableSorted(logs, (a, b) {
      final o = a.odometer!.compareTo(b.odometer!);
      if (o != 0) return o;
      final d = a.date.compareTo(b.date);
      return d != 0 ? d : a.id - b.id;
    }))
      (
        odometer: l.odometer!.toDouble(),
        capacityKwh: l.batteryCapacityKwh!.toDouble(),
      ),
  ];
}

double? _batteryLossOf(List<_Battery> readings) {
  if (readings.length < 2) return null;
  final baseline = readings.first.capacityKwh;
  if (baseline <= 0) return null;
  return math.max(0, (baseline - readings.last.capacityKwh) / baseline);
}

// -------------------------------------------------------------------- hours

typedef _Hour = ({int vehicleId, String date, double hours, double cost});

List<_Hour> _hourSamples(ReportDataset dataset, List<int> vehicleIds) {
  final scoped = vehicleIds.toSet();
  return stableSorted(
    <_Hour>[
      for (final l in dataset.fuelLogs)
        if (scoped.contains(l.vehicleId) && l.odometer != null)
          (
            vehicleId: l.vehicleId,
            date: l.date,
            hours: l.odometer!.toDouble(),
            cost: l.cost.toDouble(),
          ),
      for (final r in dataset.services)
        if (scoped.contains(r.vehicleId) && r.odometer != null)
          (
            vehicleId: r.vehicleId,
            date: r.date,
            hours: r.odometer!.toDouble(),
            cost: r.totalCost.toDouble(),
          ),
    ],
    (a, b) {
      final c = a.date.compareTo(b.date);
      return c != 0 ? c : a.vehicleId - b.vehicleId;
    },
  );
}

double _trackedHoursOf(List<_Hour> samples) {
  final perVehicle = <int, List<_Hour>>{};
  for (final s in samples) {
    (perVehicle[s.vehicleId] ??= []).add(s);
  }
  var tracked = 0.0;
  for (final readings in perVehicle.values) {
    final ordered = stableSorted(readings, (a, b) {
      final c = a.date.compareTo(b.date);
      return c != 0 ? c : a.hours.compareTo(b.hours);
    });
    tracked += math.max(0, ordered.last.hours - ordered.first.hours);
  }
  return tracked;
}

List<LinePoint> _hourlyCostPoints(List<_Hour> samples) {
  final points = <LinePoint>[];
  _Hour? previous;
  for (final s in samples) {
    if (previous != null && s.hours > previous.hours && previous.cost > 0) {
      if (divide(s.cost, s.hours - previous.hours) case final rate?) {
        points.add((x: s.hours, y: rate));
      }
    }
    previous = s;
  }
  return points;
}

// ------------------------------------------------------------------ builder

ReportResult buildRefuelingReport(ReportDataset dataset) {
  final samples = _refuelSamples(dataset);
  final priced = [for (final s in samples) ?s.price];
  final groups = unitGroups(dataset);
  final single = !dataset.scope.isAll;
  List<_Refuel> samplesFor(List<int> ids) => [
    for (final s in samples)
      if (ids.contains(s.vehicleId)) s,
  ];
  ({double? value, List<UnitBreakdown>? byUnit}) perUnit(
    double? Function(OdometerUnit unit, List<int> ids) calculate,
  ) => breakdown(groups, calculate, singleUnit: single);

  final avgEfficiency = perUnit(
    (_, ids) => mean(_efficiencies(samplesFor(ids))),
  );
  final bestEfficiency = perUnit(
    (_, ids) => _extreme(_efficiencies(samplesFor(ids)), math.max),
  );
  final worstEfficiency = perUnit(
    (_, ids) => _extreme(_efficiencies(samplesFor(ids)), math.min),
  );
  final avgDistance = perUnit(
    (_, ids) => mean([for (final s in samplesFor(ids)) ?s.distance]),
  );
  final remainingRange = perUnit((_, ids) {
    final scoped = samplesFor(ids);
    final efficiency = _latestEfficiencyOf(scoped);
    final volume = _latestOf(scoped)?.liters;
    if (efficiency == null || volume == null || volume <= 0) return null;
    return efficiency * volume;
  });

  final datesByVehicle = <int, List<String>>{};
  for (final s in samples) {
    (datesByVehicle[s.vehicleId] ??= []).add(s.date);
  }
  final dayGaps = <int>[];
  for (final dates in datesByVehicle.values) {
    final ordered = [...dates]..sort();
    for (var i = 1; i < ordered.length; i++) {
      final gap = daysBetween(ordered[i - 1], ordered[i]);
      if (gap != null && gap > 0) dayGaps.add(gap);
    }
  }

  final charges = _chargeSamples(dataset);
  final avgChargingEfficiency = perUnit(
    (_, ids) => mean([
      for (final s in charges)
        if (ids.contains(s.vehicleId)) ?_chargingEfficiencyOf(s),
    ]),
  );
  final rated = [
    for (final s in charges)
      if (s.rate != null) s,
  ];
  final home = [
    for (final s in rated)
      if (s.location == ChargingLocation.home) s,
  ];
  final public = [
    for (final s in rated)
      if (s.location == ChargingLocation.public) s,
  ];
  final battery = _batteryReadings(dataset);

  List<_Hour> hoursFor(OdometerUnit unit, List<int> ids) =>
      unit == OdometerUnit.hours ? _hourSamples(dataset, ids) : const [];
  final hoursTracked = perUnit((unit, ids) {
    final tracked = _trackedHoursOf(hoursFor(unit, ids));
    return tracked > 0 ? tracked : null;
  });
  final costPerHour = perUnit((unit, ids) {
    final hs = hoursFor(unit, ids);
    final tracked = _trackedHoursOf(hs);
    return tracked <= 0
        ? null
        : divide(sum([for (final h in hs) h.cost]), tracked);
  });
  final incomePerHour = perUnit((unit, ids) {
    final tracked = _trackedHoursOf(hoursFor(unit, ids));
    if (tracked <= 0) return null;
    final earnings = _totalOrNull([
      for (final i in dataset.incomes)
        if (ids.contains(i.vehicleId)) i.amount,
    ]);
    return earnings == null ? null : divide(earnings, tracked);
  });
  final hoursVehicleIds = [
    for (final g in groups)
      if (g.unit == OdometerUnit.hours) ...g.vehicleIds,
  ];

  ({double? value, List<UnitBreakdown>? byUnit}) electric(String pick) =>
      breakdown(groups, (unit, ids) {
        if (unit == OdometerUnit.hours) return null;
        final summary = dashboardEfficiency([
          for (final l in dataset.fuelLogs)
            if (ids.contains(l.vehicleId) &&
                (l.chargingKwh != null || l.fuelType == 'Electric'))
              l,
        ], unit: unit.name);
        final values = [for (final s in summary.samples) 100 / s.value];
        return switch (pick) {
          'latest' =>
            summary.latest == null ? null : 100 / summary.latest!.value,
          'best' => _extreme(values, math.min),
          'worst' => _extreme(values, math.max),
          _ => summary.average == null ? null : 100 / summary.average!,
        };
      }, singleUnit: false);

  ReportWidget split(
    String key,
    MetricKind kind,
    ({double? value, List<UnitBreakdown>? byUnit}) b,
  ) => ReportWidget(key: key, kind: kind, value: b.value, byUnit: b.byUnit);
  ReportWidget plain(String key, MetricKind kind, double? value) =>
      ReportWidget(key: key, kind: kind, value: value);

  final buckets = monthBuckets(dataset.bounds, [
    for (final s in samples) s.date,
  ]);
  final monthlyCost = <String, double>{};
  final monthlyVolume = <String, double>{};
  for (final s in samples) {
    final key = monthKey(s.date);
    monthlyCost[key] = (monthlyCost[key] ?? 0) + s.cost;
    monthlyVolume[key] = (monthlyVolume[key] ?? 0) + s.liters;
  }
  List<BarPoint> monthly(Map<String, double> m) => [
    for (final key in buckets) (label: key, value: m[key] ?? 0),
  ];
  final fill = _inFillOrder(samples);
  final pricePoints = <LinePoint>[];
  for (final s in fill) {
    if (s.price case final p?) {
      pricePoints.add((x: pricePoints.length.toDouble(), y: p));
    }
  }
  final efficiencyPoints = <LinePoint>[];
  for (final s in fill) {
    if (_efficiencyOf(s) case final e?) {
      efficiencyPoints.add((x: efficiencyPoints.length.toDouble(), y: e));
    }
  }

  return ReportResult(
    widgets: [
      split(
        'avgElectricConsumption',
        MetricKind.electricConsumption,
        electric('average'),
      ),
      split(
        'lastElectricConsumption',
        MetricKind.electricConsumption,
        electric('latest'),
      ),
      split(
        'bestElectricConsumption',
        MetricKind.electricConsumption,
        electric('best'),
      ),
      split(
        'worstElectricConsumption',
        MetricKind.electricConsumption,
        electric('worst'),
      ),
      plain(
        'fuelCostTotal',
        MetricKind.money,
        _totalOrNull([for (final s in samples) s.cost]),
      ),
      plain(
        'fuelVolumeTotal',
        MetricKind.volume,
        _totalOrNull([for (final s in samples) s.liters]),
      ),
      plain(
        'refuelCount',
        MetricKind.count,
        samples.isEmpty ? null : samples.length.toDouble(),
      ),
      plain('avgFuelPrice', MetricKind.pricePerVolume, mean(priced)),
      plain(
        'lowestFuelPrice',
        MetricKind.pricePerVolume,
        _extreme(priced, math.min),
      ),
      plain(
        'highestFuelPrice',
        MetricKind.pricePerVolume,
        _extreme(priced, math.max),
      ),
      split('avgEfficiency', MetricKind.efficiency, avgEfficiency),
      split('bestEfficiency', MetricKind.efficiency, bestEfficiency),
      split('worstEfficiency', MetricKind.efficiency, worstEfficiency),
      split('avgDistanceBetweenRefuels', MetricKind.distance, avgDistance),
      plain('avgDaysBetweenRefuels', MetricKind.days, mean(dayGaps)),
      split('estimatedRemainingRange', MetricKind.distance, remainingRange),
      plain(
        'monthlyFuelProjection',
        MetricKind.money,
        _projectedMonthCost(dataset),
      ),
      split('avgChargingEfficiency', MetricKind.count, avgChargingEfficiency),
      plain('chargingCostPerKwh', MetricKind.money, mean(_rates(charges))),
      plain(
        'totalEnergyKwh',
        MetricKind.volume,
        _totalOrNull([for (final s in charges) s.kwh]),
      ),
      plain('homeChargingRate', MetricKind.money, mean(_rates(home))),
      plain('publicChargingRate', MetricKind.money, mean(_rates(public))),
      plain(
        'homeChargingSpend',
        MetricKind.money,
        _totalOrNull([for (final s in home) s.cost]),
      ),
      plain(
        'publicChargingSpend',
        MetricKind.money,
        _totalOrNull([for (final s in public) s.cost]),
      ),
      plain(
        'batteryBaselineKwh',
        MetricKind.volume,
        battery.firstOrNull?.capacityKwh,
      ),
      plain(
        'batteryLatestKwh',
        MetricKind.volume,
        battery.lastOrNull?.capacityKwh,
      ),
      plain('batteryLossPercent', MetricKind.count, _batteryLossOf(battery)),
      split('hoursTracked', MetricKind.distance, hoursTracked),
      split('costPerHour', MetricKind.pricePerDistance, costPerHour),
      split('incomePerHour', MetricKind.pricePerDistance, incomePerHour),
    ],
    charts: [
      BarChartSpec('monthlyFuelCost', [
        ChartSeries(
          nameKey: 'reports.series.fuelCost',
          points: monthly(monthlyCost),
        ),
      ]),
      BarChartSpec('monthlyFuelVolume', [
        ChartSeries(
          nameKey: 'reports.series.fuelVolume',
          points: monthly(monthlyVolume),
        ),
      ]),
      LineChartSpec('fuelPriceTrend', pricePoints),
      DonutChartSpec(
        'gasStationUsage',
        _sortedTotals(_totalsBy(samples, (s) => s.station, (s) => s.cost)),
      ),
      DonutChartSpec(
        'fuelTypeDistribution',
        _sortedTotals(_totalsBy(samples, (s) => s.fuelType, (s) => s.liters)),
      ),
      LineChartSpec('fuelEfficiencyTrend', efficiencyPoints),
      LineChartSpec(
        'chargingEfficiencyTrend',
        _chargingEfficiencyPoints(charges),
      ),
      LineChartSpec('batteryHealthTrend', [
        for (final b in battery) (x: b.odometer, y: b.capacityKwh),
      ]),
      LineChartSpec(
        'hourlyCostTrend',
        _hourlyCostPoints(_hourSamples(dataset, hoursVehicleIds)),
      ),
    ],
  );
}
