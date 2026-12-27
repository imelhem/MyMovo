// The myMovo brand mark and the Play Store car scene, drawn from the path
// data of the brand identity (artifact "myMovo brand identity": Logo and
// Play Store feature graphic boards). Used by the launch intro and by
// tool/render_brand_icons.dart, which renders the app icons from it.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

/// Brand colours (Logo and Colour boards).
abstract final class BrandColors {
  static const teal = Color(0xFF127774);
  static const tealDeep = Color(0xFF0B5F5C);
  static const tealDark = Color(0xFF0B3F3E);
  static const shadow = Color(0xFF072C2B);
  static const ink = Color(0xFF102524);
  static const mist = Color(0xFFC9DCDA);
  static const signal = Color(0xFFF0532D);
  static const amber = Color(0xFFF2A93B);
}

/// The SVG path commands the brand art uses (M L H V C S A Z, absolute and
/// relative).
Path svgPath(String d) {
  final path = Path();
  final tokens = RegExp(r'[MmLlHhVvCcSsAaZz]|-?(?:\d+\.?\d*|\.\d+)')
      .allMatches(d)
      .map((m) => m.group(0)!)
      .toList();
  var i = 0;
  var cmd = '';
  var x = 0.0, y = 0.0, sx = 0.0, sy = 0.0;
  double? cx2, cy2; // last cubic control point, for S
  double n() => double.parse(tokens[i++]);
  bool isCmd(String t) => RegExp(r'^[A-Za-z]$').hasMatch(t);
  while (i < tokens.length) {
    if (isCmd(tokens[i])) cmd = tokens[i++];
    final rel = cmd == cmd.toLowerCase();
    final ox = rel ? x : 0.0, oy = rel ? y : 0.0;
    switch (cmd.toUpperCase()) {
      case 'M':
        x = ox + n();
        y = oy + n();
        path.moveTo(x, y);
        sx = x;
        sy = y;
        cmd = rel ? 'l' : 'L';
        cx2 = null;
      case 'L':
        x = ox + n();
        y = oy + n();
        path.lineTo(x, y);
        cx2 = null;
      case 'H':
        x = ox + n();
        path.lineTo(x, y);
        cx2 = null;
      case 'V':
        y = oy + n();
        path.lineTo(x, y);
        cx2 = null;
      case 'C':
        final x1 = ox + n(), y1 = oy + n(), x2 = ox + n(), y2 = oy + n();
        x = ox + n();
        y = oy + n();
        path.cubicTo(x1, y1, x2, y2, x, y);
        cx2 = x2;
        cy2 = y2;
      case 'S':
        final x1 = cx2 == null ? x : 2 * x - cx2;
        final y1 = cy2 == null || cx2 == null ? y : 2 * y - cy2;
        final x2 = ox + n(), y2 = oy + n();
        x = ox + n();
        y = oy + n();
        path.cubicTo(x1, y1, x2, y2, x, y);
        cx2 = x2;
        cy2 = y2;
      case 'A':
        final rx = n(), ry = n(), rot = n(), large = n(), sweep = n();
        x = ox + n();
        y = oy + n();
        path.arcToPoint(
          Offset(x, y),
          radius: Radius.elliptical(rx, ry),
          rotation: rot,
          largeArc: large != 0,
          clockwise: sweep != 0,
        );
        cx2 = null;
      case 'Z':
        path.close();
        x = sx;
        y = sy;
        cx2 = null;
      default:
        i++;
    }
  }
  return path;
}

/// The app mark: two odometer drums, a white "M" and the signal "o" with
/// its ring rolling over (the brand identity's Logo and "App icon master"
/// boards), in a 96×96 viewBox. Each drum is drawn in its own 72×100 box
/// and scaled into place, as on the board.
abstract final class DrumMark {
  /// One drum's own box, and its corner.
  static const drumBox = Size(72, 100);
  static const drumRadius = Radius.circular(14);

  /// The band at the top and bottom of each drum, where it turns away.
  static const bandHeight = 9.0;

  /// The "M", in the drum's own units.
  static final m = svgPath(
    'M12 79V23H26L36 47L46 23H60V79H48V45L40 65H32L24 45V79z',
  );

  /// The "o": an ink ring at [ringCenter]; the next one is [pitch] below.
  static const ringCenter = Offset(36, 51);
  static const ringRadii = Size(21.5, 20.5);
  static const ringWidth = 15.0;
  static const pitch = 64.0;

  /// Full mark (icon board): the dark plate and both drums.
  static const plate = Rect.fromLTWH(11, 22, 74, 52);
  static const plateRadius = Radius.circular(10);
  static const scale = 0.44;
  static const mAt = Offset(15, 26);
  static const oAt = Offset(49.3, 26);

