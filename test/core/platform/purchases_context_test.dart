import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/core/platform/purchases/context.dart';

void main() {
  test('canAddVehicle: free tier holds one vehicle, Pro is unlimited', () {
    expect(canAddVehicle(0, false), isTrue);
    expect(canAddVehicle(1, false), isFalse);
    expect(canAddVehicle(5, true), isTrue);
  });
}
