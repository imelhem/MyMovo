import { act, renderHook, waitFor } from '@testing-library/react-native';
import type { CustomerInfo, PurchasesPackage } from 'react-native-purchases';
import { PurchasesProvider } from '@/purchases/provider';
import { usePurchases } from '@/purchases/context';
const mockInfo = (active = false) =>
  ({
    entitlements: {
      active: active ? { pro: { isActive: true, expirationDate: null } } : {},
    },
  }) as CustomerInfo;
const mockGetInfo = jest.fn();
const mockGetOfferings = jest.fn();
const mockPurchase = jest.fn();
const mockRestore = jest.fn();
const mockConfigure = jest.fn();
jest.mock('react-native-purchases', () => ({
  __esModule: true,
  default: {
    isConfigured: async () => false,
    configure: (...args: unknown[]) => mockConfigure(...args),
    getCustomerInfo: () => mockGetInfo(),
    getOfferings: () => mockGetOfferings(),
    purchasePackage: (...args: unknown[]) => mockPurchase(...args),
    restorePurchases: () => mockRestore(),
    addCustomerInfoUpdateListener: jest.fn(),
    removeCustomerInfoUpdateListener: jest.fn(),
  },
}));
jest.mock('react-native/Libraries/Utilities/Platform', () => ({
  __esModule: true,
  default: {
    OS: 'android',
    select: (x: Record<string, unknown>) => x.android ?? x.default,
  },
}));
beforeEach(() => {
  mockGetInfo.mockResolvedValue(mockInfo());
  mockGetOfferings.mockResolvedValue({
    all: { default: { availablePackages: [] } },
  });
});
it('updates Pro immediately after purchase and restore, while cancellation is quiet', async () => {
  const { result } = renderHook(usePurchases, { wrapper: PurchasesProvider });
  await waitFor(() => expect(result.current.ready).toBe(true));
  expect(result.current.hasPro).toBe(false);
  const pack = { identifier: '$rc_monthly' } as PurchasesPackage;
  mockPurchase.mockRejectedValueOnce({ userCancelled: true });
  await act(async () => {
    expect(await result.current.purchase(pack)).toBe(false);
  });
  expect(result.current.hasPro).toBe(false);
  mockPurchase.mockResolvedValueOnce({ customerInfo: mockInfo(true) });
  await act(async () => {
    expect(await result.current.purchase(pack)).toBe(true);
  });
  expect(result.current.hasPro).toBe(true);
  mockRestore.mockResolvedValueOnce(mockInfo());
  await act(async () => {
    expect(await result.current.restore()).toBe(false);
  });
  expect(result.current.hasPro).toBe(false);
});
it('keeps customer access when the store catalogue is temporarily unavailable', async () => {
  mockGetInfo.mockResolvedValue(mockInfo(true));
  mockGetOfferings.mockRejectedValueOnce(new Error('offline'));
  const { result } = renderHook(usePurchases, { wrapper: PurchasesProvider });
  await waitFor(() => expect(result.current.ready).toBe(true));
  expect(result.current.hasPro).toBe(true);
  expect(result.current.packages).toEqual([]);
});
