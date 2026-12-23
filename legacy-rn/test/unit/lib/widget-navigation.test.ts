/* global it, expect */
import {
  widgetReturnPath,
  widgetActions,
  validatedWidgetReturnPath,
} from '@/lib/widget-navigation';
it.each(widgetActions)(
  'keeps the chosen car and %s action across unlock',
  (action) => {
    const route = widgetReturnPath('6', action);
    expect(route).toBe(`/widget?vehicleId=6&action=${action}`);
    expect(validatedWidgetReturnPath(route)).toBe(route);
  },
);
it.each(['0', '-1', '1.5', 'NaN', '1e3', '2147483648', undefined, ['6']])(
  'rejects invalid car id %j',
  (id) => {
    expect(widgetReturnPath(id, 'fuel')).toBeNull();
  },
);
it.each([
  'https://example.com',
  '/settings',
  '/widget?vehicleId=6&action=delete',
  '/widget?vehicleId=6&action=open&redirect=/settings',
  undefined,
])('rejects uncontrolled return target %j', (value) => {
  expect(validatedWidgetReturnPath(value)).toBeNull();
});
