// Ports legacy-rn/test/unit/purchases/entitlements.test.ts.
import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/core/platform/purchases/context.dart';

StoreCustomer customer(bool isActive, String? expirationDate) => StoreCustomer(
  pro: ProEntitlement(isActive: isActive, expirationDate: expirationDate),
);

void main() {
  test('free users can add their first vehicle or machine only', () {
    expect(canAddVehicle(0, false), isTrue);
    expect(canAddVehicle(1, false), isFalse);
    expect(canAddVehicle(3, false), isFalse);
    expect(canAddVehicle(50, true), isTrue);
  });

  test('requires the active pro entitlement', () {
    expect(hasActivePro(null), isFalse);
    expect(hasActivePro(const StoreCustomer()), isFalse);
    expect(hasActivePro(customer(false, null)), isFalse);
    expect(hasActivePro(customer(true, null)), isTrue);
  });

  test('a cached subscription cannot grant access beyond its expiration', () {
    const expiry = '2026-11-10T12:00:00Z';
    final at = DateTime.parse(expiry);
    expect(
      hasActivePro(
        customer(true, expiry),
        at.subtract(const Duration(milliseconds: 1)),
      ),
      isTrue,
    );
    expect(hasActivePro(customer(true, expiry), at), isFalse);
    expect(hasActivePro(customer(true, 'invalid')), isFalse);
  });
}
