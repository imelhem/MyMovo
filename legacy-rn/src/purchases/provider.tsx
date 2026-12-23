import Constants from 'expo-constants';
import { useCallback, useEffect, useState, type ReactNode } from 'react';
import { AppState, Platform } from 'react-native';
import type { CustomerInfo, PurchasesPackage } from 'react-native-purchases';
import { hasActivePro, PurchasesContext } from './context';

// RevenueCat public Android SDK key; no Google service credentials belong in the app.
const ANDROID_API_KEY = 'goog_DhsnYtpGHoylezNqvUVHTkbfNXm';
const supported =
  Platform.OS === 'android' && Constants.executionEnvironment !== 'storeClient';
function sdk(): typeof import('react-native-purchases').default {
  // eslint-disable-next-line @typescript-eslint/no-require-imports
  return require('react-native-purchases').default;
}
let configured: Promise<void> | undefined;
function configure() {
  return (configured ??= sdk()
    .isConfigured()
    .then((done) => {
      if (!done) sdk().configure({ apiKey: ANDROID_API_KEY });
    })
    .catch((error) => {
      configured = undefined;
      throw error;
    }));
}
export function PurchasesProvider({ children }: { children: ReactNode }) {
  const [ready, setReady] = useState(!supported);
  const [info, setInfo] = useState<CustomerInfo | null>(null);
  const [packages, setPackages] = useState<PurchasesPackage[]>([]);
  const [now, setNow] = useState(() => Date.now());
  const refresh = useCallback(async () => {
    if (!supported) return;
    try {
      await configure();
      // Customer status is independent of the store catalogue being available.
      setInfo(await sdk().getCustomerInfo());
      setNow(Date.now());
      const offerings = await sdk().getOfferings();
      setPackages(offerings.all.default?.availablePackages ?? []);
    } finally {
      setReady(true);
    }
  }, []);
  useEffect(() => {
    if (!supported) return;
    const update = (customer: CustomerInfo) => {
      setInfo(customer);
      setNow(Date.now());
    };
    sdk().addCustomerInfoUpdateListener(update);
    void refresh().catch(() => {});
    const subscription = AppState.addEventListener('change', (state) => {
      if (state === 'active') void refresh().catch(() => {});
    });
    const timer = setInterval(() => {
      setNow(Date.now());
      if (AppState.currentState === 'active') void refresh().catch(() => {});
    }, 60000);
    return () => {
      sdk().removeCustomerInfoUpdateListener(update);
      subscription.remove();
      clearInterval(timer);
    };
  }, [refresh]);
  const purchase = useCallback(async (pack: PurchasesPackage) => {
    await configure();
    try {
      const result = await sdk().purchasePackage(pack);
      setInfo(result.customerInfo);
      setNow(Date.now());
      return hasActivePro(result.customerInfo);
    } catch (error) {
      if ((error as { userCancelled?: boolean }).userCancelled) return false;
      throw error;
    }
  }, []);
  const restore = useCallback(async () => {
    await configure();
    const result = await sdk().restorePurchases();
    setInfo(result);
    setNow(Date.now());
    return hasActivePro(result);
  }, []);
  return (
    <PurchasesContext.Provider
      value={{
        supported,
        ready,
        hasPro: hasActivePro(info, now),
        packages,
        refresh,
        purchase,
        restore,
      }}
    >
      {children}
    </PurchasesContext.Provider>
  );
}
