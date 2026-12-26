import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/app/theme.dart';
import 'package:mymovo/app/bootstrap.dart';
import 'package:mymovo/data/db/legacy_location.dart';
import 'package:mymovo/data/legacy/legacy_kv_store.dart';

/// Identifiers that tie the Flutter build to the data of the installed
/// React Native app (plan §4). If one changes, the store installs a new app
/// or the update can't find the user's database, photos or settings.
///
/// If this test fails, undo the rename. Don't update the test.
void main() {
  String read(String path) => File(path).readAsStringSync();
  void keeps(String file, String snippet) => expect(
    read(file),
    contains(snippet),
    reason: '$file must keep `$snippet` (frozen identifier)',
  );

  test('Android applicationId, namespace and Kotlin package', () {
    const gradle = 'android/app/build.gradle.kts';
    keeps(gradle, 'applicationId = "mymovo.mypp"');
    keeps(gradle, 'namespace = "mymovo.mypp"');
    expect(
      File('android/app/src/main/kotlin/mymovo/mypp/MainActivity.kt')
          .existsSync(),
      isTrue,
    );
  });

  test('Android package matches the published legacy app', () {
    final legacy = File('legacy-rn/app.json');
    if (!legacy.existsSync()) return markTestSkipped('legacy-rn removed');
    expect(read(legacy.path), contains('"package": "mymovo.mypp"'));
  });

  // iOS has never shipped (legacy app.json has no ios.bundleIdentifier), so
  // its id is not frozen yet; it becomes frozen with the first App Store build.
  test('iOS bundle id matches the Android package until iOS ships', () {
    keeps(
      'ios/Runner.xcodeproj/project.pbxproj',
      'PRODUCT_BUNDLE_IDENTIFIER = mymovo.mypp;',
    );
    expect(LegacyKv.iosBundleId, 'mymovo.mypp');
  });

  test('Android launcher aliases: one per colour theme, Teal enabled', () {
    final manifest = read('android/app/src/main/AndroidManifest.xml');
    final kotlin = read(
      'android/app/src/main/kotlin/mymovo/mypp/MainActivity.kt',
    );
    for (final theme in AppColorTheme.values) {
      expect(manifest, contains('android:name="${theme.androidAlias}"'));
      expect(kotlin, contains('"${theme.androidAlias}"'));
    }
    final enabled = RegExp(r'<activity-alias\s[^>]*android:enabled="true"')
        .allMatches(manifest);
    expect(enabled.length, 1);
    expect(enabled.single.group(0), contains('.IconTeal'));
    // MainActivity itself is no longer a launcher entry (two icons else).
    final main = RegExp(
      r'<activity\s+android:name="\.MainActivity"[\s\S]*?</activity>',
    ).firstMatch(manifest)!.group(0)!;
    expect(main, isNot(contains('category.LAUNCHER')));
  });

  test('deep-link scheme', () {
    keeps(
      'android/app/src/main/AndroidManifest.xml',
      'android:scheme="mymovo"',
    );
  });

  test('version code is above every legacy release and hotfix', () {
    final m = RegExp(
      r'^version: \d+\.\d+\.\d+\+(\d+)$',
      multiLine: true,
    ).firstMatch(read('pubspec.yaml'))!;
    // Last Play release: 1.0.16 (code 23). legacy-rn/app.json holds the next
    // hotfix code; the Flutter build must stay above it.
    var legacyCode = 23;
    final legacy = File('legacy-rn/app.json');
    if (legacy.existsSync()) {
      final c = RegExp(r'"versionCode":\s*(\d+)').firstMatch(read(legacy.path));
      if (c != null) legacyCode = int.parse(c.group(1)!);
    }
    expect(int.parse(m.group(1)!), greaterThan(legacyCode));
  });

  test('legacy storage locations and keys', () {
    expect(LegacyLocation.databaseName, 'vehico.db');
    expect(LegacyLocation.sqliteFolder, 'SQLite');
    expect(LegacyLocation.photosFolder, 'vehicle-photos');
    expect(LegacyLocation.attachmentsFolder, 'attachments');
    expect(PrefKeys.language, 'app_language');
    expect(PrefKeys.onboardingCompleted, 'vehico_onboarding_completed');
  });
}
