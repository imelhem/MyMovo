import { expect, it } from '@jest/globals';
import { buildVehicleComparison } from '@/reports/vehicle-comparison';
import type { ReportDataset } from '@/reports/types';
const base: ReportDataset = {
  scope: { kind: 'all' },
  bounds: null,
  vehicles: [
    { id: 1, name: 'Car', odometerUnit: 'km' },
    { id: 2, name: 'Car', odometerUnit: 'mi' },
  ],
  fuelLogs: [],
  expenses: [],
  services: [],
  incomes: [],
  routes: [],
  readings: [],
  drivers: [],
  schedules: [],
};
it('only shows comparisons for all vehicles and omits unrecorded figures', () => {
  expect(buildVehicleComparison(base)).toEqual([]);
  expect(
    buildVehicleComparison({ ...base, scope: { kind: 'vehicle', id: 1 } }),
  ).toEqual([]);
});
it('attributes cost to its vehicle and uses distinct labels for duplicate names', () => {
  const charts = buildVehicleComparison({
    ...base,
    expenses: [
      { vehicleId: 1, amount: 30, date: '2026-10-01' },
      { vehicleId: 2, amount: 70, date: '2026-10-02' },
    ] as ReportDataset['expenses'],
  });
  const chart = charts[0];
  expect(chart.kind).toBe('bar');
  if (chart.kind !== 'bar') throw new Error('Expected bar');
  expect(chart.series[0].points).toEqual([
    { label: 'Car (#1)', value: 30 },
    { label: 'Car (#2)', value: 70 },
  ]);
});
it('compares recorded distances in separate charts for miles and kilometers', () => {
  const charts = buildVehicleComparison({
    ...base,
    fuelLogs: [
      {
        id: 1,
        vehicleId: 1,
        date: '2026-10-01',
        odometer: 100,
        liters: 10,
        cost: 20,
      },
      {
        id: 2,
        vehicleId: 1,
        date: '2026-10-02',
        odometer: 150,
        liters: 10,
        cost: 20,
      },
      {
        id: 3,
        vehicleId: 2,
        date: '2026-10-01',
        odometer: 1000,
        liters: 10,
        cost: 20,
      },
      {
        id: 4,
        vehicleId: 2,
        date: '2026-10-02',
        odometer: 1020,
        liters: 10,
        cost: 20,
      },
    ] as ReportDataset['fuelLogs'],
  });
  const km = charts.find(
    (chart) => chart.key === 'vehicleDistanceComparison_km',
  );
  const mi = charts.find(
    (chart) => chart.key === 'vehicleDistanceComparison_mi',
  );
  expect(km?.kind === 'bar' && km.series[0].points[0].value).toBe(50);
  expect(mi?.kind === 'bar' && mi.series[0].points[0].value).toBe(20);
});
