import { afterEach, expect, it, jest } from '@jest/globals';
import type { ReactNode } from 'react';
import { act, fireEvent, render, waitFor } from '@testing-library/react-native';
import { Platform } from 'react-native';
import { useAppAlert } from '@/hooks/useAppAlert';
import { confirmBackupRestore } from '@/backup/confirm-restore';
jest.mock('react-native/Libraries/Utilities/Platform', () => ({
  __esModule: true,
  default: {
    OS: 'android',
    isTV: false,
    Version: 35,
    select: (spec: Record<string, unknown>) => spec.android ?? spec.default,
  },
}));

jest.mock('@/components/theme-scope', () => ({
  ThemeScope: ({ children }: { children: ReactNode }) => children,
}));
jest.mock('@/i18n/useAppTranslation', () => ({
  useAppTranslation: () => ({ t: (key: string) => key }),
}));

const initialOS = Platform.OS;
afterEach(() => {
  Object.defineProperty(Platform, 'OS', {
    value: initialOS,
    configurable: true,
  });
});

it.each(['merge', 'replace'] as const)(
  'web restore %s requires both confirmations',
  async (mode) => {
    Object.defineProperty(Platform, 'OS', { value: 'web', configurable: true });
    let show!: ReturnType<typeof useAppAlert>['alert'];
    function Host() {
      const result = useAppAlert();
      show = result.alert;
      return result.dialog;
    }
    const view = render(<Host />);
    let result!: Promise<string | null>;
    act(() => {
      result = confirmBackupRestore((key) => key, 'test.mymovo', show);
    });
    fireEvent.press(view.getByText(`backup.import.${mode}`));
    await waitFor(() =>
      expect(view.getByText('backup.import.confirmMode')).toBeTruthy(),
    );
    fireEvent.press(view.getByText('backup.import.continue'));
    await waitFor(() =>
      expect(view.getByText('backup.import.finalConfirm')).toBeTruthy(),
    );
    fireEvent.press(view.getByText('backup.import.confirm'));
    await expect(result).resolves.toBe(mode);
  },
);

it('cancels a pending web confirmation when its host unmounts', async () => {
  Object.defineProperty(Platform, 'OS', { value: 'web', configurable: true });
  let show!: ReturnType<typeof useAppAlert>['alert'];
  function Host() {
    const result = useAppAlert();
    show = result.alert;
    return result.dialog;
  }
  const view = render(<Host />);
  let result!: Promise<string | null>;
  act(() => {
    result = confirmBackupRestore((key) => key, 'test.mymovo', show);
  });
  view.unmount();
  await expect(result).resolves.toBeNull();
});

it('Cancel does not advance a web restore', async () => {
  Object.defineProperty(Platform, 'OS', { value: 'web', configurable: true });
  let show!: ReturnType<typeof useAppAlert>['alert'];
  function Host() {
    const result = useAppAlert();
    show = result.alert;
    return result.dialog;
  }
  const view = render(<Host />);
  let result!: Promise<string | null>;
  act(() => {
    result = confirmBackupRestore((key) => key, 'test.mymovo', show);
  });
  fireEvent.press(view.getByText('common.cancel'));
  await expect(result).resolves.toBeNull();
});
