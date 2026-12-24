// Port of legacy-rn/src/utils/app-version.ts: the version the build was
// made from (pubspec `version`), never a literal.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// `x.y.z`; '0.0.0' until known or when the platform cannot say.
final appVersionProvider = FutureProvider<String>((ref) async {
  try {
    final version = (await PackageInfo.fromPlatform()).version;
    return version.isEmpty ? '0.0.0' : version;
  } catch (_) {
    return '0.0.0';
  }
});

/// Footer form, e.g. `v2.0.0`.
String appVersionLabel(String version) => 'v$version';
