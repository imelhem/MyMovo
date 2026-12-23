import { afterEach, beforeEach, expect, it, jest } from '@jest/globals';
import {
  act,
  cleanup,
  fireEvent,
  render,
  waitFor,
} from '@testing-library/react-native';
import { Alert, Platform } from 'react-native';
import {
  AttachmentField,
  parseAttachments,
} from '@/components/attachment-field';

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
jest.mock('expo-image', () => ({ Image: 'Image' }));
jest.mock('@/components/theme-scope', () => ({
  get ThemeScope() {
    // eslint-disable-next-line @typescript-eslint/no-require-imports
    return require('react-native').View;
  },
}));
jest.mock('@/context/settings', () => ({
  useAppTheme: () => ({
    palette: {
      foreground: '#fff',
      foregroundMuted: '#aaa',
      brand: '#0ff',
      onBrand: '#000',
    },
  }),
}));
jest.mock('@/i18n/useAppTranslation', () => ({
  useAppTranslation: () => ({ t: (key: string) => key, isRTL: false }),
}));
const mockLibrary = jest.fn<() => Promise<unknown>>();
const mockCamera = jest.fn<() => Promise<unknown>>();
const mockPermission = jest.fn<() => Promise<{ granted: boolean }>>();
const mockSave = jest.fn<(uri: string) => Promise<string>>();
const mockRemove = jest.fn();
jest.mock('expo-image-picker', () => ({
  launchImageLibraryAsync: () => mockLibrary(),
  launchCameraAsync: () => mockCamera(),
  requestCameraPermissionsAsync: () => mockPermission(),
}));
jest.mock('@/utils/photo', () => ({
  saveAttachmentPhoto: (uri: string) => mockSave(uri),
  removeAttachmentPhoto: (uri: string) => mockRemove(uri),
}));
beforeEach(() => {
  (Platform as { OS: string }).OS = 'ios';
  mockLibrary
    .mockReset()
    .mockResolvedValue({ canceled: false, assets: [{ uri: 'temp:receipt' }] });
  mockCamera.mockReset().mockResolvedValue({ canceled: true });
  mockPermission.mockReset().mockResolvedValue({ granted: true });
  mockSave.mockReset().mockImplementation(async (uri) => `file:saved-${uri}`);
  mockRemove.mockClear();
});
afterEach(cleanup);

