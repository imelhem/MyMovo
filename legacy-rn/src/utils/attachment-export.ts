import { Directory, File } from 'expo-file-system';
import { Platform } from 'react-native';
import * as Sharing from 'expo-sharing';
export function attachmentMime(uri: string): string {
  const ext = uri.split(/[?#]/)[0].split('.').pop()?.toLowerCase();
  return (
    (
      {
        png: 'image/png',
        webp: 'image/webp',
        gif: 'image/gif',
        heic: 'image/heic',
        heif: 'image/heif',
        avif: 'image/avif',
        pdf: 'application/pdf',
      } as Record<string, string>
    )[ext ?? ''] ?? 'image/jpeg'
  );
}
export async function downloadAttachment(
  uri: string,
): Promise<'saved' | 'cancelled' | 'shared'> {
  const source = new File(uri);
  if (!source.exists) throw new Error('Attachment unavailable');
  if (Platform.OS === 'ios') {
    if (!(await Sharing.isAvailableAsync()))
      throw new Error('Sharing unavailable');
    await Sharing.shareAsync(uri, { mimeType: attachmentMime(uri) });
    return 'shared';
  }
  let directory: Directory;
  try {
    directory = await Directory.pickDirectoryAsync();
  } catch (error) {
    if (/cancel|dismiss/i.test(String(error))) return 'cancelled';
    throw error;
  }
  // A unique exported copy never overwrites the receipt or another saved file.
  const ext = source.extension || '.jpg';
  const destination = directory.createFile(
    `mymovo-attachment-${Date.now()}${ext}`,
    attachmentMime(uri),
  );
  try {
    await source.copy(destination, { overwrite: true });
  } catch (error) {
    if (destination.exists) destination.delete();
    throw error;
  }
  return 'saved';
}
export async function shareAttachment(
  uri: string,
): Promise<'shared' | 'unavailable' | 'cancelled'> {
  if (!(await Sharing.isAvailableAsync())) return 'unavailable';
  if (!new File(uri).exists) throw new Error('Attachment unavailable');
  try {
    await Sharing.shareAsync(uri, { mimeType: attachmentMime(uri) });
    return 'shared';
  } catch (error) {
    if (/cancel|dismiss/i.test(String(error))) return 'cancelled';
    throw error;
  }
}
