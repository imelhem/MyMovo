// Port of legacy-rn/src/lib/widget-navigation.ts.
const widgetActions = [
  'open',
  'fuel',
  'expense',
  'service',
  'route',
  'income',
  'checklist',
  'reminder',
  'reminders',
];

final _id = RegExp(r'^[1-9]\d*$');
final _path = RegExp(r'^/widget\?vehicleId=([1-9]\d*)&action=([a-z]+)$');

/// Closed set of destinations: widget links can never bypass App Lock or
/// redirect externally.
String? widgetReturnPath(Object? vehicleId, Object? action) {
  if (vehicleId is! String || !_id.hasMatch(vehicleId)) return null;
  final id = int.tryParse(vehicleId);
  if (id == null ||
      id > 2147483647 ||
      action is! String ||
      !widgetActions.contains(action)) {
    return null;
  }
  return '/widget?vehicleId=$id&action=$action';
}

String? validatedWidgetReturnPath(Object? path) {
  if (path is! String) return null;
  final match = _path.firstMatch(path);
  return match == null ? null : widgetReturnPath(match[1], match[2]);
}
