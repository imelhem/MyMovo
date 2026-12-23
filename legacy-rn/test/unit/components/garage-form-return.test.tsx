import { afterEach, expect, it, jest } from '@jest/globals';
import {
  cleanup,
  fireEvent,
  render,
  waitFor,
  act,
} from '@testing-library/react-native';
import IncomeForm from '@/app/income-form';
import {
  registerGarageSelection,
  resolveGarageSelection,
  cancelGarageSelection,
} from '@/lib/garage-selection';
import type { Vehicle } from '@/db/vehicles';
const mockDb = {};
const mockRouter = { back: jest.fn(), push: jest.fn() };
const mockParams = { vehicleId: '1' };
const mockFirst = {
  id: 1,
  name: 'First',
  odometerUnit: 'km',
  odometer: 100,
} as Vehicle;
const mockNew = {
  id: 2,
  name: 'New car',
  odometerUnit: 'km',
  odometer: 900,
} as Vehicle;
let mockOnSelect: (id: number, vehicle?: Vehicle) => void;
jest.mock('expo-sqlite', () => ({ useSQLiteContext: () => mockDb }));
jest.mock('expo-router', () => ({
  useRouter: () => mockRouter,
  useLocalSearchParams: () => mockParams,
}));
jest.mock('@/db/vehicles', () => ({
  getVehicles: async () => [mockFirst],
  getPrimaryVehicle: async () => mockFirst,
  getLatestOdometerReading: async (_db: unknown, id: number) =>
    id === 1 ? 100 : 900,
}));
jest.mock('@/db/settings', () => ({
  getLastVehicleId: async () => 1,
  setLastVehicleId: async () => {},
}));
jest.mock('@/db/routes', () => ({ getRoutes: async () => [] }));
jest.mock('@/db/lists', () => ({ getListItems: async () => [] }));
jest.mock('@/hooks/useLogValidation', () => ({
  useLogValidation: () => ({
    validateLog: async () => true,
    validationDialog: null,
  }),
}));
jest.mock('@/components/vehicle-dropdown', () => ({
  VehicleDropdown: ({
    onSelect,
    selectedId,
  }: {
    onSelect: typeof mockOnSelect;
    selectedId: number;
  }) => {
    mockOnSelect = onSelect;
    const { Text } =
      jest.requireActual<typeof import('react-native')>('react-native');
    return <Text testID="selected">{selectedId}</Text>;
  },
}));
jest.mock('@/components/attachment-field', () => ({
  parseAttachments: () => [],
  AttachmentField: ({
    value,
    onChange,
  }: {
    value: string[];
    onChange: (value: string[]) => void;
  }) => {
    const { Text, Pressable } =
      jest.requireActual<typeof import('react-native')>('react-native');
    return (
      <Pressable onPress={() => onChange(['receipt.jpg'])}>
        <Text testID="attachments">{value.join(',') || 'Add receipt'}</Text>
      </Pressable>
    );
  },
}));
jest.mock('@/components/list-select-field', () => ({
  ListSelectField: () => null,
}));
jest.mock('@/components/date-field', () => ({ DateField: () => null }));
jest.mock('@/components/time-field', () => ({ TimeField: () => null }));
jest.mock('@/components/theme-scope', () => ({ ThemeScope: 'View' }));
jest.mock('@expo/vector-icons/Ionicons', () => 'Icon');
jest.mock('@/context/settings', () => ({
  useSettingsSnapshot: () => ({}),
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
afterEach(cleanup);
it('returns a newly created Garage car to the existing income draft without clearing amount, description or receipt', async () => {
  const ui = render(<IncomeForm />);
  await waitFor(() =>
    expect(ui.getByTestId('selected').props.children).toBe(1),
  );
  fireEvent.changeText(ui.getByPlaceholderText('e.g. 850'), '475');
  fireEvent.changeText(
    ui.getByPlaceholderText('maintenance.income.descriptionPlaceholder'),
    'Airport trip',
  );
  fireEvent.press(ui.getByTestId('attachments'));
  const request = registerGarageSelection((vehicle) =>
    mockOnSelect(vehicle.id, vehicle),
  );
  await act(async () => {
    expect(resolveGarageSelection(request, mockNew)).toBe(true);
  });
  await waitFor(() =>
    expect(ui.getByTestId('selected').props.children).toBe(2),
  );
  expect(ui.getByPlaceholderText('e.g. 850').props.value).toBe('475');
  expect(
    ui.getByPlaceholderText('maintenance.income.descriptionPlaceholder').props
      .value,
  ).toBe('Airport trip');
  expect(ui.getByTestId('attachments').props.children).toBe('receipt.jpg');
  expect(ui.getByPlaceholderText('e.g. 45000').props.value).toBe('901');
  expect(resolveGarageSelection(request, mockFirst)).toBe(false);
});
it('cancelling a Garage request leaves the original form untouched', () => {
  const callback = jest.fn();
  const id = registerGarageSelection(callback);
  cancelGarageSelection(id);
  expect(resolveGarageSelection(id, mockNew)).toBe(false);
  expect(callback).not.toHaveBeenCalled();
});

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
jest.mock('@/utils/format', () => ({
  formatKm: (value: number) => `${value} km`,
}));

jest.mock('@/hooks/useInactiveVehicleGuard', () => ({
  useInactiveVehicleGuard: () => ({
    ensureVehicleActive: async () => true,
    inactiveVehicleDialog: null,
  }),
}));
