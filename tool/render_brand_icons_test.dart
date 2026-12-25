// Renders the app icon sources from the brand mark (lib/shared/widgets/
// brand_art.dart), then run `dart run flutter_launcher_icons`:
//
//   flutter test tool/render_brand_icons_test.dart
//   dart run flutter_launcher_icons
//
// Lives in tool/ so the normal `flutter test` run does not rewrite assets.
import 'dart:io';

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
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
    // iOS and legacy Android: full-bleed teal, the mark with its frame (the
    // OS rounds the corners).
    await _write('assets/launcher/mymovo-icon.png', 1024, (c, s) {
      c.drawRect(Offset.zero & s, Paint()..color = BrandColors.teal);
      BrandMarkPainter().paint(c, s);
    });
    // Android adaptive foreground: the visible area is the middle 2/3 of the
    // layer, so the mark is drawn at 2/3 to keep the iOS proportions.
    void layer(Canvas c, Size s, {Color? dot = BrandColors.signal}) {
      final inner = s.width * 2 / 3;
      c.save();
      c.translate((s.width - inner) / 2, (s.width - inner) / 2);
      BrandMarkPainter(dotColor: dot).paint(c, Size.square(inner));
      c.restore();
    }

    await _write('assets/launcher/mymovo-adaptive-foreground.png', 1024, layer);
    await _write(
      'assets/launcher/mymovo-monochrome.png',
      1024,
      (c, s) => layer(c, s, dot: null),
    );
    // In-app tile (headers, About, Welcome): rounded teal square, Logo board
    // radius 38/168.
    await _write('assets/images/mymovo-icon.png', 512, (c, s) {
      c.drawRRect(
        RRect.fromRectAndRadius(
          Offset.zero & s,
          Radius.circular(s.width * 38 / 168),
        ),
        Paint()..color = BrandColors.teal,
      );
      BrandMarkPainter().paint(c, s);
    });
  });
}
