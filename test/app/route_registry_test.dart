import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/app/routes.dart';

/// Every legacy screen must have a Flutter route, so nothing is forgotten in
/// the migration. Layouts (`_layout.tsx`) are not screens.
void main() {
  test('every legacy-rn screen file is registered', () {
    final appDir = Directory('legacy-rn/src/app');
    if (!appDir.existsSync()) {
      markTestSkipped('legacy-rn removed');
      return;
    }
    final screens = appDir
        .listSync(recursive: true)
        .whereType<File>()
        .map((f) => f.path.substring(appDir.path.length + 1))
        .where((p) => p.endsWith('.tsx'))
        .where((p) => !p.split('/').last.startsWith('_layout'))
        // Stray copies in the legacy tree, not routes (see TRACKER.md).
        .where((p) => !RegExp(r'\.backup|\.new$|backup2').hasMatch(p))
        .toSet();
    final registered = {for (final r in legacyRoutes) r.legacyFile};
    expect(
      screens.difference(registered),
      isEmpty,
      reason: 'unregistered legacy screens',
    );
    expect(
      registered.difference(screens),
      isEmpty,
      reason: 'registry names missing files',
    );
  });

  test('paths are unique', () {
    final paths = legacyRoutes.map((r) => r.path).toList();
    expect(paths.toSet().length, paths.length);
  });
}
