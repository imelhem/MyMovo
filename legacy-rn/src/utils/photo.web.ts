export async function saveVehiclePhoto(sourceUri: string): Promise<string> {
  try {
    const blob = await (await fetch(sourceUri)).blob();
    const dataUrl = await new Promise<string>((resolve, reject) => {
      const reader = new FileReader();
      reader.onload = () => resolve(reader.result as string);
      reader.onerror = () => reject(reader.error);
      reader.readAsDataURL(blob);
    });
    return dataUrl;
  } catch {
    return sourceUri;
  }
}

export function removeVehiclePhoto(_uri: string | null): void {
  // nothing to clean up on web
}

export async function saveAttachmentPhoto(sourceUri: string): Promise<string> {
  if (sourceUri.startsWith('data:image/')) return sourceUri;
  const response = await fetch(sourceUri);
  if (!response.ok) throw new Error('Attachment could not be read');
  const blob = await response.blob();
  return new Promise<string>((resolve, reject) => {
    const reader = new FileReader();
    reader.onload = () =>
      typeof reader.result === 'string' &&
      reader.result.startsWith('data:image/')
        ? resolve(reader.result)
        : reject(new Error('Invalid attachment image'));
    reader.onerror = () =>
      reject(reader.error ?? new Error('Attachment could not be read'));
    reader.onabort = () => reject(new Error('Attachment read was canceled'));
    reader.readAsDataURL(blob);
  });
}

export function removeAttachmentPhoto(_uri: string | null): void {
  // nothing to clean up on web
}
