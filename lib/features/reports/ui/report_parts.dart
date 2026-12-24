// Port of legacy-rn/src/components/reports/report-parts.tsx: KPI tiles in a
// carousel (wrap grid at ≥ 900 wide, never narrower than 180) and the chart
// card that picks bar, line or donut for a ChartSpec.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/format.dart';
import '../../../app/ionicons.dart';
import '../../../app/providers.dart';
import '../../../app/theme.dart';
import '../../../domain/reports/types.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../../l10n/report_strings.dart';
import '../../../shared/alert.dart';
import '../../../shared/charts/bar_chart.dart';
import '../../../shared/charts/donut_chart.dart';
import '../../../shared/charts/line_chart.dart';
import '../../../shared/widgets/tw.dart';
import 'tile_metrics.dart' hide fullValue;

/// Below this width, cards sit in a carousel; above it, a wrap grid.
const gridMinWidth = 900.0;

/// How many cards fit without any dropping under [minCard].
int cardsPerRow(double screenWidth) {
  final available = screenWidth - screenPadding;
  if (screenWidth >= gridMinWidth) {
    final n = ((available + cardGap) / (minCard + cardGap)).floor();
    return n > 2 ? n : 2;
  }
  return (available - cardGap) / 2 >= minCard ? 2 : 1;
}

double kpiCardWidth(double screenWidth) {
  final perRow = cardsPerRow(screenWidth);
  final w = (screenWidth - screenPadding - cardGap * (perRow - 1)) / perRow;
  return w.clamp(minCard, maxCard);
}

/// This file's own legacy copy: a distance without a unit is the raw number.
String _fullValue(AppFormat f, MetricKind kind, double value, String? unit) {
  if (!value.isFinite) return '—';
  return switch (kind) {
    MetricKind.money => f.money(value),
    MetricKind.distance =>
      unit != null
          ? f.km(value, unit == 'mi' ? 'mi' : 'km')
          : jsNumberString(value),
    MetricKind.electricConsumption =>
      '${f.compact(value)} kWh/100 ${unit == 'mi' ? 'mi' : 'km'}',
    MetricKind.efficiency => f.efficiency(value),
    MetricKind.pricePerVolume => '${f.money(value)}/${unit ?? 'L'}',
    MetricKind.pricePerDistance => '${f.money(value)}/${unit ?? 'km'}',
    _ => f.compact(value),
  };
}

TextStyle _caption(AppPalette p) => tw(
  TwSize.xs,
  TwWeight.medium,
  p.foregroundMuted,
).copyWith(letterSpacing: TwSize.xs.size * 0.025);

class StatTile extends ConsumerWidget {
  const StatTile({
    super.key,
    required this.widget,
    required this.tab,
    required this.width,
  });

  final ReportWidget widget;
  final String tab;
  final double width;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final f = ref.watch(appFormatProvider);
    final label = reportString(l, 'reports.widgets.$tab.${widget.key}');
    final breakdown = widget.byUnit;
    final multi = breakdown != null && breakdown.length > 1;
    final single = breakdown != null && breakdown.isNotEmpty
        ? unitSuffix(breakdown.first.unit)
        : null;
    final unit = multi ? null : single;
    final primary = multi ? null : widget.value;
    final shown = multi
        ? null
        : compactValue(f, widget.kind, primary ?? double.nan, unit);
    final exact = multi
        ? null
        : _fullValue(f, widget.kind, primary ?? double.nan, unit);
    final tone = widget.kind == MetricKind.money && (widget.value ?? 0) < 0
        ? p.danger
        : p.foreground;

