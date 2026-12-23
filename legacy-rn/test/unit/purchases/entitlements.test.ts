import type { CustomerInfo } from 'react-native-purchases';
import { canAddVehicle, hasActivePro } from '@/purchases/context';
function customer(
  isActive: boolean,
  expirationDate: string | null,
): CustomerInfo {
  return {
    entitlements: { active: { pro: { isActive, expirationDate } } },
  } as unknown as CustomerInfo;
}
describe('Pro access', () => {
  test('free users can add their first vehicle or machine only', () => {
    expect(canAddVehicle(0, false)).toBe(true);
    expect(canAddVehicle(1, false)).toBe(false);
    expect(canAddVehicle(3, false)).toBe(false);
    expect(canAddVehicle(50, true)).toBe(true);
  });
  test('requires the active pro entitlement', () => {
    expect(hasActivePro(null)).toBe(false);
    expect(hasActivePro({ entitlements: { active: {} } } as CustomerInfo)).toBe(
      false,
    );
    expect(hasActivePro(customer(false, null))).toBe(false);
    expect(hasActivePro(customer(true, null))).toBe(true);
  });
  test('a cached subscription cannot grant access beyond its expiration', () => {
    const expiry = '2026-11-10T12:00:00Z';
    expect(hasActivePro(customer(true, expiry), Date.parse(expiry) - 1)).toBe(
      true,
    );
    expect(hasActivePro(customer(true, expiry), Date.parse(expiry))).toBe(
      false,
    );
    expect(hasActivePro(customer(true, 'invalid'))).toBe(false);
  });
});
