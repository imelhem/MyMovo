// Ports legacy-rn/test/unit/lib/widget-navigation.test.ts.
import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/core/widget_navigation.dart';

void main() {
  for (final action in widgetActions) {
    test('keeps the chosen car and $action action across unlock', () {
      final route = widgetReturnPath('6', action);
      expect(route, '/widget?vehicleId=6&action=$action');
      expect(validatedWidgetReturnPath(route), route);
    });
  }
  for (final id in <Object?>[
    '0',
    '-1',
    '1.5',
    'NaN',
    '1e3',
    '2147483648',
    null,
    ['6'],
  ]) {
    test('rejects invalid car id $id', () {
      expect(widgetReturnPath(id, 'fuel'), isNull);
    });
  }
  for (final value in <Object?>[
    'https://example.com',
    '/settings',
    '/widget?vehicleId=6&action=delete',
    '/widget?vehicleId=6&action=open&redirect=/settings',
    null,
  ]) {
    test('rejects uncontrolled return target $value', () {
      expect(validatedWidgetReturnPath(value), isNull);
    });
  }
}