  /// Small mark (below 48 px, Logo board): the rolling drum alone.
  static const smallPlate = Rect.fromLTWH(19, 9, 58, 78);
  static const smallPlateRadius = Radius.circular(14);
  static const smallScale = 0.695;
  static const smallAt = Offset(23, 13);

  static const mBand = Color(0xFFCFDEDD);
  static const oBand = Color(0xFFC93C1A);
  static const rollingRing = Color(0xFFFFC9B8);
}

/// Paints [DrumMark] into its box. [roll] moves the "o" drum by that many
/// digits (0 = at rest; 1 = a whole digit still to come up from below).
/// With [tile] the teal rounded square is painted too. [small] draws the
/// rolling drum alone, for sizes below 48 px.
///
/// [monochrome] paints both drums in one ink with the letters cut out and
/// no plate (Android's themed icon).
class DrumMarkPainter extends CustomPainter {
  DrumMarkPainter({
    this.roll = 0,
    this.tile = false,
    this.small = false,
    this.monochrome = false,
    this.tileColor = BrandColors.teal,
    this.plateColor = BrandColors.tealDark,
    this.letterColor = BrandColors.teal,
  });

  /// The tile, the plate and the "M": teal by default; a colour theme's
  /// icon recolours them (see `AppColorTheme.iconTile`).
  final Color tileColor;
  final Color plateColor;
  final Color letterColor;
  final double roll;
  final bool tile;
  final bool small;
  final bool monochrome;

  static const _white = Color(0xFFFFFFFF);
  static const _black = Color(0xFF000000);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 96, size.height / 96);
    if (tile) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(0, 0, 96, 96),
          const Radius.circular(22),
        ),
        Paint()..color = tileColor,
      );
    }
    if (!monochrome) {
      canvas.drawRRect(
        small
            ? RRect.fromRectAndRadius(
                DrumMark.smallPlate,
                DrumMark.smallPlateRadius,
              )
            : RRect.fromRectAndRadius(DrumMark.plate, DrumMark.plateRadius),
        Paint()..color = plateColor,
      );
    }
    if (small) {
      _drum(canvas, DrumMark.smallAt, DrumMark.smallScale, _paintO);
    } else {
      _drum(canvas, DrumMark.mAt, DrumMark.scale, _paintM);
      _drum(canvas, DrumMark.oAt, DrumMark.scale, _paintO);
    }
    canvas.restore();
  }

  void _drum(
    Canvas canvas,
    Offset at,
    double scale,
    void Function(Canvas) face,
  ) {
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.scale(scale);
    final box = Offset.zero & DrumMark.drumBox;
    final drum = RRect.fromRectAndRadius(box, DrumMark.drumRadius);
    canvas.saveLayer(box.inflate(1), Paint());
    canvas.clipRRect(drum);
    face(canvas);
    canvas.restore();
    canvas.restore();
  }

  Paint _cut(Color color) => Paint()
    ..color = monochrome ? _black : color
    ..blendMode = monochrome ? BlendMode.clear : BlendMode.srcOver;

  void _bands(Canvas canvas, Color color) {
    if (monochrome) return;
    final band = Paint()..color = color.withValues(alpha: 0.55);
    final w = DrumMark.drumBox.width;
    canvas.drawRect(Rect.fromLTWH(0, 0, w, DrumMark.bandHeight), band);
    canvas.drawRect(
      Rect.fromLTWH(
        0,
        DrumMark.drumBox.height - DrumMark.bandHeight,
        w,
        DrumMark.bandHeight,
      ),
      band,
    );
  }

  void _paintM(Canvas canvas) {
    canvas.drawPaint(Paint()..color = monochrome ? _black : _white);
    _bands(canvas, DrumMark.mBand);
    canvas.drawPath(DrumMark.m, _cut(letterColor));
  }

  void _paintO(Canvas canvas) {
    canvas.drawPaint(Paint()..color = monochrome ? _black : BrandColors.signal);
    _bands(canvas, DrumMark.oBand);
    // The drum repeats every digit, so only the fraction of [roll] matters.
    // The ring in the window is white; the ones rolling past are faded.
    final shift = (roll % 1) * DrumMark.pitch;
    for (var k = -2; k <= 1; k++) {
      final center =
          DrumMark.ringCenter + Offset(0, k * DrumMark.pitch + shift);
      final atRest = (center.dy - DrumMark.ringCenter.dy).abs() < 0.5;
      final ring = _cut(atRest ? _white : DrumMark.rollingRing)
        ..style = PaintingStyle.stroke
        ..strokeWidth = DrumMark.ringWidth;
      if (monochrome && !atRest) continue;
      canvas.drawOval(
        Rect.fromCenter(
          center: center,
          width: DrumMark.ringRadii.width * 2,
          height: DrumMark.ringRadii.height * 2,
        ),
        ring,
      );
    }
  }

  @override
  bool shouldRepaint(DrumMarkPainter old) =>
      old.roll != roll ||
      old.tile != tile ||
      old.small != small ||
      old.monochrome != monochrome ||
      old.tileColor != tileColor ||
      old.plateColor != plateColor ||
      old.letterColor != letterColor;
}

