// Port of legacy-rn/src/components/reports/summary-grid.tsx: the General
// tab's four KPI cards (three bullet charts and a stat tile) and its
// two-column summary cards. Figures are looked up by key, never re-derived;
// empty values display as zero.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/ionicons.dart';
import '../../../app/providers.dart';
import '../../../app/theme.dart';
import '../../../domain/reports/types.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../../l10n/report_strings.dart';
import '../../../shared/alert.dart';
import '../../../shared/widgets/kpi_card.dart';
import '../../../shared/widgets/tw.dart';
import 'tile_metrics.dart';

const _icons = {
  'balance': Ionicons.walletOutline,
  'incomeTotal': Ionicons.trendingUp,
  'costTotal': Ionicons.trendingDown,
  'distanceTotal': Ionicons.speedometerOutline,
};

ReportWidget? _pick(List<ReportWidget> widgets, String key) =>
    widgets.where((w) => w.key == key).firstOrNull;

/// Net balance against break-even: left of zero is a loss.
List<num> balanceRanges(num value) {
  final abs = value.abs();
  return [0, 0, abs * 2 > 1000 ? abs * 2 : 1000];
}

/// A figure against the one it must cover: half, break-even, 1.25 × top.
List<num> coverageRanges(num value, num against) {
  var top = 1.0;
  for (final v in [value, against]) {
    if (v > top) top = v.toDouble();
  }
  return [against * 0.5, against, top * 1.25];
}

class SummaryGrid extends ConsumerWidget {
  const SummaryGrid({super.key, required this.widgets, required this.tab});

  final List<ReportWidget> widgets;
  final String tab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(appFormatProvider);
    String label(String key) => reportString(l, 'reports.widgets.$tab.$key');
    final balance = _pick(widgets, 'balance');
    final income = _pick(widgets, 'incomeTotal');
    final cost = _pick(widgets, 'costTotal');
    final distance = _pick(widgets, 'distanceTotal');
    final avgCost = _pick(widgets, 'avgCostPerDistance');
    final b = balance?.value ?? 0, i = income?.value ?? 0, c = cost?.value ?? 0;

