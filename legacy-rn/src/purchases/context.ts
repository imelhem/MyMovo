import { createContext, useContext } from 'react';
import type { CustomerInfo, PurchasesPackage } from 'react-native-purchases';

export function hasActivePro(info: CustomerInfo | null, now = Date.now()) {
  const entitlement = info?.entitlements.active.pro;
  if (!entitlement?.isActive) return false;
  return (
    entitlement.expirationDate === null ||
    Date.parse(entitlement.expirationDate) > now
  );
}
export const FREE_VEHICLE_LIMIT = 1;
export function canAddVehicle(count: number, pro: boolean) {
  return pro || count < FREE_VEHICLE_LIMIT;
}
export type PurchasesState = {
  supported: boolean;
  ready: boolean;
  hasPro: boolean;
  packages: PurchasesPackage[];
  refresh: () => Promise<void>;
  purchase: (pack: PurchasesPackage) => Promise<boolean>;
  restore: () => Promise<boolean>;
};
const unavailable = async () => false;
export const PurchasesContext = createContext<PurchasesState>({
  supported: false,
  ready: true,
  hasPro: false,
  packages: [],
  refresh: async () => {},
  purchase: unavailable,
  restore: unavailable,
});
export const usePurchases = () => useContext(PurchasesContext);
