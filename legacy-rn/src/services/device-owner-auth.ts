export type DeviceOwnerAuthResult = 'verified' | 'unavailable' | 'cancelled';

/** Web has no trusted device-owner authentication bridge. */
export async function verifyDeviceOwner(
  _prompt: string,
): Promise<DeviceOwnerAuthResult> {
  return 'unavailable';
}
