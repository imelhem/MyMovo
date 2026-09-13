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