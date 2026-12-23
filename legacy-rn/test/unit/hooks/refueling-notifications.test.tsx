import { act, renderHook, waitFor } from '@testing-library/react-native';
import { afterEach, expect, it, jest } from '@jest/globals';
import { AppState, type AppStateStatus } from 'react-native';
import { useRefuelingNotifications } from '@/hooks/useRefuelingNotifications.native';

const mockSync = jest.fn<() => Promise<void>>(async () => {});
const mockConfigure = jest.fn<() => Promise<boolean>>(async () => true);
const mockDb = {};
let mockPath = '/';
const mockSettings = {
  reminderRefueling: true,
  reminderTime: '09:00',
  language: 'en',
};
jest.mock('expo-router', () => ({ usePathname: () => mockPath }));
jest.mock('expo-sqlite', () => ({ useSQLiteContext: () => mockDb }));
jest.mock('@/context/settings', () => ({
  useAppSettings: () => ({ settings: mockSettings }),
}));
jest.mock('@/services/notifications', () => ({
  configureNotifications: () => mockConfigure(),
}));
jest.mock('@/services/refueling-notifications', () => ({
  syncRefuelingNotifications: () => mockSync(),
}));
jest.mock('react-native/Libraries/Utilities/Platform', () => ({
  __esModule: true,
  default: {
    OS: 'android',
    select: (s: Record<string, unknown>) => s.android ?? s.default,
  },
}));
afterEach(() => {
  jest.restoreAllMocks();
});
it('reconciles on return from a form, settings changes and foreground without requesting permission again', async () => {
  let foreground!: (state: AppStateStatus) => void;
  const remove = jest.fn();
  jest
    .spyOn(AppState, 'addEventListener')
    .mockImplementation((_event, listener) => {
      foreground = listener;
      return { remove };
    });
  const hook = renderHook(() => useRefuelingNotifications());
  await waitFor(() => expect(mockSync).toHaveBeenCalledTimes(1));
  mockPath = '/fuel-log-form';
  hook.rerender({});
  await waitFor(() => expect(mockSync).toHaveBeenCalledTimes(2));
  mockPath = '/';
  hook.rerender({});
  await waitFor(() => expect(mockSync).toHaveBeenCalledTimes(3));
  mockSettings.reminderRefueling = false;
  hook.rerender({});
  await waitFor(() => expect(mockSync).toHaveBeenCalledTimes(4));
  await act(async () => {
    foreground('active');
  });
  await waitFor(() => expect(mockSync).toHaveBeenCalledTimes(5));
  expect(mockConfigure).toHaveBeenCalledTimes(1);
  hook.unmount();
  expect(remove).toHaveBeenCalled();
});
