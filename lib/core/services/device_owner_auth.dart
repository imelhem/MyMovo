// Port of legacy-rn/src/services/device-owner-auth.native.ts: the OS
// "is this the device owner?" prompt (biometrics with passcode fallback)
// that gates an App Lock PIN reset. Every failure fails closed.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';

enum DeviceOwnerAuthResult { verified, unavailable, cancelled }

/// Legacy's `not_available` / `not_enrolled` / `passcode_not_set`.
const _unavailableCodes = {
  LocalAuthExceptionCode.noCredentialsSet,
  LocalAuthExceptionCode.noBiometricsEnrolled,
  LocalAuthExceptionCode.noBiometricHardware,
  LocalAuthExceptionCode.uiUnavailable,
};

class DeviceOwnerAuth {
  DeviceOwnerAuth({
    Future<bool> Function()? isSupported,
    Future<bool> Function(String prompt)? authenticate,
  }) : _isSupported = isSupported ?? _plugin.isDeviceSupported,
       _authenticate =
           authenticate ??
           ((prompt) => _plugin.authenticate(
             localizedReason: prompt,
             // Legacy `disableDeviceFallback: false`: the passcode works too.
             biometricOnly: false,
           ));

  static final _plugin = LocalAuthentication();
  final Future<bool> Function() _isSupported;
  final Future<bool> Function(String prompt) _authenticate;

  Future<DeviceOwnerAuthResult> verify(String prompt) async {
    try {
      // Legacy `getEnrolledLevelAsync() === NONE`.
      if (!await _isSupported()) return DeviceOwnerAuthResult.unavailable;
      return await _authenticate(prompt)
          ? DeviceOwnerAuthResult.verified
          : DeviceOwnerAuthResult.cancelled;
    } on LocalAuthException catch (e) {
      return _unavailableCodes.contains(e.code)
          ? DeviceOwnerAuthResult.unavailable
          : DeviceOwnerAuthResult.cancelled;
    } catch (_) {
      // Missing plugin / OS errors must never authorize a reset.
      return DeviceOwnerAuthResult.unavailable;
    }
  }
}

final deviceOwnerAuthProvider = Provider<DeviceOwnerAuth>(
  (ref) => DeviceOwnerAuth(),
);