it('adds every selected photo and keeps existing attachments', async () => {
  mockLibrary.mockResolvedValue({
    canceled: false,
    assets: [{ uri: 'one' }, { uri: 'two' }],
  });
  const onChange = jest.fn();
  const onBusyChange = jest.fn();
  const view = render(
    <AttachmentField
      value={['existing']}
      onChange={onChange}
      onBusyChange={onBusyChange}
    />,
  );
  fireEvent.press(view.getByLabelText('common.attachments.add'));
  await waitFor(() =>
    expect(onChange).toHaveBeenCalledWith([
      'existing',
      'file:saved-one',
      'file:saved-two',
    ]),
  );
  expect(onBusyChange).toHaveBeenCalledWith(true);
  expect(onBusyChange).toHaveBeenLastCalledWith(false);
});
it('cancellation leaves the draft unchanged', async () => {
  mockLibrary.mockResolvedValue({ canceled: true, assets: null });
  const onChange = jest.fn();
  const view = render(<AttachmentField value={[]} onChange={onChange} />);
  await act(async () =>
    fireEvent.press(view.getByLabelText('common.attachments.add')),
  );
  expect(onChange).not.toHaveBeenCalled();
  expect(mockSave).not.toHaveBeenCalled();
});
it('removing a photo does not delete a saved record file before save', () => {
  const onChange = jest.fn();
  const view = render(
    <AttachmentField value={['saved-receipt']} onChange={onChange} />,
  );
  fireEvent.press(view.getByLabelText('common.attachments.remove'));
  expect(onChange).toHaveBeenCalledWith([]);
  expect(mockRemove).not.toHaveBeenCalled();
});
it('camera denial is handled and clears busy state', async () => {
  mockPermission.mockResolvedValue({ granted: false });
  const alert = jest.spyOn(Alert, 'alert').mockImplementation(() => undefined);
  const onBusyChange = jest.fn();
  const view = render(
    <AttachmentField
      value={[]}
      onChange={jest.fn()}
      onBusyChange={onBusyChange}
    />,
  );
  await act(async () =>
    fireEvent.press(view.getByLabelText('common.attachments.takePhoto')),
  );
  expect(mockCamera).not.toHaveBeenCalled();
  expect(alert).toHaveBeenCalledWith(
    'common.permissions.required',
    'common.permissions.cameraAccess',
  );
  expect(onBusyChange).toHaveBeenLastCalledWith(false);
});
it('a copy failure reports an error and does not save broken attachment references', async () => {
  mockSave.mockRejectedValue(new Error('storage full'));
  const alert = jest.spyOn(Alert, 'alert').mockImplementation(() => undefined);
  const onChange = jest.fn();
  const view = render(<AttachmentField value={[]} onChange={onChange} />);
  await act(async () =>
    fireEvent.press(view.getByLabelText('common.attachments.add')),
  );
  expect(onChange).not.toHaveBeenCalled();
  expect(alert).toHaveBeenCalled();
});
it('web opens the library directly without a permission dialog and does not lock on cancellation', async () => {
  (Platform as { OS: string }).OS = 'web';
  mockLibrary.mockImplementation(() => new Promise(() => {}));
  const onBusyChange = jest.fn();
  const view = render(
    <AttachmentField
      value={[]}
      onChange={jest.fn()}
      onBusyChange={onBusyChange}
    />,
  );
  fireEvent.press(view.getByLabelText('common.attachments.add'));
  expect(mockLibrary).toHaveBeenCalledTimes(1);
  expect(mockPermission).not.toHaveBeenCalled();
  expect(onBusyChange).not.toHaveBeenCalled();
});
it('opens a full-size image preview', () => {
  const view = render(
    <AttachmentField value={['receipt']} onChange={jest.fn()} />,
  );
  fireEvent.press(view.getByLabelText('common.attachments.preview'));
  expect(view.getByLabelText('common.close')).toBeTruthy();
});
it('reads JSON arrays, old plain URIs and quoted URIs without duplicates', () => {
  expect(parseAttachments('["a","",null,"a","b"]')).toEqual(['a', 'b']);
  expect(parseAttachments('file:///old.jpg')).toEqual(['file:///old.jpg']);
  expect(parseAttachments('"file:///quoted.jpg"')).toEqual([
    'file:///quoted.jpg',
  ]);
  expect(parseAttachments(null)).toEqual([]);
});

it('saved-record galleries allow preview without editing controls', () => {
  const view = render(<AttachmentField value={['receipt']} readOnly />);
  expect(view.getByLabelText('common.attachments.preview')).toBeTruthy();
  expect(view.queryByLabelText('common.attachments.add')).toBeNull();
  expect(view.queryByLabelText('common.attachments.remove')).toBeNull();
});

const mockDownload = jest
  .fn<() => Promise<string>>()
  .mockResolvedValue('saved');
const mockShare = jest.fn<() => Promise<string>>().mockResolvedValue('shared');
jest.mock('@/utils/attachment-export', () => ({
  downloadAttachment: () => mockDownload(),
  shareAttachment: () => mockShare(),
}));
it('offers download and sharing in read-only attachment views', async () => {
  const ui = render(<AttachmentField value={['file:receipt.jpg']} readOnly />);
  expect(ui.getByLabelText('common.attachments.preview')).toBeTruthy();
  fireEvent.press(ui.getByLabelText('common.attachments.download'));
  await waitFor(() => expect(mockDownload).toHaveBeenCalled());
  await waitFor(() =>
    expect(ui.getByText('common.attachments.downloaded')).toBeTruthy(),
  );
  fireEvent.press(ui.getByLabelText('common.attachments.share'));
  await waitFor(() => expect(mockShare).toHaveBeenCalled());
  expect(ui.queryByLabelText('common.attachments.remove')).toBeNull();
});
