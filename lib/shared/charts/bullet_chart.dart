// Port of legacy-rn/src/components/charts/bullet-chart.tsx: value bar,
// target marker and three qualitative bands, with every reading also
// given as text.
import 'package:material_ui/material_ui.dart';

import '../../app/format.dart' show jsNumberString;
import '../../app/theme.dart';
import '../hooks/dynamic_type.dart';
import '../widgets/tw.dart';

enum BulletStatusTone { good, warn, bad }

typedef BulletStatus = ({String label, BulletStatusTone tone});

const _viewWidth = 280.0;
const _padLeft = 2.0;
const _padRight = 2.0;
const _padTop = 6.0;
const _padBottom = 4.0;

/// The chart geometry in its 280-wide coordinate space.
class BulletGeometry {
  BulletGeometry({
    required num value,
    required num target,
    required List<num> ranges,
    this.viewWidth = _viewWidth,
  }) {
    final bounds = [...ranges]..sort();
    bandOneEnd = bounds[0];
    bandTwoEnd = bounds[1];
    final axisMax = bounds[2];
    axisMin = [bandOneEnd, value, target].reduce((a, b) => a < b ? a : b);
    final axisMaxValue = [
      bandTwoEnd,
      axisMax,
      value,
      target,
    ].reduce((a, b) => a > b ? a : b);
    final span = axisMaxValue - axisMin;
    axisSpan = span == 0 ? 1 : span;
    valueX = scaleX(value);
    targetX = scaleX(target);
  }

  final double viewWidth;
  late final num bandOneEnd;
  late final num bandTwoEnd;
  late final num axisMin;
  late final num axisSpan;
  late final double valueX;
  late final double targetX;

  double get trackLeft => _padLeft;
  double get trackRight => viewWidth - _padRight;
  double get trackWidth => trackRight - trackLeft;

  double scaleX(num input) =>
      trackLeft + ((input - axisMin) / axisSpan) * trackWidth;

  /// Band rectangles as (start, width), clamped so none is negative.
  List<(double, double)> get bands {
    final one = scaleX(axisMin);
    final oneEnd = scaleX(bandOneEnd);
    final twoEnd = scaleX(bandTwoEnd);
    double pos(double v) => v < 0 ? 0 : v;
    return [
      (one, pos(oneEnd - one)),
      (oneEnd, pos(twoEnd - oneEnd)),
      (twoEnd, pos(trackRight - twoEnd)),
    ];
  }
}

class BulletChart extends StatelessWidget {
  const BulletChart({
    super.key,
    required this.value,
    required this.target,
    required this.ranges,
    this.height = 34,
    this.valueSuffix = '',
    this.formatValue,
    this.label,
    this.rangeLabels,
    this.status,
    this.targetLabel = 'Target',
    this.animationDuration = const Duration(milliseconds: 800),
    this.lowerIsBetter = false,
  });

  final num value;
  final num target;

  /// Ascending: [band-1 end, band-2 end, axis maximum].
  final List<num> ranges;
  final double height;
  final String valueSuffix;
  final String Function(num value)? formatValue;
  final String? label;
  final List<String>? rangeLabels;
  final BulletStatus? status;
  final String targetLabel;
  final Duration animationDuration;

  /// The good band is the low end; only the colours mirror.
  final bool lowerIsBetter;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final labelSize = scaledFontSize(context, 12, max: 15);
    final valueSize = scaledFontSize(context, 15, max: 19);
    final detailSize = scaledFontSize(context, 10, max: 13);
    final legendSize = scaledFontSize(context, 9, max: 12);
    final g = BulletGeometry(value: value, target: target, ranges: ranges);
    final rangeColors = [
      for (final c
          in lowerIsBetter
              ? [p.live, p.amber, p.danger]
              : [p.danger, p.amber, p.live])
        c.withValues(alpha: 0.32),
    ];
    final statusColor = switch (status?.tone) {
      BulletStatusTone.good => p.live,
      BulletStatusTone.bad => p.danger,
      _ => p.amber,
    };
    final displayValue =
        formatValue?.call(value) ?? '${value.toStringAsFixed(1)}$valueSuffix';
    final displayTarget =
        formatValue?.call(target) ?? '${jsNumberString(target)}$valueSuffix';
    final description = [
      'Bullet chart for ${label ?? 'metric'}.',
      'Current value: $displayValue.',
      'Target: $displayTarget.',
      if (status != null) 'Status: ${status!.label}.',
      if (rangeLabels case final r?) 'Bands: ${r[0]}, ${r[1]}, ${r[2]}.',
    ].join(' ');
    final barTarget = (g.valueX - g.trackLeft).clamp(0, double.infinity);
    final duration = reduceMotion ? Duration.zero : animationDuration;

