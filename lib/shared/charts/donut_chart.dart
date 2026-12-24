// Port of legacy-rn/src/components/charts/donut-chart.tsx: a 160px ring of
// slices with the compact total in the middle and a percentage legend.
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/format.dart' show jsNumberString;
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../widgets/tw.dart';

typedef DonutSlice = ({String label, double value, Color color});

const _size = 160.0;
const _stroke = 26.0;
const _r = (_size - _stroke) / 2;
const _c = 2 * math.pi * _r;

/// Legacy passes the (possibly fractional) total as the plural count and
/// i18next prints it raw; the ARB placeholder is an int, so the plural
/// form comes from the rounded value and the raw number is put back.
String donutCaption(AppLocalizations l, double total) {
  final n = total.round();
  final whole = total == n;
  final text = l.commonExpenseCount(whole ? n : 2);
  return whole ? text : text.replaceFirst('2', jsNumberString(total));
}

class DonutChart extends ConsumerWidget {
  const DonutChart({super.key, required this.data});

  final List<DonutSlice> data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final f = ref.watch(appFormatProvider);
    final l = AppLocalizations.of(context);
    final total = data.fold<double>(0, (a, d) => a + d.value);
    if (total <= 0) return const SizedBox.shrink();
    return Row(
      spacing: sp(5),
      children: [
        SizedBox.square(
          dimension: _size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: CustomPaint(painter: _DonutPainter(data, total, p.card)),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    f.compact(total),
                    style: tw(
                      TwSize.x2l,
                      TwWeight.bold,
                      p.foreground,
                      mono: true,
                    ),
                  ),
                  Text(
                    donutCaption(l, total),
                    style: tw(TwSize.xs, TwWeight.regular, p.foregroundMuted),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: Column(
            spacing: sp(2),
            children: [
              for (final d in data)
                Row(
                  spacing: sp(2),
                  children: [
                    Container(
                      width: sp(3),
                      height: sp(3),
                      decoration: BoxDecoration(
                        color: d.color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        d.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tw(TwSize.px13, TwWeight.regular, p.foreground),
                      ),
                    ),
                    Text(
                      '${(d.value / total * 100).toStringAsFixed(0)}%',
                      style: tw(
                        TwSize.px13,
                        TwWeight.medium,
                        p.foregroundMuted,
                        mono: true,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter(this.data, this.total, this.track);

  final List<DonutSlice> data;
  final double total;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / _size;
    canvas.scale(scale);
    final center = const Offset(_size / 2, _size / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _stroke;
    canvas.drawCircle(center, _r, paint..color = track);
    final rect = Rect.fromCircle(center: center, radius: _r);
    var start = 0.0;
    for (final d in data) {
      final dash = d.value / total * _c;
      // Legacy dash: max(dash - 2, 0.5) along the circumference, from -90°.
      final visible = math.max(dash - 2, 0.5);
      canvas.drawArc(
        rect,
        -math.pi / 2 + start / _r,
        visible / _r,
        false,
        paint..color = d.color,
      );
      start += dash;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.data != data || old.total != total || old.track != track;
}
