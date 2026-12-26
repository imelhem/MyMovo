// Renders the app icon sources from the two-drum mark (lib/shared/widgets/
// brand_art.dart), then run `dart run flutter_launcher_icons`:
//
//   flutter test tool/render_brand_icons_test.dart
//   dart run flutter_launcher_icons
//
// Lives in tool/ so the normal `flutter test` run does not rewrite assets.
import 'dart:io';

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/app/theme.dart';
import 'package:mymovo/shared/widgets/brand_art.dart';

Future<void> _write(
  String path,
  int size,
  void Function(Canvas, Size) paint,
) async {
  final bytes = await renderPng(paint, size);
  File(path).writeAsBytesSync(bytes);
}

void main() {
  test('render the brand icons', () async {
    // iOS and legacy Android: full-bleed teal (the OS rounds the corners)
    // with the two drums on their plate (the "App icon master" board).
    await _write('assets/launcher/mymovo-icon.png', 1024, (c, s) {
      c.drawRect(Offset.zero & s, Paint()..color = BrandColors.teal);
      DrumMarkPainter().paint(c, s);
    });
    // Android adaptive foreground: the visible area is the middle 2/3 of the
    // layer, so the mark is drawn at 2/3 to keep the iOS proportions.
    void layer(Canvas c, Size s, {bool monochrome = false}) {
      final inner = s.width * 2 / 3;
      c.save();
      c.translate((s.width - inner) / 2, (s.width - inner) / 2);
      DrumMarkPainter(monochrome: monochrome).paint(c, Size.square(inner));
      c.restore();
    }

    await _write('assets/launcher/mymovo-adaptive-foreground.png', 1024, layer);
    await _write(
      'assets/launcher/mymovo-monochrome.png',
      1024,
      (c, s) => layer(c, s, monochrome: true),
    );
    // In-app tile (About, Welcome): the board's rounded teal square.
    await _write(
      'assets/images/mymovo-icon.png',
      512,
      (c, s) => DrumMarkPainter(tile: true).paint(c, s),
    );
    // iOS alternate icons, one per colour theme but Teal (the main icon).
    // Single-size sets; ios/Runner.xcodeproj lists them in
    // ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES.
    for (final theme in AppColorTheme.values) {
      final name = theme.iosIconName;
      if (name == null) continue;
      final dir = Directory('ios/Runner/Assets.xcassets/$name.appiconset')
        ..createSync(recursive: true);
      await _write('${dir.path}/Icon-1024.png', 1024, (c, s) {
        c.drawRect(Offset.zero & s, Paint()..color = theme.iconTile);
        DrumMarkPainter(
          tileColor: theme.iconTile,
          plateColor: theme.iconPlate,
          letterColor: theme.iconTile,
        ).paint(c, s);
      });
      File('${dir.path}/Contents.json').writeAsStringSync(
        '{\n  "images" : [\n    {\n      "filename" : "Icon-1024.png",\n'
        '      "idiom" : "universal",\n      "platform" : "ios",\n'
        '      "size" : "1024x1024"\n    }\n  ],\n'
        '  "info" : {\n    "author" : "xcode",\n    "version" : 1\n  }\n}\n',
      );
    }
  });
}
