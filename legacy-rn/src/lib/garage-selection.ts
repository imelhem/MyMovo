import type { Vehicle } from '@/db/vehicles';

let nextId = 0;
const requests = new Map<string, (vehicle: Vehicle) => void>();
/** A one-shot return channel: no route replacement or form remount is needed. */
export function registerGarageSelection(onSelect: (vehicle: Vehicle) => void) {
  const id = String(++nextId);
  requests.set(id, onSelect);
  return id;
}
export function cancelGarageSelection(id: string | null) {
  if (id) requests.delete(id);
}
export function resolveGarageSelection(
  id: string | undefined,
  vehicle: Vehicle,
) {
  if (!id) return false;
  const callback = requests.get(id);
  if (!callback) return false;
  requests.delete(id);
  callback(vehicle);
  return true;
}
