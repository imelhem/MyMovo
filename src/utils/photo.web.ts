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
  return saveVehiclePhoto(sourceUri);
}

export function removeAttachmentPhoto(_uri: string | null): void {
  // nothing to clean up on web
}