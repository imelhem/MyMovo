import { beforeEach, expect, it, jest } from '@jest/globals';
import { render } from '@testing-library/react-native';
import { DashboardBanner } from '@/ads/dashboard-banner.android';
import { DASHBOARD_BANNER_ID } from '@/ads/config';

let mockReady = true;
let mockLocked = false;
const mockStart = jest.fn<() => Promise<void>>();
jest.mock('react-native/Libraries/Utilities/Platform', () => ({
  __esModule: true,
  default: {
    OS: 'android',
    isTV: false,
    Version: 36,
    select: (s: Record<string, unknown>) => s.android ?? s.default,
  },
}));
jest.mock('@/ads/context', () => ({
  useAds: () => ({ ready: mockReady, start: mockStart }),
}));
jest.mock('@/context/session', () => ({
  useSession: () => ({ locked: mockLocked }),
}));
jest.mock('@/i18n/useAppTranslation', () => ({
  useAppTranslation: () => ({ t: (s: string) => s }),
}));
jest.mock('@/ads/sdk.android', () => ({
  getAdsSdk: () => ({
    BannerAd: 'AdBanner',
    BannerAdSize: { INLINE_ADAPTIVE_BANNER: 'inline' },
    TestIds: { BANNER: 'test-banner' },
  }),
}));
jest.mock('expo-router', () => ({
  useFocusEffect: (callback: () => void | (() => void)) => {
    const React = jest.requireActual<typeof import('react')>('react');
    React.useEffect(callback, [callback]);
  },
}));
beforeEach(() => {
  mockReady = true;
  mockLocked = false;
  mockStart.mockClear();
});
it('uses test inventory during development without passing vehicle data', () => {
  const ui = render(<DashboardBanner />);
  const banner = ui.UNSAFE_getByType('AdBanner' as never);
  expect(banner.props.unitId).toBe('test-banner');
  expect(banner.props.unitId).not.toBe(DASHBOARD_BANNER_ID);
  expect(banner.props.requestOptions).toEqual({
    requestNonPersonalizedAdsOnly: true,
  });
  expect(banner.props.maxHeight).toBe(100);
});
it('does not render inventory before consent permits it', () => {
  mockReady = false;
  const ui = render(<DashboardBanner />);
  expect(ui.queryByText('settings.ads.advertisement')).toBeNull();
});
it('does not request consent or display an ad while locked', () => {
  mockLocked = true;
  const ui = render(<DashboardBanner />);
  expect(mockStart).not.toHaveBeenCalled();
  expect(ui.queryByText('settings.ads.advertisement')).toBeNull();
});
