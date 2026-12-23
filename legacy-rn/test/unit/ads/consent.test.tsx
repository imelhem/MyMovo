import { beforeEach, expect, it, jest } from '@jest/globals';
import { act, fireEvent, render, waitFor } from '@testing-library/react-native';
import { Pressable, Text } from 'react-native';
import { AdsProvider } from '@/ads/provider.android';
import { useAds } from '@/ads/context';

jest.mock('react-native/Libraries/Utilities/Platform', () => ({
  __esModule: true,
  default: {
    OS: 'android',
    isTV: false,
    Version: 36,
    select: (s: Record<string, unknown>) => s.android ?? s.default,
  },
}));

const mockGather = jest.fn<() => Promise<Record<string, unknown>>>();
const mockInitialize = jest.fn<() => Promise<void>>();
const mockPrivacy = jest.fn<() => Promise<void>>();
const mockInfo = jest.fn<() => Promise<Record<string, unknown>>>();
jest.mock('expo-constants', () => ({
  __esModule: true,
  default: { executionEnvironment: 'standalone' },
}));
jest.mock('@/ads/sdk.android', () => ({
  getAdsSdk: () => ({
    AdsConsent: {
      gatherConsent: mockGather,
      showPrivacyOptionsForm: mockPrivacy,
      getConsentInfo: mockInfo,
    },
    default: () => ({ initialize: mockInitialize }),
  }),
}));
function Controls() {
  const ads = useAds();
  return (
    <>
      <Text>{ads.ready ? 'ads-ready' : 'ads-hidden'}</Text>
      <Text>
        {ads.privacyOptionsRequired
          ? 'privacy-required'
          : 'privacy-not-required'}
      </Text>
      <Pressable
        accessibilityRole="button"
        accessibilityLabel="start"
        onPress={() => void ads.start()}
      />
      <Pressable
        accessibilityRole="button"
        accessibilityLabel="privacy"
        onPress={() => void ads.showPrivacyOptions()}
      />
    </>
  );
}
beforeEach(() => {
  jest.clearAllMocks();
  mockGather.mockResolvedValue({
    canRequestAds: true,
    privacyOptionsRequirementStatus: 'REQUIRED',
  });
  mockInitialize.mockResolvedValue();
  mockPrivacy.mockResolvedValue();
  mockInfo.mockResolvedValue({
    canRequestAds: false,
    privacyOptionsRequirementStatus: 'REQUIRED',
  });
});
it('does not initialize or request consent just because the app starts', () => {
  render(
    <AdsProvider>
      <Controls />
    </AdsProvider>,
  );
  expect(mockGather).not.toHaveBeenCalled();
  expect(mockInitialize).not.toHaveBeenCalled();
});
it('waits for consent before initialization and coalesces concurrent starts', async () => {
  let resolveConsent!: (value: Record<string, unknown>) => void;
  mockGather.mockImplementation(
    () =>
      new Promise((resolve) => {
        resolveConsent = resolve;
      }),
  );
  const ui = render(
    <AdsProvider>
      <Controls />
    </AdsProvider>,
  );
  fireEvent.press(ui.getByLabelText('start'));
  fireEvent.press(ui.getByLabelText('start'));
  expect(mockGather).toHaveBeenCalledTimes(1);
  expect(mockInitialize).not.toHaveBeenCalled();
  await act(async () =>
    resolveConsent({
      canRequestAds: true,
      privacyOptionsRequirementStatus: 'REQUIRED',
    }),
  );
  await waitFor(() => expect(ui.getByText('ads-ready')).toBeTruthy());
  expect(mockInitialize).toHaveBeenCalledTimes(1);
  expect(ui.getByText('privacy-required')).toBeTruthy();
});
it('keeps ads disabled when permission is unavailable', async () => {
  mockGather.mockResolvedValue({
    canRequestAds: false,
    privacyOptionsRequirementStatus: 'REQUIRED',
  });
  const ui = render(
    <AdsProvider>
      <Controls />
    </AdsProvider>,
  );
  await act(async () => fireEvent.press(ui.getByLabelText('start')));
  expect(mockInitialize).not.toHaveBeenCalled();
  expect(ui.getByText('ads-hidden')).toBeTruthy();
});
it('keeps ads disabled on consent errors and permits a later retry', async () => {
  mockGather.mockRejectedValueOnce(new Error('offline'));
  const ui = render(
    <AdsProvider>
      <Controls />
    </AdsProvider>,
  );
  await act(async () => fireEvent.press(ui.getByLabelText('start')));
  expect(mockInitialize).not.toHaveBeenCalled();
  await act(async () => fireEvent.press(ui.getByLabelText('start')));
  expect(mockGather).toHaveBeenCalledTimes(2);
  expect(ui.getByText('ads-ready')).toBeTruthy();
});
it('rechecks permission after privacy choices and removes ads after withdrawal', async () => {
  const ui = render(
    <AdsProvider>
      <Controls />
    </AdsProvider>,
  );
  await act(async () => fireEvent.press(ui.getByLabelText('start')));
  expect(ui.getByText('ads-ready')).toBeTruthy();
  await act(async () => fireEvent.press(ui.getByLabelText('privacy')));
  expect(mockPrivacy).toHaveBeenCalledTimes(1);
  expect(mockInfo).toHaveBeenCalledTimes(1);
  expect(ui.getByText('ads-hidden')).toBeTruthy();
});

it('can enable ads when permission is granted later through privacy options', async () => {
  mockGather.mockResolvedValue({
    canRequestAds: false,
    privacyOptionsRequirementStatus: 'REQUIRED',
  });
  mockInfo.mockResolvedValue({
    canRequestAds: true,
    privacyOptionsRequirementStatus: 'REQUIRED',
  });
  const ui = render(
    <AdsProvider>
      <Controls />
    </AdsProvider>,
  );
  await act(async () => fireEvent.press(ui.getByLabelText('start')));
  expect(mockInitialize).not.toHaveBeenCalled();
  await act(async () => fireEvent.press(ui.getByLabelText('privacy')));
  expect(mockInitialize).toHaveBeenCalledTimes(1);
  expect(ui.getByText('ads-ready')).toBeTruthy();
});
