import { it, expect, jest, afterEach } from '@jest/globals';
import {
  act,
  cleanup,
  fireEvent,
  render,
  waitFor,
} from '@testing-library/react-native';
import { Pressable, Text } from 'react-native';
import { useLogValidation } from '@/hooks/useLogValidation';
import type { LogDraft } from '@/utils/log-validation';
const mockRun = jest.fn<(...args: unknown[]) => Promise<unknown>>(async () => ({
  lastInsertRowId: 1,
  changes: 1,
}));
jest.mock('expo-sqlite', () => ({
  useSQLiteContext: () => ({ runAsync: mockRun }),
}));
jest.mock('@/db/logValidation', () => ({
  loadValidationHistory: () => mockLoadHistory(),
}));
const mockLoadHistory = jest.fn<() => Promise<never[]>>(async () => []);
jest.mock('@/db/vehicles', () => ({
  getVehicleById: async () => ({ odometerUnit: 'km' }),
}));
jest.mock('@/i18n/useAppTranslation', () => ({
  useAppTranslation: () => ({ t: (key: string) => key }),
}));
const mockSave = jest.fn();
const draft: LogDraft = {
  kind: 'income',
  vehicleId: 1,
  date: '2999-01-01',
  amount: 10,
};
function Harness({ entry = draft }: { entry?: LogDraft }) {
  const { validateLog, validationDialog } = useLogValidation();
  return (
    <>
      {validationDialog}
      <Pressable
        onPress={async () => {
          if (await validateLog(entry)) mockSave();
        }}
      >
        <Text>Save test</Text>
      </Pressable>
    </>
  );
}
afterEach(() => {
  cleanup();
  jest.clearAllMocks();
});
it('keeps routine validation invisible and saves a valid log without a dialog', async () => {
  let finishChecks!: (history: never[]) => void;
  mockLoadHistory.mockImplementationOnce(
    () =>
      new Promise<never[]>((resolve) => {
        finishChecks = resolve;
      }),
  );
  const ui = render(<Harness entry={{ ...draft, date: '2020-01-01' }} />);
  fireEvent.press(ui.getByText('Save test'));

  expect(ui.queryByText('common.logValidation.title')).toBeNull();
  expect(ui.queryByText('common.logValidation.checking')).toBeNull();
  expect(mockSave).not.toHaveBeenCalled();

  await act(async () => {
    finishChecks([]);
  });
  await waitFor(() => expect(mockSave).toHaveBeenCalledTimes(1));
  expect(ui.queryByText('common.logValidation.title')).toBeNull();
  expect(mockRun).not.toHaveBeenCalled();
});
it('does not save or acknowledge when the user reviews a warning', async () => {
  const ui = render(<Harness />);
  fireEvent.press(ui.getByText('Save test'));
  await waitFor(() =>
    expect(ui.getByText('common.logValidation.review')).toBeTruthy(),
  );
  expect(mockSave).not.toHaveBeenCalled();
  fireEvent.press(ui.getByText('common.logValidation.review'));
  await act(async () => {});
  expect(mockSave).not.toHaveBeenCalled();
  expect(mockRun).not.toHaveBeenCalled();
});
it('saves once only after explicit acknowledgement and records the draft', async () => {
  const ui = render(<Harness />);
  fireEvent.press(ui.getByText('Save test'));
  fireEvent.press(ui.getByText('Save test'));
  await waitFor(() =>
    expect(ui.getByText('common.logValidation.saveAnyway')).toBeTruthy(),
  );
  fireEvent.press(ui.getByText('common.logValidation.saveAnyway'));
  await waitFor(() => expect(mockSave).toHaveBeenCalledTimes(1));
  expect(mockRun).toHaveBeenCalledTimes(1);
  expect(mockRun.mock.calls[0][3]).toBeNull();
  expect(mockRun.mock.calls[0][4]).toContain('2999-01-01');
});
it('blocks invalid values without an override button', async () => {
  const ui = render(<Harness entry={{ ...draft, amount: Infinity }} />);
  fireEvent.press(ui.getByText('Save test'));
  await waitFor(() =>
    expect(ui.getByText('common.logValidation.fixTitle')).toBeTruthy(),
  );
  expect(ui.queryByText('common.logValidation.saveAnyway')).toBeNull();
  expect(mockSave).not.toHaveBeenCalled();
});
it('does not save a form unmounted while a confirmation is open', async () => {
  const ui = render(<Harness />);
  fireEvent.press(ui.getByText('Save test'));
  await waitFor(() =>
    expect(ui.getByText('common.logValidation.review')).toBeTruthy(),
  );
  ui.unmount();
  await act(async () => {});
  expect(mockSave).not.toHaveBeenCalled();
});

jest.mock('react-native/Libraries/Utilities/Platform', () => ({
  __esModule: true,
  default: {
    OS: 'ios',
    isTV: false,
    Version: 30,
    isTesting: true,
    select: (spec: Record<string, unknown>) =>
      spec.ios ?? spec.native ?? spec.default,
  },
}));

jest.mock('@/components/theme-scope', () => ({
  get ThemeScope() {
    // eslint-disable-next-line @typescript-eslint/no-require-imports
    return require('react-native').View;
  },
}));

it('shows a recoverable check failure when a validation read stalls', async () => {
  jest.useFakeTimers();
  mockLoadHistory.mockImplementationOnce(() => new Promise<never[]>(() => {}));
  const ui = render(<Harness entry={{ ...draft, date: '2020-01-01' }} />);
  fireEvent.press(ui.getByText('Save test'));
  await act(async () => {
    jest.advanceTimersByTime(30001);
  });
  expect(ui.getByText('common.logValidation.issues.checkFailed')).toBeTruthy();
  fireEvent.press(ui.getByText('common.logValidation.review'));
  await act(async () => {});
  expect(mockSave).not.toHaveBeenCalled();
  ui.unmount();
  jest.useRealTimers();
});
