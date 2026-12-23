import { afterEach, expect, it, jest } from '@jest/globals';
import { cleanup, fireEvent, render } from '@testing-library/react-native';
import { StyleSheet } from 'react-native';
import { AddRecordSheet } from '@/components/add-record-sheet';
const mockPush = jest.fn();
let mockCanCreate = true;
jest.mock('expo-router', () => ({ useRouter: () => ({ push: mockPush }) }));
jest.mock('@expo/vector-icons/Ionicons', () => 'Icon');
jest.mock('react-native-safe-area-context', () => ({
  useSafeAreaInsets: () => ({ top: 24, bottom: 24, left: 0, right: 0 }),
}));
jest.mock('@/hooks/useReducedMotion', () => ({ useReducedMotion: () => true }));
jest.mock('@/context/session', () => ({
  useSession: () => ({ can: () => mockCanCreate }),
}));
jest.mock('@/context/settings', () => ({
  useAppTheme: () => ({
    isDark: false,
    palette: {
      background: '#f3f6f7',
      card: '#fff',
      border: '#d3dfe2',
      foreground: '#182126',
      foregroundMuted: '#4b5968',
      brand: '#006b78',
      danger: '#d54a53',
      amber: '#c75a16',
      live: '#24976e',
    },
  }),
}));
jest.mock('@/i18n/useAppTranslation', () => ({
  useAppTranslation: () => ({ t: (key: string) => key, isRTL: false }),
}));
jest.mock('@/components/theme-scope', () => ({
  get ThemeScope() {
    // eslint-disable-next-line @typescript-eslint/no-require-imports
    return require('react-native').View;
  },
}));
jest.mock('react-native/Libraries/Utilities/Platform', () => ({
  __esModule: true,
  default: {
    OS: 'android',
    isTV: false,
    Version: 30,
    isTesting: true,
    select: (spec: Record<string, unknown>) =>
      spec.android ?? spec.native ?? spec.default,
  },
}));
afterEach(() => {
  cleanup();
  jest.clearAllMocks();
  mockCanCreate = true;
});
it('keeps eight visibly sized card actions and routes each to its logging form', () => {
  const close = jest.fn();
  const ui = render(<AddRecordSheet visible onClose={close} />);
  const options = {
    fuel: '/fuel-log-form',
    expense: '/expense-form',
    service: '/maintenance-form',
    reminder: '/reminder-form',
    reading: '/reading-form',
    route: '/route-form',
    checklist: '/checklist-form',
    income: '/income-form',
  };
  for (const [kind, route] of Object.entries(options)) {
    const card = ui.getByLabelText(`common.addRecord.menu.${kind}.label`);
    const style = StyleSheet.flatten(card.props.style);
    expect(typeof style.width).toBe('number');
    expect(style.width).toBeGreaterThan(0);
    expect(style.backgroundColor).toBe('#f3f6f7');
    fireEvent.press(card);
    expect(mockPush).toHaveBeenLastCalledWith(route);
  }
  expect(close).toHaveBeenCalledTimes(8);
});
it('keeps creation disabled for a read-only session', () => {
  mockCanCreate = false;
  const ui = render(<AddRecordSheet visible onClose={jest.fn()} />);
  fireEvent.press(ui.getByLabelText('common.addRecord.menu.fuel.label'));
  expect(mockPush).not.toHaveBeenCalled();
});