    return Semantics(
      button: true,
      label: multi
          ? [
              for (final r in breakdown)
                '${r.unit?.name ?? 'volume'} ${r.value == null ? '—' : jsNumberString(r.value!)}',
            ].join(', ')
          : '$label: ${exact ?? '—'}',
      hint: multi ? null : l.reportsKpiShowFullValue,
      excludeSemantics: true,
      child: Pressed(
        opacity: 0.7,
        onTap: () {
          if (multi || primary == null || shown == exact) return;
          showAlert(context, label, exact);
        },
        child: Container(
          width: width,
          constraints: BoxConstraints(minHeight: sp(11)),
          padding: EdgeInsets.all(sp(4)),
          decoration: BoxDecoration(
            color: p.card,
            border: Border.all(color: p.border),
            borderRadius: BorderRadius.circular(radius2xl),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                label.toUpperCase(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: _caption(p),
              ),
              if (multi)
                Padding(
                  padding: EdgeInsets.only(top: sp(1.5)),
                  child: Column(
                    spacing: sp(1),
                    children: [
                      for (final r in breakdown)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              unitSuffix(r.unit),
                              style: tw(
                                TwSize.px11,
                                TwWeight.regular,
                                p.foregroundMuted,
                              ),
                            ),
                            Text(
                              compactValue(
                                f,
                                widget.kind,
                                r.value ?? double.nan,
                                unitSuffix(r.unit),
                              ),
                              style: tw(
                                TwSize.sm,
                                TwWeight.semibold,
                                p.foreground,
                                mono: true,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                )
              else
                Padding(
                  padding: EdgeInsets.only(top: sp(1)),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      shown!,
                      maxLines: 1,
                      style: tw(
                        TwSize.x2l,
                        TwWeight.semibold,
                        tone,
                        mono: true,
                      ),
                    ),
                  ),
                ),
              if (widget.secondaryKey != null && widget.secondaryValue != null)
                Padding(
                  padding: EdgeInsets.only(top: sp(0.5)),
                  child: Text(
                    reportString(
                      l,
                      'reports.widgets.$tab.${widget.secondaryKey}',
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tw(TwSize.px11, TwWeight.regular, p.foregroundMuted),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class KpiRow extends StatelessWidget {
  const KpiRow({super.key, required this.widgets, required this.tab});

  final List<ReportWidget> widgets;
  final String tab;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final cardWidth = kpiCardWidth(width);
    final tiles = [
      for (final w in widgets)
        StatTile(key: ValueKey(w.key), widget: w, tab: tab, width: cardWidth),
    ];
    if (width >= gridMinWidth) {
      return Wrap(spacing: cardGap, runSpacing: cardGap, children: tiles);
    }
    // Legacy's `style={{ gap }}` on the ScrollView never reached the cards,
    // so they sit edge to edge, with pr-4 after the last.
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsetsDirectional.only(end: sp(4)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: tiles),
    );
  }
}

class ChartCard extends StatelessWidget {
  const ChartCard({
    super.key,
    required this.chart,
    required this.tab,
    this.sliceFilter,
  });

  final ChartSpec chart;
  final String tab;

  /// Shows only this donut slice; presentation only.
  final String? sliceFilter;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final colors = p.chart;
    final title = reportString(l, 'reports.charts.$tab.${chart.key}');

    Widget? body;
    switch (chart) {
      case BarChartSpec(:final series):
        final first = series.firstOrNull;
        final second = series.length > 1 ? series[1] : null;
        if (first != null && first.points.isNotEmpty) {
          body = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              BarChart(
                data: first.points,
                color: colors[0],
                compareData: second?.points,
                compareColor: colors[3],
              ),
              if (second != null)
                Padding(
                  padding: EdgeInsets.only(top: sp(3)),
                  child: Wrap(
                    spacing: sp(4),
                    runSpacing: sp(4),
                    children: [
                      for (final s in [first, second])
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: sp(1.5),
                          children: [
                            Container(
                              width: sp(2.5),
                              height: sp(2.5),
                              decoration: BoxDecoration(
                                color: identical(s, first)
                                    ? colors[0]
                                    : colors[3],
                                shape: BoxShape.circle,
                              ),
                            ),
                            Text(
                              reportString(l, s.nameKey),
                              style: tw(
                                TwSize.xs,
                                TwWeight.regular,
                                p.foregroundMuted,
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
      case LineChartSpec(:final points, :final unitKey):
        if (points.length >= 2) {
          body = unitKey == null
              ? LineChart(points: points, color: p.brand)
              : LineChart(
                  points: points,
                  color: p.brand,
                  yUnit: reportString(l, unitKey),
                );
        }
      case DonutChartSpec(:final slices):
        final shown = sliceFilter == null
            ? slices
            : [
                for (final s in slices)
                  if (s.label == sliceFilter) s,
              ];
        if (shown.isNotEmpty) {
          body = DonutChart(
            data: [
              for (final (i, s) in shown.indexed)
                (
                  label: s.label,
                  value: s.value,
                  color: colors[i % colors.length],
                ),
            ],
          );
        }
    }

    final bar = chart;
    final scrolls = bar is BarChartSpec && bar.key.startsWith('vehicle');
    return Container(
      padding: EdgeInsets.all(sp(4)),
      decoration: BoxDecoration(
        color: p.card,
        border: Border.all(color: p.border),
        borderRadius: BorderRadius.circular(radius3xl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: sp(4),
        children: [
          Text(title, style: tw(TwSize.base, TwWeight.semibold, p.foreground)),
          if (body != null && scrolls)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: [
                  280.0,
                  (bar.series.firstOrNull?.points.length ?? 0) * 110.0,
                ].reduce((a, b) => a > b ? a : b),
                child: body,
              ),
            )
          else
            body ??
                Padding(
                  padding: EdgeInsets.symmetric(vertical: sp(6)),
                  child: Column(
                    spacing: sp(1.5),
                    children: [
                      Icon(
                        Ionicons.statsChartOutline,
                        size: 22,
                        color: p.foregroundMuted,
                      ),
                      Text(
                        l.reportsEmptyNoData,
                        textAlign: TextAlign.center,
                        style: tw(
                          TwSize.sm,
                          TwWeight.regular,
                          p.foregroundMuted,
                        ),
                      ),
                    ],
                  ),
                ),
        ],
      ),
    );
  }
}
