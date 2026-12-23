import Constants from 'expo-constants';
import { useCallback, useRef, useState, type ReactNode } from 'react';
import { AdsContext } from './context';
import { getAdsSdk } from './sdk.android';

export function AdsProvider({ children }: { children: ReactNode }) {
  const [ready, setReady] = useState(false);
  const [privacyOptionsRequired, setPrivacyRequired] = useState(false);
  const inFlight = useRef<Promise<void> | null>(null);
  const initialized = useRef(false);

  const start = useCallback(() => {
    if (Constants.executionEnvironment === 'storeClient')
      return Promise.resolve();
    if (inFlight.current) return inFlight.current;
    inFlight.current = (async () => {
      try {
        const { AdsConsent, default: mobileAds } = getAdsSdk();
        // Fail closed if consent cannot be refreshed. Never infer permission locally.
        const info = await AdsConsent.gatherConsent();
        setPrivacyRequired(info.privacyOptionsRequirementStatus === 'REQUIRED');
        if (!info.canRequestAds) {
          setReady(false);
          return;
        }
        if (!initialized.current) {
          await mobileAds().initialize();
          initialized.current = true;
        }
        setReady(true);
      } catch {
        setReady(false);
        inFlight.current = null;
      }
    })();
    return inFlight.current;
  }, []);

  const showPrivacyOptions = useCallback(async () => {
    setReady(false);
    try {
      const { AdsConsent, default: mobileAds } = getAdsSdk();
      await AdsConsent.showPrivacyOptionsForm();
      const info = await AdsConsent.getConsentInfo();
      setPrivacyRequired(info.privacyOptionsRequirementStatus === 'REQUIRED');
      if (info.canRequestAds && !initialized.current) {
        await mobileAds().initialize();
        initialized.current = true;
      }
      setReady(info.canRequestAds);
    } catch {
      // Keep ads hidden if choices could not be read after a consent change.
    }
  }, []);

  return (
    <AdsContext.Provider
      value={{ ready, privacyOptionsRequired, start, showPrivacyOptions }}
    >
      {children}
    </AdsContext.Provider>
  );
}
