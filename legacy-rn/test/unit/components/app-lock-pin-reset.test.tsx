/* global jest, beforeEach, it, expect */
import { render, fireEvent, waitFor, act } from '@testing-library/react-native';
import { Alert, Keyboard, Modal, Platform } from 'react-native';
import { AppLockPinReset } from '@/components/app-lock-pin-reset';
import { DARK as mockPalette } from '@/lib/theme';
const mockReset = jest.fn();
jest.mock('@/context/session', () => ({
  useSession: () => ({ resetPin: mockReset }),
}));
jest.mock('@/context/settings', () => ({
  useAppTheme: () => ({ scheme: 'dark', palette: mockPalette }),
}));
jest.mock('@/components/brand-text', () => ({
  BrandText: (props: object) => {
    const React = jest.requireActual<typeof import('react')>('react');
    // eslint-disable-next-line @typescript-eslint/no-require-imports
    const { Text } = require('react-native');
    return React.createElement(Text, props);
  },
}));
jest.mock('@/i18n/useAppTranslation', () => ({
  useAppTranslation: () => ({ t: (key: string) => key }),
}));
jest.mock('react-native-safe-area-context', () => ({
  useSafeAreaInsets: () => ({ top: 24, bottom: 24, left: 0, right: 0 }),
}));
jest.mock('react-native/Libraries/Utilities/Platform', () => ({
  __esModule: true,
  default: {
    OS: 'android',
    isTV: false,
    Version: 30,
    select: (s: Record<string, unknown>) => s.android ?? s.default,
  },
}));
beforeEach(() => {
  jest.replaceProperty(Platform, 'OS', 'android');
  mockReset.mockReset().mockResolvedValue('reset');
});
function openForm() {
  const view = render(<AppLockPinReset userId={1} />);
  fireEvent.press(view.getByText('maintenance.lock.resetPin'));
  fireEvent.changeText(view.getByLabelText('maintenance.lock.newPin'), '5678');
  fireEvent.changeText(
    view.getByLabelText('maintenance.lock.confirmPin'),
    '5678',
  );
  return view;
}
it('submits the confirmed PIN and clears secrets on success', async () => {
  const alert = jest.spyOn(Alert, 'alert');
  const view = openForm();
  await act(async () => {
    fireEvent.press(view.getByText('maintenance.lock.resetPin'));
  });
  expect(mockReset).toHaveBeenCalledWith(
    1,
    '5678',
    '5678',
    'maintenance.lock.resetPrompt',
  );
  expect(alert).toHaveBeenCalledWith('maintenance.lock.resetSuccess');
  expect(view.queryByLabelText('maintenance.lock.newPin')).toBeNull();
});
it('shows cancellation without reporting a successful reset', async () => {
  mockReset.mockResolvedValue('cancelled');
  const view = openForm();
  fireEvent.press(view.getByText('maintenance.lock.resetPin'));
  await waitFor(() =>
    expect(view.getByText('maintenance.lock.cancelled')).toBeTruthy(),
  );
});
it('handles a database failure and allows retry', async () => {
  mockReset.mockRejectedValueOnce(new Error('database is locked'));
  const view = openForm();
  fireEvent.press(view.getByText('maintenance.lock.resetPin'));
  await waitFor(() =>
    expect(view.getByText('maintenance.lock.resetFailed')).toBeTruthy(),
  );
  await act(async () => {
    fireEvent.press(view.getByText('maintenance.lock.resetPin'));
  });
  expect(mockReset).toHaveBeenCalledTimes(2);
});
it('cancelling the form does not request authentication or change the PIN', () => {
  const view = openForm();
  fireEvent.press(view.getByText('common.cancel'));
  expect(mockReset).not.toHaveBeenCalled();
  expect(view.queryByLabelText('maintenance.lock.newPin')).toBeNull();
});
it('hides recovery on web', () => {
  jest.replaceProperty(Platform, 'OS', 'web');
  const view = render(<AppLockPinReset userId={1} />);
  expect(view.queryByText('maintenance.lock.resetPin')).toBeNull();
});

it('closes the reset dialog and clears both fields on the device Back action', () => {
  const view = openForm();
  const dismiss = jest.spyOn(Keyboard, 'dismiss');
  fireEvent(view.UNSAFE_getByType(Modal), 'requestClose');
  expect(dismiss).toHaveBeenCalled();
  expect(view.queryByLabelText('maintenance.lock.newPin')).toBeNull();
  fireEvent.press(view.getByText('maintenance.lock.resetPin'));
  expect(view.getByLabelText('maintenance.lock.newPin').props.value).toBe('');
  expect(view.getByLabelText('maintenance.lock.confirmPin').props.value).toBe(
    '',
  );
  expect(mockReset).not.toHaveBeenCalled();
});
it('dismisses the keyboard before device verification and blocks duplicate submissions', async () => {
  let finish: ((result: string) => void) | undefined;
  mockReset.mockImplementation(
    () =>
      new Promise<string>((resolve) => {
        finish = resolve;
      }),
  );
  const view = openForm();
  const dismiss = jest.spyOn(Keyboard, 'dismiss');
  fireEvent.press(view.getByText('maintenance.lock.resetPin'));
  expect(dismiss).toHaveBeenCalled();
  fireEvent.press(view.getByText('maintenance.lock.verifying'));
  fireEvent(view.UNSAFE_getByType(Modal), 'requestClose');
  expect(view.getByLabelText('maintenance.lock.confirmPin')).toBeTruthy();
  expect(mockReset).toHaveBeenCalledTimes(1);
  await act(async () => {
    finish?.('cancelled');
  });
});
