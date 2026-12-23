import { Directory, File, Paths } from 'expo-file-system';

const PHOTOS_DIR = 'vehicle-photos';

function photosDirectory(): Directory {
  const dir = new Directory(Paths.document, PHOTOS_DIR);
  if (!dir.exists) {
    dir.create({ intermediates: true, idempotent: true });
  }
  return dir;
}

export async function saveVehiclePhoto(sourceUri: string): Promise<string> {
  const name = `vehicle-${Date.now()}.jpg`;
  const destination = new File(photosDirectory(), name);
  const source = new File(sourceUri);
  try {
    await source.copy(destination);
  } catch {
    if (destination.exists) {
      destination.delete();
    }
    destination.write(await source.bytes());
  }
  return destination.uri;
}

export function removeVehiclePhoto(uri: string | null): void {
  if (!uri) {
    return;
  }
  try {
    const file = new File(uri);
    if (file.exists && file.uri.startsWith('file:')) {
      file.delete();
    }
  } catch {
    // ignore cleanup errors
  }
}

const ATTACHMENTS_DIR = 'attachments';

function attachmentsDirectory(): Directory {
  const dir = new Directory(Paths.document, ATTACHMENTS_DIR);
  if (!dir.exists) {
    dir.create({ intermediates: true, idempotent: true });
  }
  return dir;
}

export async function saveAttachmentPhoto(sourceUri: string): Promise<string> {
  const extension =
    sourceUri
      .split(/[?#]/)[0]
      .match(/\.(jpe?g|png|webp|heic|heif|gif|avif)$/i)?.[0] ?? '.jpg';
  const name = `attachment-${Date.now()}-${Math.random().toString(36).slice(2)}${extension}`;
  const destination = new File(attachmentsDirectory(), name);
  const source = new File(sourceUri);
  try {
    await source.copy(destination);
  } catch {
    if (destination.exists) {
      destination.delete();
    }
    destination.write(await source.bytes());
  }
  return destination.uri;
}

export function removeAttachmentPhoto(uri: string | null): void {
  removeVehiclePhoto(uri);
}
