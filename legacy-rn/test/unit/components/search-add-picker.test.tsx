import {
  afterEach,
  beforeEach,
  describe,
  expect,
  it,
  jest,
} from '@jest/globals';
import {
  act,
  cleanup,
  fireEvent,
  render,
  waitFor,
} from '@testing-library/react-native';
import { useState } from 'react';
import { Text } from 'react-native';
import { ListSelectField } from '@/components/list-select-field';
import { MultiTypeModal } from '@/components/multi-type-modal';
import type { ListCategory, ListItem } from '@/db/lists';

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
jest.mock('@/components/theme-scope', () => ({
  get ThemeScope() {
    // Resolve lazily because this mock is hoisted before React Native loads.
    // eslint-disable-next-line @typescript-eslint/no-require-imports
    return require('react-native').View;
  },
}));
jest.mock('@/context/settings', () => ({
  useAppTheme: () => ({
    palette: {
      foreground: '#fff',
      foregroundMuted: '#aaa',
      brand: '#00e5ff',
      onBrand: '#000',
    },
  }),
}));
jest.mock('@/i18n/useAppTranslation', () => ({
  useAppTranslation: () => ({ t: (key: string) => key, isRTL: false }),
}));
const mockDb = {};
jest.mock('expo-sqlite', () => ({ useSQLiteContext: () => mockDb }));
let mockItems: ListItem[] = [];
const mockCreate = jest.fn<(category: ListCategory, name: string) => void>();
jest.mock('@/db/lists', () => ({
  getListItems: async (_db: unknown, category: ListCategory) =>
    mockItems.filter((item) => item.category === category),
  addListItem: async (_db: unknown, category: ListCategory, name: string) => {
    mockCreate(category, name);
    const item = { id: 100 + mockItems.length, category, name, createdAt: '' };
    mockItems.push(item);
    return item;
  },
}));

beforeEach(() => {
  mockItems = [
    { id: 1, category: 'payment_method', name: 'Cash', createdAt: '' },
    { id: 2, category: 'payment_method', name: 'Credit card', createdAt: '' },
    { id: 3, category: 'service_type', name: 'Oil change', createdAt: '' },
    { id: 4, category: 'service_type', name: 'Tires', createdAt: '' },
  ];
  mockCreate.mockClear();
});
afterEach(cleanup);

function SingleHarness() {
  const [id, setId] = useState<number | null>(null);
  const [name, setName] = useState('');
  return (
    <>
      <ListSelectField
        label="Payment method"
        listCategory="payment_method"
        valueId={id}
        onChange={(next, item) => {
          setId(next);
          setName(item?.name ?? '');
        }}
      />
      <Text testID="saved-name">{name}</Text>
    </>
  );
}

async function openSingle() {
  const view = render(<SingleHarness />);
  fireEvent.press(view.getByLabelText('Payment method'));
  await waitFor(() => expect(view.getByText('Cash')).toBeTruthy());
  return view;
}

const inputLabel = 'common.listSelect.searchOrAddFor';

