import { beforeEach, afterEach, expect, it, jest } from '@jest/globals';
import {
  cleanup,
  render,
  waitFor,
  fireEvent,
} from '@testing-library/react-native';
import GarageScreen from '@/app/garage';
import { migratedDatabase } from '../../support/factory';
import {
  closeTestDatabase,
  type TestDatabase,
} from '../../support/sqlite-adapter';
import { DEFAULT_SETTINGS as mockSettings } from '@/db/settings';
import { DARK as mockPalette } from '@/lib/theme';
let mockDb: TestDatabase;
let mockFail = false;
const mockNavigate = jest.fn();
jest.mock('expo-sqlite', () => ({ useSQLiteContext: () => mockDb }));
jest.mock('expo-router', () => ({
  useRouter: () => ({
    push: jest.fn(),
    back: jest.fn(),
    navigate: mockNavigate,
  }),
  useLocalSearchParams: () => ({}),
  useFocusEffect: (callback: () => void | (() => void)) => {
    const React = jest.requireActual<typeof import('react')>('react');
    React.useEffect(callback, [callback]);
  },
}));
jest.mock('@/db/fleet', () => ({
  ...jest.requireActual<object>('@/db/fleet'),
  getFleetSummary: (
    ...args: Parameters<typeof import('@/db/fleet').getFleetSummary>
  ) => {
    if (mockFail) return Promise.reject(new Error('Native SQLite read failed'));
    return jest
      .requireActual<typeof import('@/db/fleet')>('@/db/fleet')
      .getFleetSummary(...args);
  },
}));
jest.mock('@/context/settings', () => ({
  useAppTheme: () => ({ scheme: 'dark', palette: mockPalette }),
  useSettingsSnapshot: () => mockSettings,
}));
jest.mock('@/context/session', () => ({
  useSession: () => ({ can: () => true }),
}));
jest.mock('@/hooks/useVehicleDeletion', () => ({
  useVehicleDeletion: () => ({
    requestDelete: jest.fn(),
    deletionDialog: null,
  }),
}));
jest.mock('@/hooks/useDynamicType', () => ({
  useScaledFontSize: (size: number) => size,
}));
jest.mock('@/components/screen-header', () => ({ ScreenHeader: () => null }));
jest.mock('@/components/kpi-card', () => ({ KpiCard: () => null }));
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
    Version: 30,
    select: (s: Record<string, unknown>) => s.android ?? s.default,
  },
}));
beforeEach(async () => {
  mockFail = false;
  mockDb = await migratedDatabase();
});
afterEach(() => {
  cleanup();
  closeTestDatabase(mockDb);
});
it('loads a populated Garage from real SQLite and allows selecting its vehicle', async () => {
  await mockDb.runAsync(
    "INSERT INTO vehicles (name, make, model) VALUES ('QA car', 'Toyota', 'Corolla')",
  );
  const ui = render(<GarageScreen />);
  await waitFor(() => expect(ui.getByText('QA car')).toBeTruthy());
  expect(ui.queryByText('vehicles.garageLoadFailed')).toBeNull();
  await fireEvent.press(
    ui.getByRole('button', { name: 'common.listSelect.select: QA car' }),
  );
  await waitFor(() => expect(mockNavigate).toHaveBeenCalledWith('/'));
  expect(
    await mockDb.getFirstAsync(
      "SELECT value FROM app_settings WHERE key = 'lastVehicleId'",
    ),
  ).toEqual({ value: '1' });
});
it('renders the empty Garage after its database queries complete', async () => {
  const ui = render(<GarageScreen />);
  await waitFor(() =>
    expect(ui.getByText('maintenance.fleet.emptyTitle')).toBeTruthy(),
  );
});
it('exits loading on a database error and recovers through Retry', async () => {
  jest.spyOn(console, 'error').mockImplementation(() => {});
  mockFail = true;
  const ui = render(<GarageScreen />);
  await waitFor(() =>
    expect(ui.getByText('vehicles.garageLoadFailed')).toBeTruthy(),
  );
  mockFail = false;
  await fireEvent.press(ui.getByText('common.retry'));
  await waitFor(() =>
    expect(ui.getByText('maintenance.fleet.emptyTitle')).toBeTruthy(),
  );
  expect(ui.queryByText('vehicles.garageLoadFailed')).toBeNull();
});
