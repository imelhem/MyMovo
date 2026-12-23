/* global jest, beforeEach, it, expect */
import { act, fireEvent, render, waitFor } from '@testing-library/react-native';
import LockScreen from '@/app/lock';
import { DARK as mockPalette } from '@/lib/theme';
const mockDb = {};
const mockReplace = jest.fn();
const mockRouter = { replace: mockReplace };
const mockSignIn = jest.fn();
let mockParams: { widgetReturnTo?: string } = {};
jest.mock('expo-router', () => ({
  useRouter: () => mockRouter,
  useLocalSearchParams: () => mockParams,
}));
jest.mock('expo-sqlite', () => ({ useSQLiteContext: () => mockDb }));
jest.mock('@/db/users', () => ({
  getUsers: async () => [
    { id: 6, name: 'Owner', role: 'owner', pin: '1234', isActive: true },
  ],
}));
jest.mock('@/context/session', () => ({
  useSession: () => ({ signIn: mockSignIn, locked: true, lockEnabled: true }),
}));
jest.mock('@/context/settings', () => ({
  useAppTheme: () => ({ scheme: 'dark', palette: mockPalette }),
}));
jest.mock('@/components/app-lock-pin-reset', () => ({
  AppLockPinReset: () => null,
}));
jest.mock('@expo/vector-icons/Ionicons', () => 'Icon');
jest.mock('@/i18n/useAppTranslation', () => ({
  useAppTranslation: () => ({ t: (key: string) => key }),
}));
jest.mock('react-native-safe-area-context', () => ({
  get SafeAreaView() {
    return jest.requireActual<typeof import('react-native')>('react-native')
      .View;
  },
}));
jest.mock('react-native/Libraries/Utilities/Platform', () => ({
  __esModule: true,
  default: {
    OS: 'android',
    isTV: false,
    Version: 35,
    select: (s: Record<string, unknown>) => s.android ?? s.default,
  },
}));
beforeEach(() => {
  mockParams = {};
  mockReplace.mockReset();
  mockSignIn.mockReset().mockResolvedValue(true);
});
async function unlock() {
  const ui = render(<LockScreen />);
  await waitFor(() => expect(ui.getByText('Owner')).toBeTruthy());
  fireEvent.changeText(ui.getByLabelText('maintenance.lock.pin'), '1234');
  await act(async () => {
    fireEvent.press(ui.getByText('maintenance.lock.unlock'));
  });
  return ui;
}
it.each(['fuel', 'open'])(
  'resumes the selected car widget %s action after successful authentication',
  async (action) => {
    mockParams = { widgetReturnTo: `/widget?vehicleId=6&action=${action}` };
    await unlock();
    expect(mockSignIn).toHaveBeenCalledWith(6, '1234');
    expect(mockReplace).toHaveBeenCalledWith(mockParams.widgetReturnTo);
  },
);
it('does not follow the widget destination after a wrong PIN', async () => {
  mockParams = { widgetReturnTo: '/widget?vehicleId=6&action=fuel' };
  mockSignIn.mockResolvedValue(false);
  await unlock();
  expect(mockReplace).not.toHaveBeenCalled();
});
it('rejects an external return destination', async () => {
  mockParams = { widgetReturnTo: 'https://example.com' };
  await unlock();
  expect(mockReplace).toHaveBeenCalledWith('/');
});
it('keeps ordinary unlock navigation unchanged', async () => {
  await unlock();
  expect(mockReplace).toHaveBeenCalledWith('/');
});
