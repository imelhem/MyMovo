/* global jest, beforeEach, afterEach, it, expect */
import { render, waitFor } from '@testing-library/react-native';
import { Alert } from 'react-native';
import WidgetEntry from '@/app/widget';
import { migratedDatabase, seedVehicle } from '../../support/factory';
import {
  closeTestDatabase,
  type TestDatabase,
} from '../../support/sqlite-adapter';
import { DARK as mockPalette } from '@/lib/theme';
let mockDb: TestDatabase;
let mockParams: { vehicleId?: string; action?: string };
const mockTranslate = (key: string) => key;
const mockCan = jest.fn();
const mockReplace = jest.fn();
const mockRouter = { replace: mockReplace };
jest.mock('expo-sqlite', () => ({ useSQLiteContext: () => mockDb }));
jest.mock('expo-router', () => ({
  useRouter: () => mockRouter,
  useLocalSearchParams: () => mockParams,
  useFocusEffect: (callback: () => void | (() => void)) => {
    const React = jest.requireActual<typeof import('react')>('react');
    React.useEffect(callback, [callback]);
  },
}));
jest.mock('@/context/session', () => ({
  useSession: () => ({ can: mockCan }),
}));
jest.mock('@/context/settings', () => ({
  useAppTheme: () => ({ scheme: 'dark', palette: mockPalette }),
}));
jest.mock('@/i18n/useAppTranslation', () => ({
  useAppTranslation: () => ({ t: mockTranslate }),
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
beforeEach(async () => {
  mockDb = await migratedDatabase();
  await seedVehicle(mockDb, { name: 'First' });
  const id = await seedVehicle(mockDb, { name: 'Second' });
  mockParams = { vehicleId: String(id), action: 'fuel' };
  mockReplace.mockReset();
  mockCan.mockReset().mockReturnValue(true);
});
afterEach(() => closeTestDatabase(mockDb));
it('opens fill-up with the widget car selected, not the first car', async () => {
  render(<WidgetEntry />);
  await waitFor(() =>
    expect(mockReplace).toHaveBeenCalledWith({
      pathname: '/fuel-log-form',
      params: { vehicleId: '2' },
    }),
  );
  expect(
    await mockDb.getFirstAsync(
      "SELECT value FROM app_settings WHERE key='lastVehicleId'",
    ),
  ).toEqual({ value: '2' });
});
it('opens the selected car details', async () => {
  mockParams.action = 'open';
  render(<WidgetEntry />);
  await waitFor(() =>
    expect(mockReplace).toHaveBeenCalledWith({
      pathname: '/vehicle/[id]',
      params: { id: '2', source: 'widget' },
    }),
  );
});
it.each(['deleted', 'inactive'])(
  'does not silently switch cars when the widget car is %s',
  async (state) => {
    if (state === 'deleted')
      await mockDb.runAsync('DELETE FROM vehicles WHERE id=2');
    else await mockDb.runAsync('UPDATE vehicles SET is_active=0 WHERE id=2');
    const ui = render(<WidgetEntry />);
    await waitFor(() =>
      expect(ui.getByText('vehicles.widgetUnavailable')).toBeTruthy(),
    );
    expect(mockReplace).not.toHaveBeenCalled();
  },
);
it('rejects malformed widget links', async () => {
  mockParams.vehicleId = 'oops';
  const ui = render(<WidgetEntry />);
  await waitFor(() =>
    expect(ui.getByText('vehicles.widgetUnavailable')).toBeTruthy(),
  );
  expect(mockReplace).not.toHaveBeenCalled();
});

it('keeps read-only profiles out of the fill-up form', async () => {
  mockCan.mockImplementation((action: string) => action !== 'create');
  const alert = jest.spyOn(Alert, 'alert');
  render(<WidgetEntry />);
  await waitFor(() =>
    expect(mockReplace).toHaveBeenCalledWith({
      pathname: '/vehicle/[id]',
      params: { id: '2', source: 'widget' },
    }),
  );
  expect(alert).toHaveBeenCalledWith('maintenance.users.readOnlyHint');
});

it.each([
  ['expense', '/expense-form'],
  ['service', '/maintenance-form'],
  ['route', '/route-form'],
  ['income', '/income-form'],
  ['checklist', '/checklist-form'],
  ['reminder', '/reminder-form'],
  ['reminders', '/maintenance/reminders'],
])('routes %s using the configured vehicle', async (action, pathname) => {
  mockParams.action = action;
  render(<WidgetEntry />);
  await waitFor(() =>
    expect(mockReplace).toHaveBeenCalledWith({
      pathname,
      params: { vehicleId: '2' },
    }),
  );
});
it.each(['expense', 'service', 'route', 'income', 'reminder', 'checklist'])(
  'blocks read-only %s writes',
  async (action) => {
    mockParams.action = action;
    mockCan.mockReturnValue(false);
    jest.spyOn(Alert, 'alert').mockImplementation(() => {});
    render(<WidgetEntry />);
    await waitFor(() =>
      expect(mockReplace).toHaveBeenCalledWith({
        pathname: '/vehicle/[id]',
        params: { id: '2', source: 'widget' },
      }),
    );
  },
);
