// Port of the channel half of
// legacy-rn/test/unit/components/garage-form-return.test.tsx.
import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/core/garage_selection.dart';
import 'package:mymovo/data/vehicles/vehicles.dart';

Vehicle car(int id) => Vehicle(
  id: id,
  name: null,
  make: 'A',
  model: 'B',
  year: null,
  plate: null,
  vehicleType: 'Car',
  fuelType: null,
  isPluginHybrid: false,
  hasAdblue: false,
  photoUri: null,
  odometer: 0,
  odometerUnit: OdometerUnit.km,
  driverId: null,
  isActive: true,
  notes: null,
  createdAt: '',
  updatedAt: '',
);

void main() {
  test('a request resolves once with the picked vehicle', () {
    final picked = <int>[];
    final id = registerGarageSelection((v) => picked.add(v.id));
    expect(resolveGarageSelection(id, car(2)), isTrue);
    expect(picked, [2]);
    expect(resolveGarageSelection(id, car(1)), isFalse);
    expect(picked, [2]);
  });

  test('cancelling a Garage request leaves the original form untouched', () {
    final picked = <int>[];
    final id = registerGarageSelection((v) => picked.add(v.id));
    cancelGarageSelection(id);
    expect(resolveGarageSelection(id, car(2)), isFalse);
    expect(picked, isEmpty);
  });

  test('no picker id resolves nothing', () {
    expect(resolveGarageSelection(null, car(1)), isFalse);
    expect(resolveGarageSelection('', car(1)), isFalse);
  });
}
