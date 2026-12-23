import { expect, it, jest } from '@jest/globals';
import { fireEvent, render, waitFor } from '@testing-library/react-native';
import VehicleDetailsScreen from '@/app/vehicle/[id]';
import { getVehicleById } from '@/db/vehicles';
import type { Vehicle } from '@/db/vehicles';

jest.mock('react-native/Libraries/Utilities/Platform', () => ({
  __esModule: true,
  default: {
    OS: 'android',
    isTV: false,
    Version: 35,
    select: (spec: Record<string, unknown>) => spec.android ?? spec.default,
  },
}));
let mockParams: { id: string; source?: string } = { id: '6' };
const mockBack = jest.fn();
const mockReplace = jest.fn();
let mockCanGoBack = true;

jest.mock('expo-router', () => ({
  useLocalSearchParams: () => mockParams,
  useRouter: () => ({
    back: mockBack,
    replace: mockReplace,
    canGoBack: () => mockCanGoBack,
    push: jest.fn(),
  }),
  useFocusEffect: (callback: () => void | (() => void)) => {
    const React = jest.requireActual<typeof import('react')>('react');
    React.useEffect(callback, [callback]);
  },
}));
jest.mock('expo-sqlite', () => ({ useSQLiteContext: () => null }));
jest.mock('expo-image', () => ({ Image: 'ExpoImage' }));
jest.mock('@expo/vector-icons/Ionicons', () => 'Icon');
jest.mock('@/db/vehicles', () => ({
  getVehicleById: jest.fn(),
  getVehicleDriverNames: async () => [],
  displayName: () => 'Widget car',
  isDieselFuel: () => false,
}));
jest.mock('@/db/drivers', () => ({ getDriverById: jest.fn() }));
jest.mock('@/utils/photo', () => ({
  saveVehiclePhoto: jest.fn(),
  removeVehiclePhoto: jest.fn(),
}));
jest.mock('@/utils/format', () => ({
  formatDateForDisplay: (value: string) => value,
}));
jest.mock('@/hooks/useVehicleDeletion', () => ({
  useVehicleDeletion: () => ({
    requestDelete: jest.fn(),
    deletionDialog: null,
  }),
}));
jest.mock('@/components/vehicle-identity-board', () => ({
  VehicleIdentityBoard: () => null,
}));
jest.mock('@/context/settings', () => ({
  useAppTheme: () => ({ palette: { backgroundElevated: '#E5ECEE' } }),
}));
jest.mock('@/i18n/useAppTranslation', () => ({
  useAppTranslation: () => ({ t: (key: string) => key }),
}));
jest.mock('react-native-safe-area-context', () => ({
  get SafeAreaView() {
    return jest.requireActual<typeof import('react-native')>('react-native')
      .View;
  },
}));

it('loads the routed vehicle photo into a nonzero native preview beside its change action', async () => {
  jest.mocked(getVehicleById).mockResolvedValue({
    id: 6,
    photoUri: 'file:///vehicle-photos/car-6.jpg',
    isActive: true,
  } as Vehicle);
  const ui = render(<VehicleDetailsScreen />);
  await waitFor(() => expect(ui.getByLabelText('Widget car')).toBeTruthy());
  const photo = ui.getByLabelText('Widget car');
  expect(getVehicleById).toHaveBeenCalledWith(null, 6);
  expect(photo.props.source).toBe('file:///vehicle-photos/car-6.jpg');
  expect(photo.props.style).toEqual(
    expect.objectContaining({ width: '100%', height: expect.any(Number) }),
  );
  expect(photo.props.style.height).toBeGreaterThan(0);
  expect(photo.props.contentFit).toBe('contain');
  expect(
    ui.getByRole('button', { name: 'vehicles.form.changePhoto' }),
  ).toBeTruthy();
  ui.unmount();
});

it('offers Add photo when the routed vehicle has no image', async () => {
  jest
    .mocked(getVehicleById)
    .mockResolvedValue({ id: 6, photoUri: null, isActive: true } as Vehicle);
  const ui = render(<VehicleDetailsScreen />);
  await waitFor(() =>
    expect(
      ui.getByRole('button', { name: 'vehicles.form.addPhoto' }),
    ).toBeTruthy(),
  );
  expect(ui.queryByLabelText('Widget car')).toBeNull();
  ui.unmount();
});

it.each([
  ['widget', true, '/'],
  ['widget', false, '/'],
  [undefined, false, '/'],
  [undefined, true, null],
])(
  'closes vehicle details from %s with back history %s',
  async (source, canGoBack, destination) => {
    mockParams = { id: '6', source };
    mockCanGoBack = canGoBack;
    mockBack.mockClear();
    mockReplace.mockClear();
    jest
      .mocked(getVehicleById)
      .mockResolvedValue({ id: 6, photoUri: null, isActive: true } as Vehicle);
    const ui = render(<VehicleDetailsScreen />);
    await waitFor(() =>
      expect(ui.getByRole('button', { name: 'common.close' })).toBeTruthy(),
    );
    fireEvent.press(ui.getByRole('button', { name: 'common.close' }));
    if (destination) {
      expect(mockReplace).toHaveBeenCalledWith(destination);
      expect(mockBack).not.toHaveBeenCalled();
    } else {
      expect(mockBack).toHaveBeenCalledTimes(1);
      expect(mockReplace).not.toHaveBeenCalled();
    }
    ui.unmount();
  },
);
