import type { FuelLog } from '@/db/fuelLogs';

export type EfficiencySample = {
  id: number;
  electric: boolean;
  quantity: number;
  distance: number;
  value: number;
};

/** Estimated consumption between meter readings. Never mix vehicles or energy types. */
export function dashboardEfficiency(
  logs: FuelLog[],
  unit = 'km',
  fullTankFuel = false,
) {
  const samples: EfficiencySample[] = [];
  const states = new Map<string, { meter: number | null; pending: number }>();
  const sorted = [...logs].sort(
    (a, b) =>
      a.date.localeCompare(b.date) ||
      (a.time ?? '00:00').localeCompare(b.time ?? '00:00') ||
      a.id - b.id,
  );
  for (const log of sorted) {
    const electric = log.chargingKwh != null || log.fuelType === 'Electric';
    const quantity = electric ? log.chargingKwh : log.liters;
    const key = `${log.vehicleId}:${electric ? 'electric' : (log.fuelType ?? 'fuel')}`;
    const state = states.get(key) ?? { meter: null, pending: 0 };
    states.set(key, state);
    const meter = log.odometer;
    // An unknown quantity breaks coverage; do not skip it and undercount energy.
    if (quantity == null || !Number.isFinite(quantity) || quantity <= 0) {
      state.meter = null;
      state.pending = 0;
      continue;
    }
    if (state.meter != null) state.pending += quantity;
    if (meter == null || !Number.isFinite(meter) || meter < 0) continue;
    if (fullTankFuel && !electric && !log.fullTank) continue;
    if (state.meter != null && meter > state.meter && unit !== 'hours') {
      const distance = meter - state.meter;
      samples.push({
        id: log.id,
        electric,
        quantity: state.pending,
        distance,
        value: electric
          ? distance / state.pending
          : (state.pending * 100) / (distance * (unit === 'mi' ? 1.609344 : 1)),
      });
    }
    state.meter = meter;
    state.pending = 0;
  }
  const latest = samples.at(-1) ?? null;
  const comparable = samples.filter((s) => s.electric === latest?.electric);
  const quantity = comparable.reduce((sum, s) => sum + s.quantity, 0);
  const distance = comparable.reduce((sum, s) => sum + s.distance, 0);
  const average =
    quantity > 0 && distance > 0
      ? latest?.electric
        ? distance / quantity
        : (quantity * 100) / (distance * (unit === 'mi' ? 1.609344 : 1))
      : null;
  return { samples, latest, average };
}
