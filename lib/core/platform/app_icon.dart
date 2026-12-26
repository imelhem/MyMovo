// The home screen icon follows the colour theme: iOS alternate icons
// (ios/Runner/AppDelegate.swift) and Android launcher aliases
// (MainActivity.kt; applied when the app goes to the background). Elsewhere
// it does nothing.
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';

abstract interface class AppIconSwitcher {
  /// Shows [theme]'s icon. Answers whether the icon now matches it.
  Future<bool> apply(AppColorTheme theme);
}

class PlatformAppIcon implements AppIconSwitcher {
  const PlatformAppIcon();

  static const _channel = MethodChannel('mymovo/app_icon');

  @override
  Future<bool> apply(AppColorTheme theme) async {
    if (kIsWeb) return false;
    final Object? name = switch (defaultTargetPlatform) {
      TargetPlatform.iOS => theme.iosIconName,
      TargetPlatform.android => theme.androidAlias,
      _ => null,
    };
    if (defaultTargetPlatform != TargetPlatform.iOS &&
        defaultTargetPlatform != TargetPlatform.android) {
      return false;
    }
    try {
      return await _channel.invokeMethod<bool>('set', name) ?? false;
    } on Object {
      // No channel (tests, old build) or the OS refused: keep the icon.
      return false;
    }
  }
}

final appIconProvider = Provider<AppIconSwitcher>(
  (ref) => const PlatformAppIcon(),
);
