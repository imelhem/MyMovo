import { afterEach, beforeEach, expect, it, jest } from '@jest/globals';
import {
  act,
  renderHook,
  cleanup,
  fireEvent,
  render,
  waitFor,
} from '@testing-library/react-native';
import OnboardingVehicleForm from '@/app/onboarding/vehicle';
import WelcomeScreen from '@/app/onboarding/welcome';
import { initializeDatabaseForStartup } from '@/db/startup';
import { getVehicles } from '@/db/vehicles';
import { loadSettings, DEFAULT_SETTINGS } from '@/db/settings';
import { useOnboarding } from '@/hooks/useOnboarding';
import AsyncStorage from '@react-native-async-storage/async-storage';
import {
  openTestDatabase,
  closeTestDatabase,
  type TestDatabase,
} from '../../support/sqlite-adapter';
let mockDb: TestDatabase;
const mockPush = jest.fn();
const mockBack = jest.fn();
const mockReplace = jest.fn();
jest.mock('expo-sqlite', () => ({ useSQLiteContext: () => mockDb }));
jest.mock('expo-router', () => ({
  useRouter: () => ({ back: mockBack, replace: mockReplace, push: mockPush }),
  useLocalSearchParams: () => ({}),
}));
jest.mock('@/components/driver-select-field', () => ({
  DriverSelectField: () => null,
}));
jest.mock('@/lib/nativewind-interop', () => ({}));
jest.mock('@expo/vector-icons/Ionicons', () => 'Icon');
jest.mock('expo-image', () => ({ Image: 'Image' }));
jest.mock('@/utils/format', () => ({
  fuelTypeLabel: (value: string) => value,
  odometerUnitSuffix: () => 'km',
}));
jest.mock('@/context/settings', () => ({
  useAppTheme: () => ({
    palette: {
      card: '#fff',
      backgroundElevated: '#eee',
      foreground: '#111',
      foregroundMuted: '#555',
      brand: '#067',
      border: '#ddd',
      onBrand: '#fff',
    },
  }),
}));
jest.mock('@/i18n/useAppTranslation', () => ({
  useAppTranslation: () => ({ t: (key: string) => key, isRTL: false }),
}));
jest.mock('react-native-safe-area-context', () => ({
  get SafeAreaView() {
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

beforeEach(async () => {
  jest.clearAllMocks();
  await AsyncStorage.clear();
  mockDb = openTestDatabase();
  await initializeDatabaseForStartup(mockDb);
  const hook = renderHook(() => useOnboarding());
  await act(async () => {
    await hook.result.current.reset();
  });
  hook.unmount();
});
afterEach(async () => {
  await cleanup();
  closeTestDatabase(mockDb);
});

it('initializes an empty install with usable defaults and no sample user records', async () => {
  expect(await loadSettings(mockDb)).toEqual(DEFAULT_SETTINGS);
  expect(await getVehicles(mockDb)).toEqual([]);
  for (const table of [
    'fuel_logs',
    'expenses',
    'maintenance_records',
    'reminders',
    'incomes',
    'routes',
  ]) {
    expect(
      await mockDb.getFirstAsync(`SELECT COUNT(*) AS c FROM ${table}`),
    ).toEqual({ c: 0 });
  }
  expect(
    await mockDb.getFirstAsync('SELECT COUNT(*) AS c FROM checklist_templates'),
  ).toEqual({ c: 4 });
  expect(
    await mockDb.getFirstAsync('SELECT COUNT(*) AS c FROM reminder_templates'),
  ).toEqual({ c: 6 });
  expect(
    await mockDb.getFirstAsync(
      "SELECT COUNT(*) AS c FROM users WHERE role = 'owner' AND pin IS NULL",
    ),
  ).toEqual({ c: 1 });
});

it('loads the fresh-install welcome screen and continues to language selection', async () => {
  const ui = render(<WelcomeScreen />);
  await waitFor(() =>
    expect(ui.getByText('onboarding.welcome.title')).toBeTruthy(),
  );
  expect(ui.getByText('onboarding.welcome.intro')).toBeTruthy();
  await fireEvent.press(ui.getByText('onboarding.welcome.continue'));
  expect(mockPush).toHaveBeenCalledWith('/onboarding/language');
  expect(await AsyncStorage.getItem('vehico_onboarding_completed')).toBeNull();
});

it('skipping vehicle setup completes onboarding without creating a vehicle', async () => {
  const gate = renderHook(() => useOnboarding());
  const ui = render(<OnboardingVehicleForm />);
  await act(async () => {
    await fireEvent.press(
      ui.getByRole('button', { name: 'onboarding.vehicle.skip' }),
    );
  });
  await waitFor(() => expect(mockReplace).toHaveBeenCalledWith('/(tabs)'));
  expect(await getVehicles(mockDb)).toEqual([]);
  expect(gate.result.current.completed).toBe(true);
  expect(await AsyncStorage.getItem('vehico_onboarding_completed')).toBe('1');
});

it('validates then creates the first vehicle, persists completion and preserves it on next boot', async () => {
  const gate = renderHook(() => useOnboarding());
  const ui = render(<OnboardingVehicleForm />);
  await act(async () => {
    await fireEvent.press(ui.getByText('onboarding.vehicle.create'));
  });
  expect(ui.getByText('vehicles.form.makeRequired')).toBeTruthy();
  expect(mockReplace).not.toHaveBeenCalled();
  expect(await getVehicles(mockDb)).toEqual([]);
  await fireEvent.changeText(
    ui.getByPlaceholderText('vehicles.form.makePlaceholder'),
    'Toyota',
  );
  await fireEvent.changeText(
    ui.getByPlaceholderText('vehicles.form.modelPlaceholder'),
    'Corolla',
  );
  await fireEvent.press(ui.getByRole('radio', { name: 'Diesel' }));
  await act(async () => {
    await fireEvent.press(ui.getByText('onboarding.vehicle.create'));
  });
  await waitFor(() => expect(mockReplace).toHaveBeenCalledWith('/(tabs)'));
  const vehicles = await getVehicles(mockDb);
  expect(vehicles).toHaveLength(1);
  expect(vehicles[0]).toEqual(
    expect.objectContaining({
      make: 'Toyota',
      model: 'Corolla',
      fuelType: 'Diesel',
    }),
  );
  expect(await AsyncStorage.getItem('vehico_onboarding_completed')).toBe('1');
  ui.unmount();
  await initializeDatabaseForStartup(mockDb);
  expect(await getVehicles(mockDb)).toEqual(vehicles);
  await act(async () => {
    await gate.result.current.refresh();
  });
  expect(gate.result.current.completed).toBe(true);
});
