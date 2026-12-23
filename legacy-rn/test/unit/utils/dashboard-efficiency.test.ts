import { expect, it } from '@jest/globals';
import { dashboardEfficiency } from '@/utils/dashboard-efficiency';
import type { FuelLog } from '@/db/fuelLogs';
function log(
  id: number,
  odometer: number | null,
  liters = 40,
  extra: Partial<FuelLog> = {},
): FuelLog {
  return {
    id,
    vehicleId: 1,
    date: '2026-10-01',
    time: `${String(id).padStart(2, '0')}:00`,
    odometer,
    liters,
    fuelType: 'Diesel',
    chargingKwh: null,
    ...extra,
  } as FuelLog;
}
it('requires a positive measured interval rather than just records', () => {
  expect(dashboardEfficiency([log(1, 100)]).latest).toBeNull();
  expect(dashboardEfficiency([log(1, null), log(2, null)]).latest).toBeNull();
  expect(
    dashboardEfficiency([log(1, 100), log(2, 100), log(3, 90)]).latest,
  ).toBeNull();
});
it('orders same-day fills by time, accumulates intermediate fuel, and weights average', () => {
  const result = dashboardEfficiency([
    log(4, 2000, 50),
    log(2, null, 10),
    log(1, 1000),
    log(3, 1500, 30),
  ]);
  expect(result.samples.map((s) => s.value)).toEqual([8, 10]);
  expect(result.average).toBe(9);
  expect(
    dashboardEfficiency([log(1, 0), log(2, 100, 10), log(3, 1000, 45)]).average,
  ).toBe(5.5);
});
it('uses kWh even with zero liters and keeps liquid and electric streams separate', () => {
  const result = dashboardEfficiency([
    log(1, 1000, 0, { chargingKwh: 30 }),
    log(2, 1100, 20),
    log(3, 1200, 0, { chargingKwh: 40 }),
  ]);
  expect(result.latest).toMatchObject({ electric: true, value: 5 });
  expect(result.average).toBe(5);
});
it('never pairs different vehicles and converts mile liquid readings to base km', () => {
  expect(
    dashboardEfficiency([log(1, 100), log(2, 500, 40, { vehicleId: 2 })])
      .latest,
  ).toBeNull();
  expect(
    dashboardEfficiency([log(1, 0), log(2, 100, 10)], 'mi').latest?.value,
  ).toBeCloseTo(10 / 1.609344);
  expect(
    dashboardEfficiency(
      [log(1, 0, 0, { chargingKwh: 10 }), log(2, 100, 0, { chargingKwh: 20 })],
      'mi',
    ).latest?.value,
  ).toBe(5);
  expect(
    dashboardEfficiency([log(1, 0), log(2, 100)], 'hours').latest,
  ).toBeNull();
});
it('breaks coverage at missing energy rather than undercounting', () => {
  expect(
    dashboardEfficiency([log(1, 100), log(2, 200, 0), log(3, 300)]).latest,
  ).toBeNull();
});
it('hybrid fuel uses full-tank boundaries and includes all intermediate partial fills', () => {
  const logs = [
    log(1, 1000, 50, { fullTank: true }),
    log(2, 1200, 10, { fullTank: false }),
    log(3, 1400, 10, { fullTank: false }),
    log(4, 1700, 15, { fullTank: true }),
  ];
  const result = dashboardEfficiency(logs, 'km', true);
  expect(result.samples).toHaveLength(1);
  expect(result.latest?.value).toBe(5);
  expect(result.latest?.quantity).toBe(35);
  expect(dashboardEfficiency(logs.slice(0, 3), 'km', true).latest).toBeNull();
});
it('hybrid full-tank mode ignores initial partials and includes fuel without intermediate mileage', () => {
  const result = dashboardEfficiency(
    [
      log(1, 500, 20),
      log(2, 1000, 40, { fullTank: true }),
      log(3, null, 10),
      log(4, 1500, 30, { fullTank: true }),
    ],
    'km',
    true,
  );
  expect(result.samples).toHaveLength(1);
  expect(result.latest?.value).toBe(8);
});
it('charging estimate remains independent of full-tank flags', () => {
  const result = dashboardEfficiency(
    [
      log(1, 1000, 0, { chargingKwh: 20 }),
      log(2, 1200, 0, { chargingKwh: 40 }),
    ],
    'km',
    true,
  );
  expect(100 / result.latest!.value).toBe(20);
});
