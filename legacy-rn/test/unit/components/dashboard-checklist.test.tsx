import { afterEach, expect, it, jest } from '@jest/globals';
import {
  cleanup,
  fireEvent,
  render,
  waitFor,
} from '@testing-library/react-native';
import { useState } from 'react';
import { ChecklistDetails } from '@/components/record-timeline';
import type { ChecklistRun } from '@/db/checklists';
jest.mock('@expo/vector-icons/Ionicons', () => 'Icon');
jest.mock('@/lib/svg', () => ({ Svg: 'Svg', Line: 'Line' }));
jest.mock('@/context/settings', () => ({
  useAppTheme: () => ({ palette: { teal: '#067', foregroundMuted: '#555' } }),
}));
jest.mock('@/i18n/useAppTranslation', () => ({
  useAppTranslation: () => ({ t: (key: string) => key }),
}));
const original = {
  id: 1,
  items: [{ id: 2, label: 'Check tires', checked: false }],
  notes: null,
} as ChecklistRun;
const persist = jest.fn<(id: number, checked: boolean) => Promise<void>>();
function Harness() {
  const [run, setRun] = useState(original);
  return (
    <ChecklistDetails
      run={run}
      onToggle={async (id, checked) => {
        await persist(id, checked);
        setRun((current) => ({
          ...current,
          items: current.items.map((item) =>
            item.id === id ? { ...item, checked } : item,
          ),
        }));
      }}
    />
  );
}
afterEach(() => {
  cleanup();
  persist.mockReset();
});
it('checks and unchecks an expanded item after each successful save', async () => {
  persist.mockResolvedValue(undefined);
  const ui = render(<Harness />);
  fireEvent.press(ui.getByLabelText('Check tires'));
  await waitFor(() =>
    expect(
      ui.getByLabelText('Check tires').props.accessibilityState.checked,
    ).toBe(true),
  );
  expect(persist).toHaveBeenLastCalledWith(2, true);
  fireEvent.press(ui.getByLabelText('Check tires'));
  await waitFor(() =>
    expect(
      ui.getByLabelText('Check tires').props.accessibilityState.checked,
    ).toBe(false),
  );
  expect(persist).toHaveBeenLastCalledWith(2, false);
});
it('keeps the original state and displays an error when persistence fails', async () => {
  persist.mockRejectedValue(new Error('Save failed'));
  const ui = render(<Harness />);
  fireEvent.press(ui.getByLabelText('Check tires'));
  await waitFor(() =>
    expect(ui.getByText('common.listSelect.saveFailed')).toBeTruthy(),
  );
  expect(
    ui.getByLabelText('Check tires').props.accessibilityState.checked,
  ).toBe(false);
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
