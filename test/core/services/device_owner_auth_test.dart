// Ports legacy-rn/test/unit/services/device-owner-auth.test.ts.
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:mymovo/core/services/device_owner_auth.dart';

void main() {
  late bool supported;
  late Future<bool> Function() authenticate;
  late List<String> prompts;
  DeviceOwnerAuth auth() => DeviceOwnerAuth(
    isSupported: () async => supported,
    authenticate: (prompt) {
      prompts.add(prompt);
      return authenticate();
    },
  );
  setUp(() {
    supported = true;
    authenticate = () async => true;
    prompts = [];
  });

  test('allows OS verification', () async {
    expect(await auth().verify('Reset PIN'), DeviceOwnerAuthResult.verified);
    expect(prompts, ['Reset PIN']);
  });

  test(
    'denies recovery when the device has no enrolled authentication',
    () async {
      supported = false;
      expect(
        await auth().verify('Reset PIN'),
        DeviceOwnerAuthResult.unavailable,
      );
      expect(prompts, isEmpty);
    },
  );

  test('denies recovery when the user dismisses the prompt', () async {
    authenticate = () async => false;
    expect(await auth().verify('Reset PIN'), DeviceOwnerAuthResult.cancelled);
  });

  for (final code in [
    LocalAuthExceptionCode.userCanceled,
    LocalAuthExceptionCode.temporaryLockout,
    LocalAuthExceptionCode.biometricLockout,
  ]) {
    test('denies recovery for ${code.name}', () async {
      authenticate = () async => throw LocalAuthException(code: code);
      expect(await auth().verify('Reset PIN'), DeviceOwnerAuthResult.cancelled);
    });
  }

  for (final code in [
    LocalAuthExceptionCode.noCredentialsSet,
    LocalAuthExceptionCode.noBiometricHardware,
  ]) {
    test('reports ${code.name} as unavailable', () async {
      authenticate = () async => throw LocalAuthException(code: code);
      expect(
        await auth().verify('Reset PIN'),
        DeviceOwnerAuthResult.unavailable,
      );
    });
  }

  test('fails closed when native authentication throws', () async {
    authenticate = () async => throw StateError('Native failure');
    expect(await auth().verify('Reset PIN'), DeviceOwnerAuthResult.unavailable);
  });
}
