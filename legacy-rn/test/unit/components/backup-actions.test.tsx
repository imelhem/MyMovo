/* global jest, beforeEach, it, expect */
import { act, fireEvent, render, waitFor } from '@testing-library/react-native';
import { Alert } from 'react-native';
import BackupScreen from '@/app/backup';
import { PurchasesContext } from '@/purchases/context';
import { DARK as mockPalette } from '@/lib/theme';
const entry = {
  uri: 'file:///backups/saved.mymovo',
  name: 'saved.mymovo',
  sizeBytes: 100,
  modifiedAt: 1000,
};
const mockPush = jest.fn();
const mockList = jest.fn();
const mockRestore = jest.fn();
const mockDelete = jest.fn();
const mockInspect = jest.fn();
const mockPick = jest.fn();
const mockReloadSettings = jest.fn();
const mockReloadSession = jest.fn();
jest.mock('@/backup', () => ({
  BackupError: class BackupError extends Error {},
  listBackups: (...args: unknown[]) => mockList(...args),
  restoreBackup: (...args: unknown[]) => mockRestore(...args),
  deleteBackupFile: (...args: unknown[]) => mockDelete(...args),
  inspectBackup: (...args: unknown[]) => mockInspect(...args),
  pickBackupFile: (...args: unknown[]) => mockPick(...args),
  exportBackup: jest.fn(),
  shareBackup: jest.fn(),
}));
jest.mock('expo-sqlite', () => ({ useSQLiteContext: () => ({}) }));
jest.mock('expo-router', () => ({
  useRouter: () => ({ push: mockPush }),
  useFocusEffect: (callback: () => void | (() => void)) => {
    const React = jest.requireActual<typeof import('react')>('react');
    React.useEffect(callback, [callback]);
  },
}));
jest.mock('@/context/settings', () => ({
  useAppTheme: () => ({ scheme: 'dark', palette: mockPalette }),
  useAppSettings: () => ({ reload: mockReloadSettings }),
}));
jest.mock('@/context/session', () => ({
  useSession: () => ({ reload: mockReloadSession }),
}));
jest.mock('@/hooks/useDynamicType', () => ({
  useScaledFontSize: (size: number) => size,
}));
jest.mock('@/components/screen-header', () => ({ ScreenHeader: () => null }));
jest.mock('@expo/vector-icons/Ionicons', () => 'Icon');
jest.mock('@/i18n/useAppTranslation', () => ({
  useAppTranslation: () => ({ t: (key: string) => key, isRTL: false }),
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
let alerts: jest.SpyInstance;
beforeEach(() => {
  mockList.mockReset().mockResolvedValue([entry]);
  mockRestore
    .mockReset()
    .mockResolvedValue({ inserted: { vehicles: 1 }, skipped: {} });
  mockDelete.mockReset().mockResolvedValue(undefined);
  mockInspect.mockReset().mockResolvedValue({ encrypted: false });
  mockPick.mockReset();
  mockReloadSettings.mockReset().mockResolvedValue(undefined);
  mockReloadSession.mockReset().mockResolvedValue(undefined);
  alerts = jest.spyOn(Alert, 'alert');
});
async function screen() {
  const view = render(<BackupScreen />);
  await waitFor(() => expect(view.getByText(entry.name)).toBeTruthy());
  return view;
}
async function choose(title: string, button: string) {
  await waitFor(() => expect(alerts.mock.calls.at(-1)?.[0]).toBe(title));
  const buttons = alerts.mock.calls.at(-1)![2] as {
    text: string;
    onPress?: () => void;
  }[];
  await act(async () => {
    buttons.find((item) => item.text === button)!.onPress?.();
  });
}
it.each(['merge', 'replace'])(
  'restores a saved file only after both confirmations for %s',
  async (mode) => {
    const view = await screen();
    fireEvent.press(view.getByLabelText('backup.saved.restoreFile'));
    await choose('backup.import.title', `backup.import.${mode}`);
    expect(mockRestore).not.toHaveBeenCalled();
    await choose('backup.import.confirmMode', 'backup.import.continue');
    expect(mockRestore).not.toHaveBeenCalled();
    await choose('backup.import.finalConfirm', 'backup.import.confirm');
    await waitFor(() =>
      expect(mockRestore).toHaveBeenCalledWith(expect.anything(), entry.uri, {
        mode,
        password: undefined,
      }),
    );
    expect(mockPick).not.toHaveBeenCalled();
    expect(mockReloadSettings).toHaveBeenCalled();
    expect(mockReloadSession).toHaveBeenCalled();
  },
);
it.each(['confirmMode', 'finalConfirm'])(
  'cancelling %s leaves all data unchanged',
  async (step) => {
    const view = await screen();
    fireEvent.press(view.getByLabelText('backup.saved.restoreFile'));
    await choose('backup.import.title', 'backup.import.replace');
    if (step === 'finalConfirm')
      await choose('backup.import.confirmMode', 'backup.import.continue');
    await choose(`backup.import.${step}`, 'common.cancel');
    expect(mockRestore).not.toHaveBeenCalled();
  },
);
it('deleting a saved backup requires confirmation and refreshes the file list', async () => {
  const view = await screen();
  fireEvent.press(view.getByLabelText('backup.saved.deleteFile'));
  expect(mockDelete).not.toHaveBeenCalled();
  mockList.mockResolvedValue([]);
  await choose('backup.saved.deleteTitle', 'common.delete');
  await waitFor(() => expect(view.queryByText(entry.name)).toBeNull());
  expect(mockDelete).toHaveBeenCalledWith(entry.uri);
  expect(mockRestore).not.toHaveBeenCalled();
});
it('cancelling deletion preserves the backup', async () => {
  const view = await screen();
  fireEvent.press(view.getByLabelText('backup.saved.deleteFile'));
  await choose('backup.saved.deleteTitle', 'common.cancel');
  expect(mockDelete).not.toHaveBeenCalled();
  expect(view.getByText(entry.name)).toBeTruthy();
});
it('requests a password for encrypted local backups before any restore confirmation', async () => {
  mockInspect.mockResolvedValue({ encrypted: true });
  const view = await screen();
  fireEvent.press(view.getByLabelText('backup.saved.restoreFile'));
  await waitFor(() =>
    expect(alerts).toHaveBeenCalledWith(
      'backup.password.title',
      'backup.status.passwordRequired',
    ),
  );
  expect(mockRestore).not.toHaveBeenCalled();
});

it('opens Pro before a free user can restore a backup', async () => {
  const view = render(
    <PurchasesContext.Provider
      value={{
        supported: true,
        ready: true,
        hasPro: false,
        packages: [],
        refresh: async () => {},
        purchase: async () => false,
        restore: async () => false,
      }}
    >
      <BackupScreen />
    </PurchasesContext.Provider>,
  );
  await waitFor(() => expect(view.getByText(entry.name)).toBeTruthy());
  fireEvent.press(view.getByLabelText('backup.saved.restoreFile'));
  await waitFor(() => expect(mockPush).toHaveBeenCalledWith('/pro'));
  expect(mockRestore).not.toHaveBeenCalled();
});