describe('one field searches, selects and adds', () => {
  it('filters the available items using the only input', async () => {
    const view = await openSingle();
    expect(view.getAllByLabelText(inputLabel)).toHaveLength(1);
    fireEvent.changeText(view.getByLabelText(inputLabel), 'cred');
    expect(view.getByText('Credit card')).toBeTruthy();
    expect(view.queryByText('Cash')).toBeNull();
    await act(async () => {
      fireEvent.press(view.getByRole('radio', { name: 'Credit card' }));
    });
    expect(view.getByTestId('saved-name').props.children).toBe('Credit card');
    expect(mockCreate).not.toHaveBeenCalled();
  });

  it('Enter selects an existing match regardless of case or whitespace', async () => {
    const view = await openSingle();
    fireEvent.changeText(view.getByLabelText(inputLabel), '  cAsH  ');
    fireEvent(view.getByLabelText(inputLabel), 'submitEditing', {
      preventDefault: jest.fn(),
      stopPropagation: jest.fn(),
    });
    await waitFor(() =>
      expect(view.getByTestId('saved-name').props.children).toBe('Cash'),
    );
    expect(mockCreate).not.toHaveBeenCalled();
  });

  it.each(['enter', 'plus'])(
    '%s creates and selects a new item, delivering its name to the parent',
    async (method) => {
      const view = await openSingle();
      fireEvent.changeText(
        view.getByLabelText(inputLabel),
        '  Fleet   account  ',
      );
      if (method === 'enter')
        fireEvent(view.getByLabelText(inputLabel), 'submitEditing', {
          preventDefault: jest.fn(),
          stopPropagation: jest.fn(),
        });
      else fireEvent.press(view.getByLabelText('common.listSelect.addNewFor'));
      await waitFor(() =>
        expect(view.getByTestId('saved-name').props.children).toBe(
          'Fleet account',
        ),
      );
      expect(mockCreate).toHaveBeenCalledWith(
        'payment_method',
        'Fleet account',
      );
      expect(mockCreate).toHaveBeenCalledTimes(1);
    },
  );

  it('reuses a matching item added since the modal loaded', async () => {
    const view = await openSingle();
    mockItems.push({
      id: 5,
      category: 'payment_method',
      name: 'Voucher',
      createdAt: '',
    });
    fireEvent.changeText(view.getByLabelText(inputLabel), 'voucher');
    fireEvent(view.getByLabelText(inputLabel), 'submitEditing', {
      preventDefault: jest.fn(),
      stopPropagation: jest.fn(),
    });
    await waitFor(() =>
      expect(view.getByTestId('saved-name').props.children).toBe('Voucher'),
    );
    expect(mockCreate).not.toHaveBeenCalled();
  });

  it('ignores repeated submissions while creation is in progress', async () => {
    const view = await openSingle();
    fireEvent.changeText(view.getByLabelText(inputLabel), 'Voucher');
    fireEvent(view.getByLabelText(inputLabel), 'submitEditing', {
      preventDefault: jest.fn(),
      stopPropagation: jest.fn(),
    });
    fireEvent(view.getByLabelText(inputLabel), 'submitEditing', {
      preventDefault: jest.fn(),
      stopPropagation: jest.fn(),
    });
    await waitFor(() =>
      expect(view.getByTestId('saved-name').props.children).toBe('Voucher'),
    );
    expect(mockCreate).toHaveBeenCalledTimes(1);
  });
});

it('multi-select filters with the same input and Enter does not remove a selected match', async () => {
  const onToggle = jest.fn();
  const onAdded = jest.fn();
  const view = render(
    <MultiTypeModal
      visible
      title="Service type"
      listCategory="service_type"
      selected={['Oil change']}
      onToggle={onToggle}
      onAdded={onAdded}
      onClose={jest.fn()}
    />,
  );
  await waitFor(() => expect(view.getByText('Tires')).toBeTruthy());
  fireEvent.changeText(view.getByLabelText(inputLabel), 'OIL CHANGE');
  expect(view.queryByText('Tires')).toBeNull();
  fireEvent(view.getByLabelText(inputLabel), 'submitEditing', {
    preventDefault: jest.fn(),
    stopPropagation: jest.fn(),
  });
  await waitFor(() =>
    expect(view.getByLabelText(inputLabel).props.value).toBe(''),
  );
  expect(onToggle).not.toHaveBeenCalled();
  expect(onAdded).not.toHaveBeenCalled();
  expect(mockCreate).not.toHaveBeenCalled();
  fireEvent.changeText(view.getByLabelText(inputLabel), 'Wheel alignment');
  fireEvent(view.getByLabelText(inputLabel), 'submitEditing', {
    preventDefault: jest.fn(),
    stopPropagation: jest.fn(),
  });
  await waitFor(() => expect(onAdded).toHaveBeenCalledWith('Wheel alignment'));
});
