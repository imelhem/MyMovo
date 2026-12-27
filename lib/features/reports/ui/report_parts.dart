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
          constraints: const BoxConstraints(minHeight: 104),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: tw(
                  TwSize.base,
                  TwWeight.regular,
                  p.foregroundMuted,
                ).copyWith(fontSize: 14),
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
                        TwWeight.medium,
                        tone,
                        mono: true,
                      ).copyWith(fontSize: 26),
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
    // App UI design: the tab's lead figure as its headline, the rest as a
    // grid of cards, two a row on a phone (legacy scrolled one row sideways).
    // Only figures with something to show (legacy's carousel hid the blank
    // ones off screen); the lead is the first sum of money that has one.
    final shown = [
      for (final w in widgets)
        if (_hasValue(w)) w,
    ];
    final lead =
        shown.where((w) => w.kind == MetricKind.money).firstOrNull ??
        shown.firstOrNull;
    final rest = [
      for (final w in shown)
        if (!identical(w, lead)) w,
    ];
    final perRow = width >= gridMinWidth ? cardsPerRow(width) : 2;
    final cardWidth =
        ((width - screenPadding - cardGap * (perRow - 1)) / perRow)
            .floorToDouble();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: sp(4),
      children: [
        if (lead != null) ReportHeadline(widget: lead, tab: tab),
        if (rest.isNotEmpty)
          Wrap(
            spacing: cardGap,
            runSpacing: cardGap,
            children: [
              for (final w in rest)
                StatTile(
                  key: ValueKey(w.key),
                  widget: w,
                  tab: tab,
                  width: cardWidth,
                ),
            ],
          ),
      ],
    );
  }
}

bool _hasValue(ReportWidget w) {
  bool ok(double? v) => v != null && v.isFinite;
  final units = w.byUnit;
  if (units != null && units.length > 1) return units.any((r) => ok(r.value));
  return ok(w.value);
}

/// App UI design: a report tab opens on its lead figure in large type, with
/// what it measures beneath.
class ReportHeadline extends ConsumerWidget {
  const ReportHeadline({super.key, required this.widget, required this.tab});

  final ReportWidget widget;
  final String tab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final f = ref.watch(appFormatProvider);
    final label = reportString(l, 'reports.widgets.$tab.${widget.key}');
    final breakdown = widget.byUnit;
    final multi = breakdown != null && breakdown.length > 1;
    final unit = !multi && breakdown != null && breakdown.isNotEmpty
        ? unitSuffix(breakdown.first.unit)
        : null;
    final String value = multi
        ? [
            for (final r in breakdown)
              compactValue(
                f,
                widget.kind,
                r.value ?? double.nan,
                unitSuffix(r.unit),
              ),
          ].join(' · ')
        : _fullValue(f, widget.kind, widget.value ?? double.nan, unit);
    return Semantics(
      key: const Key('report-headline'),
      label: '$label: $value',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 2,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              value,
              maxLines: 1,
              style: tw(
                TwSize.x2l,
                TwWeight.semibold,
                widget.kind == MetricKind.money && (widget.value ?? 0) < 0
                    ? p.danger
                    : p.foreground,
                mono: true,
              ).copyWith(fontSize: 34, height: 40 / 34),
            ),
          ),
          Text(
            label,
            style: tw(
              TwSize.base,
              TwWeight.regular,
              p.foregroundMuted,
            ).copyWith(fontSize: 15),
          ),
        ],
      ),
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
                color: p.brand,
                compareData: second?.points,
                compareColor: p.amberFill,
                highlight: chart.key.startsWith('monthly') ? p.amberFill : null,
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
                                    ? p.brand
                                    : p.amberFill,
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
          body = _BreakdownBars(
            slices: shown,
            unit: switch (chart.key) {
              'fuelTypeDistribution' => _Unit.litres,
              'routeTypeDistribution' => _Unit.count,
              _ => _Unit.money,
            },
          );
        }
    }

    final bar = chart;
    final scrolls = bar is BarChartSpec && bar.key.startsWith('vehicle');
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: sp(4),
        children: [
          Text(
            title,
            style: tw(
              TwSize.base,
              TwWeight.semibold,
              p.foreground,
            ).copyWith(fontSize: 17),
          ),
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

enum _Unit { money, litres, count }

/// App UI design: a breakdown as labelled bars, largest first in amber,
/// under a sentence naming the biggest share.
class _BreakdownBars extends ConsumerWidget {
  const _BreakdownBars({required this.slices, required this.unit});

  final List<Slice> slices;
  final _Unit unit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final f = ref.watch(appFormatProvider);
    final sorted = [...slices]..sort((a, b) => b.value.compareTo(a.value));
    final max = sorted.first.value <= 0 ? 1.0 : sorted.first.value.toDouble();
    String value(num v) => switch (unit) {
      _Unit.money => f.money(v),
      _Unit.litres => '${f.compact(v)} ${l.commonUnitsLiter}',
      _Unit.count => f.compact(v),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: sp(3),
      children: [
        if (sorted.length > 1)
          Text(
            l.reportsBiggestShare(sorted.first.label),
            style: tw(
              TwSize.lg,
              TwWeight.bold,
              p.foreground,
            ).copyWith(fontSize: 19),
          ),
        for (final (i, s) in sorted.indexed)
          Semantics(
            label: '${s.label}: ${value(s.value)}',
            excludeSemantics: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: sp(1.5),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        s.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tw(TwSize.base, TwWeight.regular, p.foreground),
                      ),
                    ),
                    Text(
                      value(s.value),
                      style: tw(
                        TwSize.base,
                        TwWeight.medium,
                        p.foreground,
                        mono: true,
                      ),
                    ),
                  ],
                ),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    height: 10,
                    color: p.backgroundElevated,
                    alignment: AlignmentDirectional.centerStart,
                    child: FractionallySizedBox(
                      widthFactor: (s.value / max).clamp(0.0, 1.0).toDouble(),
                      heightFactor: 1,
                      child: ColoredBox(color: i == 0 ? p.amberFill : p.brand),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
