export const widgetActions = [
  'open',
  'fuel',
  'expense',
  'service',
  'route',
  'income',
  'checklist',
  'reminder',
  'reminders',
] as const;
/** Closed set of destinations: widget links can never bypass App Lock or redirect externally. */
export function widgetReturnPath(
  vehicleId: unknown,
  action: unknown,
): string | null {
  if (typeof vehicleId !== 'string' || !/^[1-9]\d*$/.test(vehicleId))
    return null;
  const id = Number(vehicleId);
  if (
    !Number.isSafeInteger(id) ||
    id > 2147483647 ||
    typeof action !== 'string' ||
    !(widgetActions as readonly string[]).includes(action)
  )
    return null;
  return `/widget?vehicleId=${id}&action=${action}`;
}
export function validatedWidgetReturnPath(path: unknown): string | null {
  if (typeof path !== 'string') return null;
  const match = /^\/widget\?vehicleId=([1-9]\d*)&action=([a-z]+)$/.exec(path);
  return match ? widgetReturnPath(match[1], match[2]) : null;
}
