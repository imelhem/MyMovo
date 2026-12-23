import { expect, it, jest } from '@jest/globals';
import { shareReportPdf } from '@/utils/share-report-pdf';
const mockPrint = jest
  .fn<(...args: unknown[]) => Promise<{ uri: string }>>()
  .mockResolvedValue({ uri: 'file:///cache/generated.pdf' });
const mockShare = jest
  .fn<(...args: unknown[]) => Promise<void>>()
  .mockResolvedValue(undefined);
const mockCopy = jest.fn();
jest.mock('expo-print', () => ({
  printToFileAsync: (...args: unknown[]) => mockPrint(...args),
  printAsync: jest.fn(),
}));
jest.mock('expo-sharing', () => ({
  isAvailableAsync: async () => true,
  shareAsync: (...args: unknown[]) => mockShare(...args),
}));
jest.mock('expo-file-system', () => ({
  Paths: { cache: 'file:///cache' },
  File: class {
    uri: string;
    constructor(...args: string[]) {
      this.uri = args.join('/');
    }
    copy(...args: unknown[]) {
      mockCopy(...args);
    }
  },
}));
it('creates an A4 PDF and shares the named PDF file instead of text', async () => {
  await shareReportPdf('<html>Current report</html>', 'MyMovo-report.pdf');
  expect(mockPrint).toHaveBeenCalledWith({
    html: '<html>Current report</html>',
    width: 595,
    height: 842,
  });
  expect(mockCopy).toHaveBeenCalled();
  expect(mockShare).toHaveBeenCalledWith(
    'file:///cache/MyMovo-report.pdf',
    expect.objectContaining({
      mimeType: 'application/pdf',
      UTI: 'com.adobe.pdf',
    }),
  );
});
