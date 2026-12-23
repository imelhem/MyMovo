import { beforeEach, expect, it, jest } from '@jest/globals';
import { Platform } from 'react-native';
import { downloadAttachment, shareAttachment } from '@/utils/attachment-export';
const mockCopy = jest
  .fn<(...args: unknown[]) => Promise<void>>()
  .mockResolvedValue(undefined);
const mockDelete = jest.fn();
const mockDestination = {
  uri: 'content://export/receipt',
  exists: true,
  delete: mockDelete,
};
const mockCreate = jest.fn(() => mockDestination);
const mockPick = jest
  .fn<() => Promise<unknown>>()
  .mockResolvedValue({ createFile: mockCreate });
const mockShare = jest
  .fn<(...args: unknown[]) => Promise<void>>()
  .mockResolvedValue(undefined);
const mockAvailable = jest.fn<() => Promise<boolean>>().mockResolvedValue(true);
jest.mock('expo-file-system', () => ({
  Directory: { pickDirectoryAsync: () => mockPick() },
  File: class {
    exists = true;
    extension = '.png';
    uri: string;
    constructor(uri: string) {
      this.uri = uri;
    }
    copy(...args: unknown[]) {
      return mockCopy(...args);
    }
  },
}));
jest.mock('expo-sharing', () => ({
  isAvailableAsync: () => mockAvailable(),
  shareAsync: (...args: unknown[]) => mockShare(...args),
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
  (Platform as { OS: string }).OS = 'android';
  mockPick.mockResolvedValue({ createFile: mockCreate });
  mockAvailable.mockResolvedValue(true);
  mockCopy.mockResolvedValue(undefined);
});
it('exports a separate Android copy in the user-selected directory', async () => {
  expect(await downloadAttachment('file:///receipt.png')).toBe('saved');
  expect(mockPick).toHaveBeenCalledTimes(1);
  expect(mockCreate).toHaveBeenCalledWith(
    expect.stringMatching(/^mymovo-attachment-\d+\.png$/),
    'image/png',
  );
  expect(mockCopy).toHaveBeenCalledWith(mockDestination, { overwrite: true });
  expect(mockDelete).not.toHaveBeenCalled();
});
it('cancelling the directory picker does not create a file', async () => {
  mockPick.mockRejectedValue(new Error('ERR_CANCELED'));
  expect(await downloadAttachment('file:///receipt.png')).toBe('cancelled');
  expect(mockCreate).not.toHaveBeenCalled();
});
it('shares the attachment itself with its MIME type', async () => {
  expect(await shareAttachment('file:///receipt.png')).toBe('shared');
  expect(mockShare).toHaveBeenCalledWith('file:///receipt.png', {
    mimeType: 'image/png',
  });
});
it('reports unavailable sharing and uses Save to Files through the iOS share sheet', async () => {
  mockAvailable.mockResolvedValue(false);
  expect(await shareAttachment('file:///receipt.png')).toBe('unavailable');
  expect(mockShare).not.toHaveBeenCalled();
  mockAvailable.mockResolvedValue(true);
  (Platform as { OS: string }).OS = 'ios';
  expect(await downloadAttachment('file:///receipt.png')).toBe('shared');
  expect(mockShare).toHaveBeenCalledTimes(1);
  expect(mockPick).not.toHaveBeenCalled();
});
it('cleans up only the newly exported file after a failed copy', async () => {
  mockCopy.mockRejectedValue(new Error('disk full'));
  await expect(downloadAttachment('file:///receipt.png')).rejects.toThrow(
    'disk full',
  );
  expect(mockDelete).toHaveBeenCalledTimes(1);
});