/// The Play Store board's hills and car, in its 1024×500 coordinates.
abstract final class StoreScene {
  static final body = svgPath(
    'M600 408v-46c0-20 14-32 34-35l46-7 44-50c10-11 22-17 38-17h92c18 0 32 7 '
    '42 21l34 48 28 8c18 5 26 17 26 34v36c0 6-4 10-10 10H612c-7 0-12-3-12-2z',
  );
  static final sill = svgPath(
    'M600 408v-26h384v18c0 6-4 10-10 10H612c-7 0-12-3-12-2z',
  );
  static final windows = svgPath(
    'M702 322l36-40c7-8 14-11 24-11h30v51zM806 322v-51h44c13 0 22 5 29 14l27 37z',
  );
  static final headlight = svgPath('M600 352h22a8 8 0 0 1 0 16h-22z');
  static final taillight = svgPath('M984 348h-14a8 8 0 0 0 0 16h14z');
  static const wheels = [Offset(678, 408), Offset(906, 408)];

  /// The car's box in the board.
  static const carBounds = Rect.fromLTRB(596, 254, 994, 446);
}

/// Paints the car (Play Store board) into [carBounds]-shaped space, with
/// wheels turned by [wheelTurn] radians so movement reads.
class StoreCarPainter extends CustomPainter {
  StoreCarPainter({this.wheelTurn = 0, this.bounce = 0});

  final double wheelTurn;

  /// Body lift in board pixels (suspension bob while driving).
  final double bounce;

  @override
  void paint(Canvas canvas, Size size) {
    const b = StoreScene.carBounds;
    canvas.save();
    canvas.scale(size.width / b.width, size.height / b.height);
    canvas.translate(-b.left, -b.top);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(790, 426), width: 400, height: 24),
      Paint()..color = BrandColors.shadow,
    );
    canvas.save();
    canvas.translate(0, -bounce);
    canvas.drawPath(StoreScene.body, Paint()..color = const Color(0xFFFFFFFF));
    canvas.drawPath(StoreScene.sill, Paint()..color = BrandColors.mist);
    canvas.drawPath(StoreScene.windows, Paint()..color = BrandColors.ink);
    canvas.drawLine(
      const Offset(799, 326),
      const Offset(799, 378),
      Paint()
        ..color = BrandColors.mist
        ..strokeWidth = 3,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(818, 340, 26, 6),
        const Radius.circular(3),
      ),
      Paint()..color = BrandColors.mist,
    );
    canvas.drawPath(StoreScene.headlight, Paint()..color = BrandColors.amber);
    canvas.drawPath(StoreScene.taillight, Paint()..color = BrandColors.signal);
    canvas.restore();
    for (final w in StoreScene.wheels) {
      canvas.drawCircle(w, 36, Paint()..color = BrandColors.ink);
      canvas.drawCircle(w, 17, Paint()..color = BrandColors.mist);
      // A spoke mark, so the turning wheel is visible.
      canvas.drawLine(
        w,
        w + Offset(math.cos(wheelTurn), math.sin(wheelTurn)) * 14,
        Paint()
          ..color = BrandColors.ink
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(StoreCarPainter old) =>
      old.wheelTurn != wheelTurn || old.bounce != bounce;
}

/// Paints the Play Store board's two hills, stretched to fill the box.
class StoreHillsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    double y(double f) => size.height * f;
    final w = size.width;
    canvas.drawPath(
      Path()
        ..moveTo(0, y(0.18))
        ..cubicTo(w * 0.3, y(-0.08), w * 0.55, y(0.32), w, y(0.02))
        ..lineTo(w, size.height)
        ..lineTo(0, size.height)
        ..close(),
      Paint()..color = BrandColors.tealDeep,
    );
    canvas.drawPath(
      Path()
        ..moveTo(0, y(0.2))
        ..cubicTo(w * 0.35, y(0.1), w * 0.65, y(0.22), w, y(0.12))
        ..lineTo(w, size.height)
        ..lineTo(0, size.height)
        ..close(),
      Paint()..color = BrandColors.tealDark,
    );
  }

  @override
  bool shouldRepaint(StoreHillsPainter old) => false;
}