    return Semantics(
      label: description,
      image: true,
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (label != null)
              Text(
                label!,
                style: TextStyle(
                  fontSize: labelSize,
                  fontWeight: FontWeight.w600,
                  color: p.foreground,
                ),
              ),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: duration,
              curve: Curves.easeOutCubic,
              builder: (context, t, _) => CustomPaint(
                size: Size(double.infinity, height),
                painter: _BulletPainter(
                  geometry: g,
                  height: height,
                  bandColors: rangeColors,
                  barWidth: barTarget * t,
                  // The marker fades in over half the duration (ease-out quad).
                  targetOpacity: Curves.easeOutQuad.transform(
                    (t * 2).clamp(0.0, 1.0),
                  ),
                  foreground: p.foreground,
                  brand: p.brand,
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.only(top: sp(1)),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                spacing: sp(2),
                children: [
                  Flexible(
                    child: Text(
                      displayValue,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: valueSize,
                        fontWeight: FontWeight.w700,
                        color: p.foreground,
                      ),
                    ),
                  ),
                  if (status != null)
                    Text(
                      status!.label,
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: detailSize,
                        fontWeight: FontWeight.w700,
                        color: statusColor,
                      ),
                    ),
                ],
              ),
            ),
            Text(
              '$targetLabel: $displayTarget',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: detailSize, color: p.foregroundMuted),
            ),
            if (rangeLabels case final labels?)
              Padding(
                padding: EdgeInsets.only(top: sp(1)),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: sp(2),
                  children: [
                    for (var i = 0; i < labels.length; i++)
                      Expanded(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: sp(1),
                          children: [
                            Container(
                              margin: EdgeInsets.only(top: sp(0.5)),
                              width: sp(2),
                              height: sp(2),
                              decoration: BoxDecoration(
                                color: rangeColors[i],
                                shape: BoxShape.circle,
                              ),
                            ),
                            Flexible(
                              child: Text(
                                labels[i],
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: legendSize,
                                  height: (legendSize + 2) / legendSize,
                                  color: p.foregroundMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BulletPainter extends CustomPainter {
  _BulletPainter({
    required this.geometry,
    required this.height,
    required this.bandColors,
    required this.barWidth,
    required this.targetOpacity,
    required this.foreground,
    required this.brand,
  });

  final BulletGeometry geometry;
  final double height;
  final List<Color> bandColors;
  final double barWidth;
  final double targetOpacity;
  final Color foreground;
  final Color brand;

  @override
  void paint(Canvas canvas, Size size) {
    // viewBox="0 0 280 h" at width 100%: scale x to fit (preserveAspectRatio
    // xMidYMid meet), centred.
    final scale = (size.width / geometry.viewWidth).clamp(
      0.0,
      size.height / height,
    );
    canvas
      ..save()
      ..translate(
        (size.width - geometry.viewWidth * scale) / 2,
        (size.height - height * scale) / 2,
      )
      ..scale(scale);
    final bandHeight = height - _padTop - _padBottom;
    final bands = geometry.bands;
    for (var i = 0; i < 3; i++) {
      canvas.drawRect(
        Rect.fromLTWH(bands[i].$1, _padTop, bands[i].$2, bandHeight),
        Paint()..color = bandColors[i],
      );
    }
    canvas.drawLine(
      Offset(geometry.targetX, _padTop - 3),
      Offset(geometry.targetX, height - _padBottom + 3),
      Paint()
        ..color = foreground.withValues(alpha: foreground.a * targetOpacity)
        ..strokeWidth = 3,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          geometry.trackLeft,
          _padTop + 5,
          barWidth,
          height - _padTop - _padBottom - 10,
        ),
        const Radius.circular(3),
      ),
      Paint()..color = brand,
    );
    canvas
      ..drawLine(
        Offset(geometry.valueX, _padTop - 3),
        Offset(geometry.valueX, height - _padBottom + 3),
        Paint()
          ..color = brand
          ..strokeWidth = 3,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_BulletPainter old) =>
      old.barWidth != barWidth ||
      old.targetOpacity != targetOpacity ||
      old.geometry != geometry ||
      old.foreground != foreground ||
      old.brand != brand;
}
