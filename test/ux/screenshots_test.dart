// Renders the five main surfaces in en and ar, light and dark, into
// docs/ux/phase1/ (UX Phase 1 review shots). Off by default, as font
// rasterisation differs between hosts; regenerate with
//
//   UX_SCREENSHOTS=1 flutter test --update-goldens test/ux/screenshots_test.dart
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'surfaces.dart';

final enabled = Platform.environment['UX_SCREENSHOTS'] == '1';

Future<void> loadFonts() async {
  final families = <String, List<String>>{};
  for (final f in Directory('assets/fonts').listSync().whereType<File>()) {
    final name = f.uri.pathSegments.last;
    if (!name.endsWith('.ttf')) continue;
    final family = name.startsWith('FiraSans')
        ? 'FiraSans'
        : name.startsWith('FiraCode')
        ? 'FiraCode'
        : name.startsWith('IBMPlexSansArabic')
        ? 'IBMPlexSansArabic'
        : name.replaceAll('.ttf', '');
    (families[family] ??= []).add(f.path);
  }
  for (final MapEntry(key: family, value: paths) in families.entries) {
    final loader = FontLoader(family);
    for (final p in paths) {
      loader.addFont(
        Future.value(ByteData.sublistView(File(p).readAsBytesSync())),
      );
    }
    await loader.load();
  }
}

void main() {
  setUpAll(() async {
    if (enabled) await loadFonts();
  });

  for (final surface in Surface.values) {
    for (final language in ['en', 'ar']) {
      for (final theme in ['light', 'dark']) {
        final name = '${surface.name}_${language}_$theme';
        testWidgets(name, skip: !enabled, (tester) async {
          usePhoneView(tester);
          await pumpSurface(tester, surface, language: language, theme: theme);
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('../../docs/ux/phase1/$name.png'),
          );
        });
      }
    }
  }
}