/// Renders [painter] to PNG bytes at [size] (icon generation).
Future<List<int>> renderPng(
  void Function(Canvas canvas, Size size) paint,
  int size,
) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  paint(canvas, Size.square(size.toDouble()));
  final image = await recorder.endRecording().toImage(size, size);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  return bytes!.buffer.asUint8List();
}

/// The Pro paywall board's three vehicles (amber car, white pickup, teal
/// car), each in the board's 404×200 box at (590, 248).
abstract final class ProCars {
  static const _box = Rect.fromLTWH(590, 248, 404, 200);
  static const _shadow = Color(0x73072C2B);
  static const _ink = Color(0xFF102524);
  static const _red = Color(0xFFF0532D);
  static const _amber = Color(0xFFF2A93B);

  static final _carBody = svgPath(
    'M600 408v-46c0-20 14-32 34-35l46-7 44-50c10-11 22-17 38-17h92c18 0 32 '
    '7 42 21l34 48 28 8c18 5 26 17 26 34v36c0 6-4 10-10 10H612c-7 0-12-3-12-2z',
  );
  static final _carSill = svgPath('M600 408v-26h384v18c0 6-4 10-10 10H612z');
  static final _carWindows = svgPath(
    'M702 322l36-40c7-8 14-11 24-11h30v51zM806 322v-51h44c13 0 22 5 29 '
    '14l27 37z',
  );
  static final _carHead = svgPath('M600 352h22a8 8 0 0 1 0 16h-22z');
  static final _carTail = svgPath('M984 348h-14a8 8 0 0 0 0 16h14z');

  static final _truckBody = svgPath(
    'M600 408v-54h176v-60c0-12 8-20 20-20h70c14 0 24 6 31 17l29 47 32 8c14 '
    '4 22 14 22 28v24c0 6-4 10-10 10H612c-7 0-12-3-12-10z',
  );
  static final _truckSill = svgPath('M600 408v-24h380v14c0 6-4 10-10 10H612z');
  static final _truckWindows = svgPath(
    'M796 292h34v46h-34zM842 292h22c9 0 15 3 20 11l20 35h-62z',
  );
  static final _truckRail = svgPath('M600 354h176v10H600z');
  static final _truckHead = svgPath('M600 366h16v14h-16z');
  static final _truckTail = svgPath('M980 366h-14a7 7 0 0 0 0 14h14z');
}

/// Paints one [ProCars] vehicle; [trim] colours the sill and hubs.
class ProCarPainter extends CustomPainter {
  const ProCarPainter({
    required this.body,
    required this.trim,
    this.truck = false,
  });

  final Color body;
  final Color trim;
  final bool truck;

  @override
  void paint(Canvas canvas, Size size) {
    const box = ProCars._box;
    canvas
      ..scale(size.width / box.width, size.height / box.height)
      ..translate(-box.left, -box.top);
    Paint fill(Color c) => Paint()..color = c;
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(790, 438), width: 392, height: 16),
      fill(ProCars._shadow),
    );
    if (truck) {
      canvas
        ..drawPath(ProCars._truckBody, fill(body))
        ..drawPath(ProCars._truckSill, fill(trim))
        ..drawPath(ProCars._truckWindows, fill(ProCars._ink))
        ..drawPath(ProCars._truckRail, fill(trim))
        ..drawPath(ProCars._truckHead, fill(ProCars._red))
        ..drawPath(ProCars._truckTail, fill(ProCars._amber))
        ..drawRRect(
          RRect.fromLTRBR(846, 350, 868, 355, const Radius.circular(2.5)),
          fill(trim),
        );
      for (final x in [672.0, 910.0]) {
        canvas
          ..drawCircle(Offset(x, 406), 33, fill(ProCars._ink))
          ..drawCircle(Offset(x, 406), 15, fill(trim));
      }
      return;
    }
    canvas
      ..drawPath(ProCars._carBody, fill(body))
      ..drawPath(ProCars._carSill, fill(trim))
      ..drawPath(ProCars._carWindows, fill(ProCars._ink))
      ..drawPath(ProCars._carHead, fill(ProCars._red))
      ..drawPath(ProCars._carTail, fill(ProCars._amber));
    for (final x in [678.0, 906.0]) {
      canvas
        ..drawCircle(Offset(x, 408), 34, fill(ProCars._ink))
        ..drawCircle(Offset(x, 408), 16, fill(trim));
    }
  }

  @override
  bool shouldRepaint(ProCarPainter old) =>
      old.body != body || old.trim != trim || old.truck != truck;
}
