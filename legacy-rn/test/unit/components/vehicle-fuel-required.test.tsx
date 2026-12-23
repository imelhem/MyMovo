import { afterEach, beforeEach, expect, it, jest } from '@jest/globals';
import {
  cleanup,
  fireEvent,
  render,
  waitFor,
} from '@testing-library/react-native';
import GarageVehicleForm from '@/app/vehicle-form';
import OnboardingVehicleForm from '@/app/onboarding/vehicle';
const mockCreate = jest
  .fn<(...args: unknown[]) => Promise<{ id: number }>>()
  .mockResolvedValue({ id: 1 });
const mockBack = jest.fn();
const mockReplace = jest.fn();
const mockComplete = jest
  .fn<() => Promise<void>>()
  .mockResolvedValue(undefined);
jest.mock('expo-sqlite', () => ({ useSQLiteContext: () => ({}) }));
jest.mock('expo-router', () => ({
  useRouter: () => ({ back: mockBack, replace: mockReplace, push: jest.fn() }),
  useLocalSearchParams: () => ({}),
}));
jest.mock('@/db/vehicles', () => ({
  ...jest.requireActual<object>('@/db/vehicles'),
  createVehicle: (...args: unknown[]) => mockCreate(...args),
}));
jest.mock('@/db/safetyChecks', () => ({ syncSafetyChecks: async () => [] }));
jest.mock('@/hooks/useOnboarding', () => ({
  useOnboarding: () => ({ markComplete: mockComplete }),
}));
jest.mock('@/components/driver-select-field', () => ({
  DriverSelectField: () => null,
}));
jest.mock('@/components/onboarding-skip-button', () => ({
  OnboardingSkipButton: () => null,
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
beforeEach(() => {
  jest.clearAllMocks();
});
afterEach(cleanup);
it.each<[string, typeof GarageVehicleForm, string]>([
  ['Garage', GarageVehicleForm, 'vehicles.form.addVehicle'],
  ['Onboarding', OnboardingVehicleForm, 'onboarding.vehicle.create'],
])(
  '%s blocks an empty fuel type and saves after explicit selection',
  async (_name, Screen, saveLabel) => {
    const ui = render(<Screen />);
    fireEvent.changeText(
      ui.getByPlaceholderText('vehicles.form.makePlaceholder'),
      'Test make',
    );
    fireEvent.changeText(
      ui.getByPlaceholderText('vehicles.form.modelPlaceholder'),
      'Test model',
    );
    fireEvent.press(ui.getByText(saveLabel));
    expect(ui.getByText('vehicles.form.fuelTypeRequired')).toBeTruthy();
    expect(mockCreate).not.toHaveBeenCalled();
    fireEvent.press(ui.getByRole('radio', { name: 'Diesel' }));
    fireEvent.press(ui.getByRole('radio', { name: 'Diesel' }));
    expect(
      ui.getByRole('radio', { name: 'Diesel', checked: true }),
    ).toBeTruthy();
    expect(ui.queryByText('vehicles.form.fuelTypeRequired')).toBeNull();
    fireEvent.press(ui.getByText(saveLabel));
    await waitFor(() => expect(mockCreate).toHaveBeenCalledTimes(1));
    expect(mockCreate.mock.calls[0][1]).toEqual(
      expect.objectContaining({ fuelType: 'Diesel' }),
    );
  },
);
