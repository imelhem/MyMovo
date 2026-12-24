// Port of legacy-rn/src/lib/garage-selection.ts: a one-shot return channel
// from the Garage list to the picker that opened it, so no route
// replacement or form remount is needed.
import '../data/vehicles/vehicles.dart' show Vehicle;

var _nextId = 0;
final _requests = <String, void Function(Vehicle)>{};

String registerGarageSelection(void Function(Vehicle vehicle) onSelect) {
  final id = '${++_nextId}';
  _requests[id] = onSelect;
  return id;
}

void cancelGarageSelection(String? id) {
  if (id != null) _requests.remove(id);
}

/// Hands [vehicle] to the request [id] once; false when there is none.
bool resolveGarageSelection(String? id, Vehicle vehicle) {
  if (id == null || id.isEmpty) return false;
  final callback = _requests.remove(id);
  if (callback == null) return false;
  callback(vehicle);
  return true;
}
