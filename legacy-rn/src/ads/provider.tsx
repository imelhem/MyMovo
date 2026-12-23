import type { ReactNode } from 'react';
/** Ads are Android-only; web and iOS continue without an ad SDK. */
export function AdsProvider({ children }: { children: ReactNode }) {
  return children;
}