    return LayoutBuilder(
      builder: (context, box) {
        final available = box.maxWidth.isFinite
            ? box.maxWidth
            : MediaQuery.sizeOf(context).width - screenPadding;
        final columns = available >= minCard * 2 + cardGap ? 2 : 1;
        final cardWidth = (available - cardGap * (columns - 1)) / columns;
        final chartColumns = available >= 220 * 2 + cardGap ? 2 : 1;
        final chartWidth =
            (available - cardGap * (chartColumns - 1)) / chartColumns;
        Widget sized(Widget child) => SizedBox(width: chartWidth, child: child);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: sp(4),
          children: [
            // App UI design: the answer first, in words, then the charts.
            if (i != 0 || c != 0)
              AnswerCard(
                earnedLabel: label('incomeTotal'),
                spentLabel: label('costTotal'),
                earned: i,
                spent: c,
              ),
            Wrap(
              spacing: sp(3),
              runSpacing: sp(3),
              children: [
                sized(
                  KpiCard(
                    fill: false,
                    icon: Ionicons.walletOutline,
                    compareToTarget: true,
                    label: label('balance'),
                    value: b,
                    target: 0,
                    ranges: balanceRanges(b),
                    rangeLabels: [
                      l.maintenanceFleetRangesNetLoss,
                      l.maintenanceFleetRangesNetBreakEven,
                      l.maintenanceFleetRangesNetProfit,
                    ],
                    targetLabel: l.maintenanceFleetRangesNetBreakEven,
                    formatValue: f.money,
                  ),
                ),
                sized(
                  KpiCard(
                    fill: false,
                    icon: Ionicons.trendingUp,
                    compareToTarget: true,
                    label: label('incomeTotal'),
                    value: i,
                    target: c,
                    ranges: coverageRanges(i, c),
                    rangeLabels: [
                      l.maintenanceFleetRangesIncomeBelowCost,
                      l.maintenanceFleetRangesIncomeBreakEven,
                      l.maintenanceFleetRangesIncomeAboveCost,
                    ],
                    targetLabel: l.maintenanceFleetRangesIncomeBreakEven,
                    formatValue: f.money,
                  ),
                ),
                sized(
                  KpiCard(
                    fill: false,
                    icon: Ionicons.trendingDown,
                    compareToTarget: true,
                    label: label('costTotal'),
                    value: c,
                    target: i,
                    ranges: coverageRanges(c, i),
                    rangeLabels: [
                      l.maintenanceFleetRangesCostUnder,
                      l.maintenanceFleetRangesCostAtLimit,
                      l.maintenanceFleetRangesCostOver,
                    ],
                    targetLabel: l.maintenanceFleetRangesCostAtLimit,
                    formatValue: f.money,
                    lowerIsBetter: true,
                  ),
                ),
                sized(
                  KpiStatCard(
                    fill: false,
                    icon: Ionicons.speedometerOutline,
                    label: label('distanceTotal'),
                    value: f.km(distance?.value ?? 0, 'km'),
                    secondaryLabel: label('avgCostPerDistance'),
                    secondaryValue: f.money(avgCost?.value ?? 0),
                    tone: KpiTone.muted,
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Wrap(
                spacing: cardGap,
                runSpacing: cardGap,
                children: [
                  for (final (key, second) in const [
                    ('balance', 'incomeTotal'),
                    ('incomeTotal', 'balance'),
                    ('costTotal', 'expenseTotal'),
                    ('distanceTotal', 'avgCostPerDistance'),
                  ])
                    SummaryCard(
                      widget: _pick(widgets, key),
                      label: label(key),
                      secondaryLabel: label(second),
                      secondary: _pick(widgets, second),
                      width: cardWidth,
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class SummaryCard extends ConsumerWidget {
  const SummaryCard({
    super.key,
    required this.widget,
    required this.label,
    required this.width,
    this.secondaryLabel,
    this.secondary,
  });

  final ReportWidget? widget;
  final String label;
  final double width;
  final String? secondaryLabel;
  final ReportWidget? secondary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final f = ref.watch(appFormatProvider);
    final w = widget;
    final unit = widgetUnit(w);
    final shown = w == null
        ? null
        : compactValue(f, w.kind, w.value ?? 0, unit);
    final exact = w == null ? null : fullValue(f, w.kind, w.value ?? 0, unit);
    final tone = w?.kind == MetricKind.money && (w?.value ?? 0) < 0
        ? p.danger
        : p.foreground;
    final caption = tw(
      TwSize.xs,
      TwWeight.medium,
      p.foregroundMuted,
    ).copyWith(letterSpacing: TwSize.xs.size * 0.025);

    return Semantics(
      button: true,
      enabled: w != null,
      label: '$label: ${exact ?? l.reportsEmptyNoData}',
      excludeSemantics: true,
      child: Pressed(
        opacity: 0.7,
        onTap: w == null
            ? null
            : () {
                if (shown != exact) showAlert(context, label, exact);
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
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            spacing: sp(2),
            children: [
              Row(
                spacing: sp(2),
                children: [
                  Container(
                    width: sp(7),
                    height: sp(7),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: p.backgroundElevated,
                      borderRadius: BorderRadius.circular(radiusLg),
                    ),
                    child: Icon(
                      _icons[w?.key ?? 'balance'] ?? Ionicons.statsChartOutline,
                      size: 14,
                      color: p.brand,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      label.toUpperCase(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: caption,
                    ),
                  ),
                ],
              ),
              if (shown != null)
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    shown,
                    maxLines: 1,
                    style: tw(TwSize.xl, TwWeight.semibold, tone, mono: true),
                  ),
                )
              else
                Padding(
                  padding: EdgeInsets.symmetric(vertical: sp(1)),
                  child: Row(
                    spacing: sp(1.5),
                    children: [
                      Icon(
                        Ionicons.removeCircleOutline,
                        size: 14,
                        color: p.foregroundMuted,
                      ),
                      Expanded(
                        child: Text(
                          l.reportsEmptyNoData,
                          style: tw(
                            TwSize.sm,
                            TwWeight.regular,
                            p.foregroundMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              if (secondaryLabel != null && secondary != null)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Expanded(
                      child: Text(
                        secondaryLabel!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tw(
                          TwSize.px11,
                          TwWeight.regular,
                          p.foregroundMuted,
                        ),
                      ),
                    ),
                    Text(
                      compactValue(
                        f,
                        secondary!.kind,
                        secondary!.value ?? 0,
                        widgetUnit(secondary),
                      ),
                      style: tw(
                        TwSize.xs,
                        TwWeight.regular,
                        p.foregroundMuted,
                        mono: true,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "You spent $127.73 more than you earned.", over two bars: earned (brand)
/// and spent (ink), each against the larger of the two.
class AnswerCard extends ConsumerWidget {
  const AnswerCard({
    super.key,
    required this.earnedLabel,
    required this.spentLabel,
    required this.earned,
    required this.spent,
  });

  final String earnedLabel;
  final String spentLabel;
  final num earned;
  final num spent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final f = ref.watch(appFormatProvider);
    final gap = earned - spent;
    final answer = gap < 0
        ? l.reportsAnswerLoss(f.money(-gap))
        : gap > 0
        ? l.reportsAnswerProfit(f.money(gap))
        : l.reportsAnswerEven;
    final top = earned.abs() > spent.abs() ? earned.abs() : spent.abs();
    Widget bar(String label, num value, Color color) => Row(
      spacing: sp(2.5),
      children: [
        SizedBox(
          width: 72,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: tw(TwSize.sm, TwWeight.regular, p.foreground),
          ),
        ),
        Expanded(
          child: Container(
            height: 14,
            alignment: AlignmentDirectional.centerStart,
            decoration: BoxDecoration(
              color: p.backgroundElevated,
              borderRadius: BorderRadius.circular(7),
            ),
            child: FractionallySizedBox(
              widthFactor: top == 0 ? 0 : (value.abs() / top).clamp(0.0, 1.0),
              child: Container(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(7),
                ),
              ),
            ),
          ),
        ),
        SizedBox(
          width: 88,
          child: Text(
            f.money(value),
            textAlign: TextAlign.end,
            maxLines: 1,
            style: tw(TwSize.sm, TwWeight.regular, p.foreground, mono: true),
          ),
        ),
      ],
    );
    return Container(
      key: const Key('report-answer'),
      padding: EdgeInsets.all(sp(4.5)),
      decoration: BoxDecoration(
        color: p.card,
        border: Border.all(color: p.border),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: sp(3.5),
        children: [
          Text(
            answer,
            style: TextStyle(
              fontSize: 20,
              height: 26 / 20,
              fontWeight: FontWeight.w700,
              color: p.foreground,
            ),
          ),
          bar(earnedLabel, earned, p.brand),
          bar(spentLabel, spent, p.foreground),
        ],
      ),
    );
  }
}
