import { beforeEach, afterEach, expect, it, jest } from '@jest/globals';
import {
  fireEvent,
  render,
  waitFor,
  cleanup,
} from '@testing-library/react-native';
import { Pressable, Text, TextInput } from 'react-native';
import { useState } from 'react';
import { useInactiveVehicleGuard } from '@/hooks/useInactiveVehicleGuard';
import { migratedDatabase, seedVehicle } from '../../support/factory';
import {
  closeTestDatabase,
  type TestDatabase,
} from '../../support/sqlite-adapter';
import { getVehicleById } from '@/db/vehicles';
let mockDb: TestDatabase;
let vehicleId: number;
const mockBack = jest.fn();
jest.mock('expo-sqlite', () => ({ useSQLiteContext: () => mockDb }));
jest.mock('expo-router', () => ({ useRouter: () => ({ back: mockBack }) }));
jest.mock('@/components/theme-scope', () => ({ ThemeScope: 'View' }));
jest.mock('@expo/vector-icons/Ionicons', () => 'Icon');
jest.mock('@/context/settings', () => ({
  useAppTheme: () => ({ palette: { brand: '#067' } }),
}));
jest.mock('@/i18n/useAppTranslation', () => ({
  useAppTranslation: () => ({ t: (key: string) => key }),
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
function Harness({ id, adding = true }: { id: number; adding?: boolean }) {
  const { inactiveVehicleDialog, ensureVehicleActive } =
    useInactiveVehicleGuard(id, adding);
  const [draft, setDraft] = useState('');
  const [saved, setSaved] = useState(0);
  return (
    <>
      {inactiveVehicleDialog}
      <TextInput
        accessibilityLabel="Draft"
        value={draft}
        onChangeText={setDraft}
      />
      <Pressable
        onPress={() =>
          void ensureVehicleActive().then((allowed) => {
            if (allowed) setSaved((count) => count + 1);
          })
        }
      >
        <Text>Save</Text>
      </Pressable>
      <Text testID="saved">{saved}</Text>
    </>
  );
}
beforeEach(async () => {
  mockDb = await migratedDatabase();
  vehicleId = await seedVehicle(mockDb);
  await mockDb.runAsync(
    'UPDATE vehicles SET is_active=0 WHERE id=?',
    vehicleId,
  );
  mockBack.mockClear();
});
afterEach(async () => {
  cleanup();
  await closeTestDatabase(mockDb);
});
it('blocks a new record until explicit activation and preserves the draft', async () => {
  const ui = render(<Harness id={vehicleId} />);
  await waitFor(() =>
    expect(ui.getByText('vehicles.inactiveLogging.title')).toBeTruthy(),
  );
  fireEvent.changeText(ui.getByLabelText('Draft'), 'Unsaved receipt details');
  fireEvent.press(ui.getByText('Save'));
  await waitFor(() => expect(ui.getByTestId('saved').props.children).toBe(0));
  expect((await getVehicleById(mockDb, vehicleId))?.isActive).toBe(false);
  fireEvent.press(ui.getByText('vehicles.inactiveLogging.enable'));
  await waitFor(async () =>
    expect((await getVehicleById(mockDb, vehicleId))?.isActive).toBe(true),
  );
  expect(ui.getByLabelText('Draft').props.value).toBe(
    'Unsaved receipt details',
  );
  fireEvent.press(ui.getByText('Save'));
  await waitFor(() => expect(ui.getByTestId('saved').props.children).toBe(1));
});
it('Close leaves the form without activating the vehicle or saving', async () => {
  const ui = render(<Harness id={vehicleId} />);
  await waitFor(() =>
    expect(ui.getByText('vehicles.inactiveLogging.title')).toBeTruthy(),
  );
  fireEvent.press(ui.getByText('common.close'));
  expect(mockBack).toHaveBeenCalledTimes(1);
  expect((await getVehicleById(mockDb, vehicleId))?.isActive).toBe(false);
  expect(ui.getByTestId('saved').props.children).toBe(0);
});
it('keeps historical log editing available for an inactive vehicle', async () => {
  const ui = render(<Harness id={vehicleId} adding={false} />);
  fireEvent.press(ui.getByText('Save'));
  await waitFor(() => expect(ui.getByTestId('saved').props.children).toBe(1));
  expect((await getVehicleById(mockDb, vehicleId))?.isActive).toBe(false);
});

it('explains a missing vehicle and blocks saving without offering activation', async () => {
  await mockDb.runAsync('DELETE FROM vehicles WHERE id = ?', vehicleId);
  const ui = render(<Harness id={vehicleId} />);
  await waitFor(() =>
    expect(ui.getByText('vehicles.inactiveLogging.missing')).toBeTruthy(),
  );
  expect(ui.queryByText('vehicles.inactiveLogging.enable')).toBeNull();
  fireEvent.press(ui.getByText('Save'));
  await waitFor(() => expect(ui.getByTestId('saved').props.children).toBe(0));
});
