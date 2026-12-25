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

/// The mark, in its 96×96 viewBox (Logo board).
abstract final class BrandMark {
  static final frame = svgPath(
    'M22 35V31a9 9 0 0 1 9-9h4M61 22h4a9 9 0 0 1 9 9v4'
    'M74 61v4a9 9 0 0 1-9 9h-4M35 74h-4a9 9 0 0 1-9-9v-4',
  );
  static final gauge = svgPath(
    'M33.3 60.5A17 17 0 0 1 52.4 35.6M64.4 47.6A17 17 0 0 1 62.7 60.5',
  );
  static const center = Offset(48, 52);

  /// Where the needle rests: up and right, through the gap in the gauge.
  static const restAngle = -math.pi / 4;
  static final needleLength = math.sqrt(16 * 16 + 16 * 16);
}

/// Paints the mark into its box. [frame] and [gauge] (0–1) draw the strokes
/// on; [needle] is the needle's angle; [dot] (0–1) scales the hub. The
/// defaults are the finished mark.
class BrandMarkPainter extends CustomPainter {
  BrandMarkPainter({
    this.color = const Color(0xFFFFFFFF),
    this.dotColor = BrandColors.signal,
    this.showFrame = true,
    this.frame = 1,
    this.gauge = 1,
    this.needle = BrandMark.restAngle,
    this.dot = 1,
    this.strokeWidth = 5,
    this.compact = false,
  });

  /// The small-size mark (Logo board, below 48 px): no frame, the gauge
  /// cropped to viewBox 24 25 50 50, heavier stroke and hub.
  final bool compact;

  final Color color;

  /// Null draws the hub in [color] alone (one-ink and monochrome versions).
  final Color? dotColor;
  final bool showFrame;
  final double frame;
  final double gauge;
  final double needle;
  final double dot;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    if (compact) {
      canvas.scale(size.width / 50, size.height / 50);
      canvas.translate(-24, -25);
    } else {
      canvas.scale(size.width / 96, size.height / 96);
    }
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = compact ? 5.5 : strokeWidth
      ..strokeCap = StrokeCap.round;
    if (showFrame && !compact) {
      canvas.drawPath(_trim(BrandMark.frame, frame), stroke);
    }
    canvas.drawPath(_trim(BrandMark.gauge, gauge), stroke);
    canvas.drawLine(
      BrandMark.center,
      BrandMark.center +
          Offset(math.cos(needle), math.sin(needle)) * BrandMark.needleLength,
      stroke,
    );
    if (dot > 0) {
      final (outer, inner) = compact ? (7.5, 5.0) : (7.0, 4.3);
      canvas.drawCircle(BrandMark.center, outer * dot, Paint()..color = color);
      if (dotColor case final c?) {
        canvas.drawCircle(BrandMark.center, inner * dot, Paint()..color = c);
      }
    }
    canvas.restore();
  }

  /// The first [t] of every contour of [path], all drawn together.
  static Path _trim(Path path, double t) {
    if (t >= 1) return path;
    final out = Path();
    if (t <= 0) return out;
    for (final m in path.computeMetrics()) {
      out.addPath(m.extractPath(0, m.length * t), Offset.zero);
    }
    return out;
  }

  @override
  bool shouldRepaint(BrandMarkPainter old) =>
      old.frame != frame ||
      old.gauge != gauge ||
      old.needle != needle ||
      old.dot != dot ||
      old.color != color ||
      old.showFrame != showFrame ||
      old.compact != compact;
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
