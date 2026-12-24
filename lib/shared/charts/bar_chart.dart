// Port of legacy-rn/src/components/charts/bar-chart.tsx: one bar per point,
// or two side by side when a comparison series is given. Both series share
// one scale.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../widgets/tw.dart';

typedef BarChartPoint = ({String label, double value});

const _height = 140.0;

class BarChart extends ConsumerWidget {
  const BarChart({
    super.key,
    required this.data,
    this.color,
    this.compareData,
    this.compareColor,
  });

  final List<BarChartPoint> data;
  final Color? color;

  /// Drawn beside [data], matched by index (both come from one set of month
  /// buckets).
  final List<BarChartPoint>? compareData;
  final Color? compareColor;

  static double barHeight(double value, double max) {
    final h = value / max * _height;
    final floor = value > 0 ? 6.0 : 2.0;
    return h > floor ? h : floor;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final f = ref.watch(appFormatProvider);
    final barColor = color ?? p.amber;
    final secondColor = compareColor ?? p.live;
    final compare = compareData;
    final paired = compare != null && compare.isNotEmpty;
    var max = 1.0;
    for (final d in [...data, ...?compare]) {
      if (d.value > max) max = d.value;
    }
    final valueStyle = tw(
      TwSize.px10,
      TwWeight.regular,
      p.foregroundMuted,
      mono: true,
    );

    Widget bar(double value, Color fill, {bool expand = true}) => Container(
      height: barHeight(value, max),
      width: expand ? null : double.infinity,
      decoration: BoxDecoration(
        color: value > 0 ? fill : p.border,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(radiusLg),
        ),
      ),
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: sp(2),
      children: [
        for (final (i, d) in data.indexed)
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: sp(1.5),
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  spacing: sp(0.5),
                  children: [
                    // Flexible: a narrow column wraps the figure, as RN does.
                    Flexible(
                      child: Text(
                        d.value > 0 ? f.compact(d.value) : '',
                        textAlign: TextAlign.center,
                        style: valueStyle,
                      ),
                    ),
                    if (paired && i < compare.length && compare[i].value > 0)
                      Flexible(
                        child: Text(
                          f.compact(compare[i].value),
                          textAlign: TextAlign.center,
                          style: valueStyle,
                        ),
                      ),
                  ],
                ),
                if (paired)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    spacing: sp(0.5),
                    children: [
                      Expanded(child: bar(d.value, barColor)),
                      Expanded(
                        child: i < compare.length
                            ? bar(compare[i].value, secondColor)
                            : const SizedBox.shrink(),
                      ),
                    ],
                  )
                else
                  bar(d.value, barColor, expand: false),
                Text(
                  d.label,
                  style: tw(TwSize.xs, TwWeight.regular, p.foregroundMuted),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
