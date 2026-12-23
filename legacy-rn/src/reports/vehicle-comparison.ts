import { buildGeneralReport } from './general';
import type { ChartSpec, ReportDataset } from './types';

/** Compare each vehicle using the same period and calculations as its individual report. */
export function buildVehicleComparison(dataset: ReportDataset): ChartSpec[] {
  if (dataset.scope.kind !== 'all') return [];
  const rows = dataset.vehicles.map((vehicle) => {
    const belongs = (row: { vehicleId: number }) =>
      row.vehicleId === vehicle.id;
    const report = buildGeneralReport({
      ...dataset,
      scope: { kind: 'vehicle', id: vehicle.id },
      fuelLogs: dataset.fuelLogs.filter(belongs),
      expenses: dataset.expenses.filter(belongs),
      services: dataset.services.filter(belongs),
      incomes: dataset.incomes.filter(belongs),
      routes: dataset.routes.filter(belongs),
      readings: dataset.readings.filter(belongs),
    });
    const metric = (key: string) =>
      report.widgets.find((widget) => widget.key === key)?.value ?? null;
    return {
      label: `${vehicle.name} (#${vehicle.id})`,
      unit: vehicle.odometerUnit,
      cost: metric('costTotal'),
      income: metric('incomeTotal'),
      distance: metric('distanceTotal'),
    };
  });
  const money = rows.filter((row) => row.cost != null || row.income != null);
  const charts: ChartSpec[] = money.length
    ? [
        {
          key: 'vehicleMoneyComparison',
          kind: 'bar',
          series: [
            {
              nameKey: 'reports.comparison.cost',
              points: money.map((row) => ({
                label: row.label,
                value: row.cost ?? 0,
              })),
            },
            {
              nameKey: 'reports.comparison.income',
              points: money.map((row) => ({
                label: row.label,
                value: row.income ?? 0,
              })),
            },
          ],
        },
      ]
    : [];
  for (const unit of ['km', 'mi', 'hours']) {
    const group = rows.filter(
      (row) => (row.unit ?? 'km') === unit && row.distance != null,
    );
    if (group.length)
      charts.push({
        key: `vehicleDistanceComparison_${unit}`,
        kind: 'bar',
        series: [
          {
            nameKey: `reports.comparison.${unit}`,
            points: group.map((row) => ({
              label: row.label,
              value: row.distance!,
            })),
          },
        ],
      });
  }
  return charts;
}
