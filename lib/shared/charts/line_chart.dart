// Port of legacy-rn/src/components/charts/line-chart.tsx: a polyline in a
// 320×150 viewBox (scaled to fit, centred), dashed grid, min/max captions
// and a touch tooltip. Legacy's keyboard navigation was web-only and is not
// ported; its focus index stays 0, which draws the first point and the
// first inner point enlarged, as legacy does on native.
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../widgets/tw.dart';

typedef LineChartPoint = ({double x, double y});

const _viewW = 320.0;
const _viewH = 150.0;
const _padX = 12.0;
const _padY = 12.0;

/// Point positions in viewBox coordinates.
List<Offset> lineChartCoords(List<LineChartPoint> points) {
  final xs = points.map((p) => p.x), ys = points.map((p) => p.y);
  final minX = xs.reduce(math.min), maxX = xs.reduce(math.max);
  final minY = ys.reduce(math.min), maxY = ys.reduce(math.max);
  final spanX = maxX - minX == 0 ? 1 : maxX - minX;
  final spanY = maxY - minY == 0 ? 1 : maxY - minY;
  return [
    for (final p in points)
      Offset(
        _padX + (p.x - minX) / spanX * (_viewW - _padX * 2),
        _viewH - _padY - (p.y - minY) / spanY * (_viewH - _padY * 2),
      ),
  ];
}

class LineChart extends ConsumerStatefulWidget {
  const LineChart({
    super.key,
    required this.points,
    this.color,
    this.yUnit = 'L/100',
    this.xAxisLabels,
    this.showTooltip = true,
  });

  final List<LineChartPoint> points;
  final Color? color;
  final String yUnit;
  final ({String first, String last})? xAxisLabels;
  final bool showTooltip;

  @override
  ConsumerState<LineChart> createState() => _LineChartState();
}

class _LineChartState extends ConsumerState<LineChart> {
  int? _tooltip;

  int _pointAt(double localX, double width, List<Offset> coords) {
    // Legacy maps the pointer with the full-width ratio.
    final viewX = localX / (width / _viewW);
    var best = 0;
    var bestDist = double.infinity;
    for (final (i, c) in coords.indexed) {
      final d = (c.dx - viewX).abs();
      if (d < bestDist) {
        bestDist = d;
        best = i;
      }
    }
    return best;
  }

  @override
  Widget build(BuildContext context) {
    final points = widget.points;
    if (points.isEmpty) return const SizedBox.shrink();
    final p = context.palette;
    final f = ref.watch(appFormatProvider);
    final stroke = widget.color ?? p.teal;
    final coords = lineChartCoords(points);
    final ys = points.map((e) => e.y);
    final minY = ys.reduce(math.min), maxY = ys.reduce(math.max);
    final unit = widget.yUnit;
    final caption = tw(TwSize.xs, TwWeight.regular, p.foregroundMuted);
    final minText = minY >= 10000 ? f.compact(minY) : minY.toStringAsFixed(1);

    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth.isFinite ? box.maxWidth : _viewW;
        void show(double x) {
          if (!widget.showTooltip) return;
          setState(() => _tooltip = _pointAt(x, width, coords));
        }

        void hide() => setState(() => _tooltip = null);
        final tip = _tooltip;
        return Semantics(
          image: true,
          label:
              'Line chart with ${points.length} data points. Range: '
              '${minY.toStringAsFixed(1)} to ${maxY.toStringAsFixed(1)} $unit.',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanDown: (d) => show(d.localPosition.dx),
            onPanUpdate: (d) => show(d.localPosition.dx),
            onPanEnd: (_) => hide(),
            onPanCancel: hide,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: _viewH,
                      child: CustomPaint(
                        painter: _LinePainter(coords, stroke, p.card, p.border),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.only(top: sp(1)),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(minText, style: caption),
                          Text(
                            '${maxY.toStringAsFixed(1)} $unit',
                            style: caption,
                          ),
                        ],
                      ),
                    ),
                    if (widget.xAxisLabels case final x?)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(x.first, style: caption),
                          Text(x.last, style: caption),
                        ],
                      ),
                  ],
                ),
                if (widget.showTooltip && tip != null)
                  Positioned(
                    left: coords[tip].dx / _viewW * width + 10,
                    top: coords[tip].dy - 50,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: p.backgroundElevated,
                        border: Border.all(color: p.border),
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x1A000000),
                            offset: Offset(0, 2),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            points[tip].x.toStringAsFixed(1),
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: p.brand,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            '${points[tip].y.toStringAsFixed(1)} $unit',
                            style: TextStyle(color: p.foreground, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter(this.coords, this.stroke, this.card, this.grid);

  final List<Offset> coords;
  final Color stroke;
  final Color card;
  final Color grid;

  @override
  void paint(Canvas canvas, Size size) {
    // SVG "xMidYMid meet" in a 320×150 viewBox.
    final scale = math.min(size.width / _viewW, size.height / _viewH);
    canvas.translate(
      (size.width - _viewW * scale) / 2,
      (size.height - _viewH * scale) / 2,
    );
    canvas.scale(scale);

    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (final t in const [0.25, 0.5, 0.75]) {
      final y = _padY + t * (_viewH - _padY * 2);
      for (var x = _padX; x < _viewW - _padX; x += 7) {
        canvas.drawLine(
          Offset(x, y),
          Offset(math.min(x + 3, _viewW - _padX), y),
          gridPaint,
        );
      }
    }

    canvas.drawPath(
      Path()..addPolygon(coords, false),
      Paint()
        ..color = stroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    final fill = Paint()..color = stroke;
    final inner = coords.length > 2
        ? coords.sublist(1, coords.length - 1)
        : const <Offset>[];
    for (final (i, c) in inner.indexed) {
      if (i == 0) {
        canvas.drawCircle(c, 6, fill);
      } else {
        canvas.drawCircle(c, 3, Paint()..color = card);
        canvas.drawCircle(
          c,
          3,
          Paint()
            ..color = stroke
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      }
    }
    canvas.drawCircle(coords.first, 6, fill);
    canvas.drawCircle(coords.last, coords.length == 1 ? 6 : 4, fill);
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.coords != coords ||
      old.stroke != stroke ||
      old.card != card ||
      old.grid != grid;
}
