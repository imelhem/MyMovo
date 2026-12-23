import { createContext, useContext } from 'react';

export type AdsState = {
  ready: boolean;
  privacyOptionsRequired: boolean;
  start: () => Promise<void>;
  showPrivacyOptions: () => Promise<void>;
};
export const disabledAds: AdsState = {
  ready: false,
  privacyOptionsRequired: false,
  start: async () => {},
  showPrivacyOptions: async () => {},
};
export const AdsContext = createContext<AdsState>(disabledAds);
export const useAds = () => useContext(AdsContext);
