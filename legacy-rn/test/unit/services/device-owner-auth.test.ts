/* global jest, beforeEach, it, expect */
import * as Authentication from 'expo-local-authentication';
import { verifyDeviceOwner } from '@/services/device-owner-auth.native';
import { verifyDeviceOwner as verifyWeb } from '@/services/device-owner-auth';

jest.mock('expo-local-authentication', () => ({
  SecurityLevel: { NONE: 0, SECRET: 1, BIOMETRIC_STRONG: 3 },
  getEnrolledLevelAsync: jest.fn(),
  authenticateAsync: jest.fn(),
}));
const enrolled = jest.mocked(Authentication.getEnrolledLevelAsync);
const authenticate = jest.mocked(Authentication.authenticateAsync);
beforeEach(() => {
  enrolled.mockReset().mockResolvedValue(Authentication.SecurityLevel.SECRET);
  authenticate.mockReset().mockResolvedValue({ success: true });
});
it('allows OS verification with device passcode fallback', async () => {
  expect(await verifyDeviceOwner('Reset PIN')).toBe('verified');
  expect(authenticate).toHaveBeenCalledWith({
    promptMessage: 'Reset PIN',
    disableDeviceFallback: false,
    biometricsSecurityLevel: 'strong',
  });
});
it('denies recovery when the device has no enrolled authentication', async () => {
  enrolled.mockResolvedValue(Authentication.SecurityLevel.NONE);
  expect(await verifyDeviceOwner('Reset PIN')).toBe('unavailable');
  expect(authenticate).not.toHaveBeenCalled();
});
it.each(['user_cancel', 'authentication_failed', 'lockout'] as const)(
  'denies recovery for %s',
  async (error) => {
    authenticate.mockResolvedValue({ success: false, error });
    expect(await verifyDeviceOwner('Reset PIN')).toBe('cancelled');
  },
);
it('fails closed when native authentication throws', async () => {
  enrolled.mockRejectedValue(new Error('Native failure'));
  expect(await verifyDeviceOwner('Reset PIN')).toBe('unavailable');
});
it('does not provide a web recovery bypass', async () => {
  expect(await verifyWeb('Reset PIN')).toBe('unavailable');
  expect(authenticate).not.toHaveBeenCalled();
});
