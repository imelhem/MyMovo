import type { DeviceOwnerAuthResult } from './device-owner-auth';

export async function verifyDeviceOwner(
  prompt: string,
): Promise<DeviceOwnerAuthResult> {
  try {
    // An older binary may not include this module yet; fail closed in that case.
    const LocalAuthentication =
      // eslint-disable-next-line @typescript-eslint/no-require-imports
      require('expo-local-authentication') as typeof import('expo-local-authentication');
    const level = await LocalAuthentication.getEnrolledLevelAsync();
    if (level === LocalAuthentication.SecurityLevel.NONE) return 'unavailable';
    const result = await LocalAuthentication.authenticateAsync({
      promptMessage: prompt,
      disableDeviceFallback: false,
      biometricsSecurityLevel: 'strong',
    });
    if (result.success) return 'verified';
    return ['not_available', 'not_enrolled', 'passcode_not_set'].includes(
      result.error,
    )
      ? 'unavailable'
      : 'cancelled';
  } catch {
    // Missing native module / OS errors must never authorize a reset.
    return 'unavailable';
  }
}
