import { afterEach, expect, it, jest } from '@jest/globals';
import { cleanup, fireEvent, render } from '@testing-library/react-native';
import { ReminderCard } from '@/components/reminder-card';
import type { Reminder } from '@/db/reminders';

jest.mock('react-native/Libraries/Utilities/Platform', () => ({
  __esModule: true,
  default: {
    OS: 'ios',
    isTV: false,
    Version: 30,
    isTesting: true,
    select: (spec: Record<string, unknown>) =>
      spec.ios ?? spec.native ?? spec.default,
  },
}));
jest.mock('@expo/vector-icons/Ionicons', () => 'Icon');
jest.mock('@/context/settings', () => ({
  useAppTheme: () => ({
    palette: {
      foreground: '#fff',
      foregroundMuted: '#aaa',
      live: '#0f0',
      amber: '#ff0',
      danger: '#f00',
    },
  }),
}));
jest.mock('@/i18n/useAppTranslation', () => ({
  useAppTranslation: () => ({ t: (key: string) => key, isRTL: false }),
}));
afterEach(cleanup);
const reminder = {
  id: 1,
  vehicleId: 2,
  title: 'Oil change',
  kind: 'maintenance',
  status: 'pending',
  dueOdometer: 1000,
  dueDate: null,
  description: null,
  frequencyType: null,
} as Reminder;
it('keeps editing and logging as separate actions', () => {
  const onEdit = jest.fn();
  const onLog = jest.fn();
  const view = render(
    <ReminderCard
      reminder={reminder}
      odometer={100}
      onPress={onEdit}
      onLog={onLog}
    />,
  );
  fireEvent.press(view.getByLabelText('maintenance.card.logReminder'));
  expect(onLog).toHaveBeenCalledTimes(1);
  expect(onEdit).not.toHaveBeenCalled();
  fireEvent.press(view.getByText('Oil change'));
  expect(onEdit).toHaveBeenCalledTimes(1);
  expect(onLog).toHaveBeenCalledTimes(1);
});
it('hides the log action when logging is not permitted', () => {
  const view = render(
    <ReminderCard reminder={reminder} odometer={100} onPress={jest.fn()} />,
  );
  expect(view.queryByText('maintenance.card.openForm')).toBeNull();
});
