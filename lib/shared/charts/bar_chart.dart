// Port of legacy-rn/src/components/charts/bar-chart.tsx: one bar per point,
// or two side by side when a comparison series is given. Both series share
// one scale.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../widgets/tw.dart';

typedef BarChartPoint = ({String label, double value});

final _month = RegExp(r'^(\d{4})-(\d{2})$');

/// App UI design: a month bucket ("2026-03") reads as its initial ("M").
String _axisLabel(String label, String lang) {
  final m = _month.firstMatch(label);
  if (m == null) return label;
  final d = DateTime(int.parse(m.group(1)!), int.parse(m.group(2)!));
  return DateFormat('MMMMM', lang).format(d);
}

const _height = 140.0;

class BarChart extends ConsumerWidget {
  const BarChart({
    super.key,
    required this.data,
    this.color,
    this.compareData,
    this.compareColor,
    this.highlight,
  });

  final List<BarChartPoint> data;
  final Color? color;

  /// Drawn beside [data], matched by index (both come from one set of month
  /// buckets).
  final List<BarChartPoint>? compareData;
  final Color? compareColor;

  /// App UI design: the tallest bar of a single series in this colour.
  final Color? highlight;

  static double barHeight(double value, double max) {
    final h = value / max * _height;
    final floor = value > 0 ? 6.0 : 2.0;
    return h > floor ? h : floor;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final f = ref.watch(appFormatProvider);
    final lang = ref.watch(languageProvider).languageCode;
    final dense = data.length > 7;
    final barColor = color ?? p.amber;
    final secondColor = compareColor ?? p.live;
    final compare = compareData;
    final paired = compare != null && compare.isNotEmpty;
    var max = 1.0;
    for (final d in [...data, ...?compare]) {
      if (d.value > max) max = d.value;
    }
    final peak = highlight == null || paired
        ? -1
        : data.indexed.fold<(int, double)>((
            -1,
            0,
          ), (best, e) => e.$2.value > best.$2 ? (e.$1, e.$2.value) : best).$1;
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
                if (paired)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    spacing: sp(0.5),
                    children: [
                      for (final (value, fill) in [
                        (d.value, barColor),
                        (
                          i < compare.length ? compare[i].value : 0.0,
                          secondColor,
                        ),
                      ])
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            spacing: sp(1),
                            children: [
                              // Each figure over its own bar, so the two
                              // never run together.
                              Text(
                                value > 0 ? f.compact(value) : '',
                                maxLines: 1,
                                overflow: TextOverflow.fade,
                                softWrap: false,
                                textAlign: TextAlign.center,
                                style: valueStyle,
                              ),
                              if (identical(fill, barColor) ||
                                  i < compare.length)
                                bar(value, fill)
                              else
                                const SizedBox.shrink(),
                            ],
                          ),
                        ),
                    ],
                  )
                else ...[
                  Text(
                    // Figures over a year of bars would run together.
                    d.value > 0 && !dense ? f.compact(d.value) : '',
                    textAlign: TextAlign.center,
                    style: valueStyle,
                  ),
                  bar(
                    d.value,
                    i == peak ? highlight! : barColor,
                    expand: false,
                  ),
                ],
                Text(
                  _axisLabel(d.label, lang),
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.fade,
                  style: tw(TwSize.xs, TwWeight.regular, p.foregroundMuted),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
