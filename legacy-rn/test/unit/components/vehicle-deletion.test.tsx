import { afterEach, beforeEach, expect, it, jest } from '@jest/globals';
import {
  act,
  cleanup,
  fireEvent,
  render,
  waitFor,
} from '@testing-library/react-native';
import { Pressable, Text } from 'react-native';
import { useVehicleDeletion } from '@/hooks/useVehicleDeletion';
import {
  getVehicleById,
  vehicleRecordCount,
  type Vehicle,
} from '@/db/vehicles';
import { createIncome } from '@/db/incomes';
import { createReminder } from '@/db/reminders';
import { createRoute } from '@/db/routes';
import { migratedDatabase, seedVehicle } from '../../support/factory';
import {
  closeTestDatabase,
  type TestDatabase,
} from '../../support/sqlite-adapter';
let mockDb: TestDatabase;
let vehicle: Vehicle;
const onDeleted = jest.fn<() => void>();
jest.mock('expo-sqlite', () => ({ useSQLiteContext: () => mockDb }));
jest.mock('@/utils/photo', () => ({ removeVehiclePhoto: jest.fn() }));
jest.mock('@/i18n/useAppTranslation', () => ({
  useAppTranslation: () => ({ t: (key: string) => key }),
}));
jest.mock('@/components/theme-scope', () => ({
  get ThemeScope() {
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
function Harness() {
  const { requestDelete, deletionDialog } = useVehicleDeletion(onDeleted);
  return (
    <>
      {deletionDialog}
      <Pressable onPress={() => requestDelete(vehicle)}>
        <Text>Delete test vehicle</Text>
      </Pressable>
    </>
  );
}
beforeEach(async () => {
  mockDb = await migratedDatabase();
  vehicle = (await getVehicleById(mockDb, await seedVehicle(mockDb)))!;
  onDeleted.mockClear();
});
afterEach(async () => {
  cleanup();
  await closeTestDatabase(mockDb);
});
it('requires a second confirmation before deleting a vehicle with income logs', async () => {
  await createIncome(mockDb, {
    vehicleId: vehicle.id,
    date: '2026-10-27',
    source: 'Client',
    amount: 10,
  });
  const ui = render(<Harness />);
  fireEvent.press(ui.getByText('Delete test vehicle'));
  fireEvent.press(ui.getByRole('button', { name: 'vehicles.deleteVehicle' }));
  await waitFor(() =>
    expect(ui.getByText('vehicles.deleteConfirmAgain')).toBeTruthy(),
  );
  expect(await getVehicleById(mockDb, vehicle.id)).not.toBeNull();
  expect(onDeleted).not.toHaveBeenCalled();
  fireEvent.press(ui.getByText('vehicles.deleteAllRecords'));
  await waitFor(() => expect(onDeleted).toHaveBeenCalledTimes(1));
  expect(await getVehicleById(mockDb, vehicle.id)).toBeNull();
});
it('cancel on the second prompt preserves the vehicle and its records', async () => {
  await createReminder(mockDb, {
    vehicleId: vehicle.id,
    title: 'Test reminder',
  });
  const ui = render(<Harness />);
  fireEvent.press(ui.getByText('Delete test vehicle'));
  fireEvent.press(ui.getByRole('button', { name: 'vehicles.deleteVehicle' }));
  await waitFor(() =>
    expect(ui.getByText('vehicles.deleteConfirmAgain')).toBeTruthy(),
  );
  fireEvent.press(ui.getByText('common.cancel'));
  await act(async () => {});
  expect(await getVehicleById(mockDb, vehicle.id)).not.toBeNull();
  expect(await vehicleRecordCount(mockDb, vehicle.id)).toBe(1);
  expect(onDeleted).not.toHaveBeenCalled();
});
it('deletes an empty vehicle with the normal confirmation', async () => {
  const ui = render(<Harness />);
  fireEvent.press(ui.getByText('Delete test vehicle'));
  fireEvent.press(ui.getByRole('button', { name: 'vehicles.deleteVehicle' }));
  await waitFor(() => expect(onDeleted).toHaveBeenCalledTimes(1));
  expect(await getVehicleById(mockDb, vehicle.id)).toBeNull();
});
it('checks the count again if a record was added during confirmation', async () => {
  await createReminder(mockDb, {
    vehicleId: vehicle.id,
    title: 'First reminder',
  });
  const ui = render(<Harness />);
  fireEvent.press(ui.getByText('Delete test vehicle'));
  fireEvent.press(ui.getByRole('button', { name: 'vehicles.deleteVehicle' }));
  await waitFor(() =>
    expect(ui.getByText('vehicles.deleteConfirmAgain')).toBeTruthy(),
  );
  await createRoute(mockDb, {
    vehicleId: vehicle.id,
    routeType: 'trip',
    distance: 5,
  });
  fireEvent.press(ui.getByText('vehicles.deleteAllRecords'));
  await waitFor(() =>
    expect(
      ui.getByRole('button', { name: 'vehicles.deleteAllRecords' }).props
        .accessibilityState?.disabled,
    ).toBe(false),
  );
  expect(await getVehicleById(mockDb, vehicle.id)).not.toBeNull();
  expect(onDeleted).not.toHaveBeenCalled();
  fireEvent.press(ui.getByText('vehicles.deleteAllRecords'));
  await waitFor(() => expect(onDeleted).toHaveBeenCalledTimes(1));
});
