// Port of legacy-rn/src/components/kpi-card.tsx: a KPI as a bullet chart
// (KpiCard), or a plain stat tile when there is no target (KpiStatCard).
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../charts/bullet_chart.dart';
import '../hooks/dynamic_type.dart';
import 'tw.dart';

/// Legacy `bandIndexFor`: which ascending band [value] falls in.
int kpiBandIndex(num value, List<num> ranges) {
  final sorted = [...ranges]..sort();
  if (value <= sorted[0]) return 0;
  if (value <= sorted[1]) return 1;
  return 2;
}

/// The band a KPI reads as, and whether that is good.
({int band, BulletStatusTone tone}) kpiStatus({
  required num value,
  required num target,
  required List<num> ranges,
  bool lowerIsBetter = false,
  bool compareToTarget = false,
}) {
  final band = compareToTarget
      ? value < target
            ? 0
            : value > target
            ? 2
            : 1
      : kpiBandIndex(value, ranges);
  final tone = lowerIsBetter
      ? [
          BulletStatusTone.good,
          BulletStatusTone.warn,
          BulletStatusTone.bad,
        ][band]
      : [
          BulletStatusTone.bad,
          BulletStatusTone.warn,
          BulletStatusTone.good,
        ][band];
  return (band: band, tone: tone);
}

class _KpiFrame extends StatelessWidget {
  const _KpiFrame({
    required this.fill,
    required this.icon,
    required this.tint,
    required this.label,
    required this.children,
  });

  final bool fill;
  final IconData icon;
  final Color tint;
  final String label;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final card = Container(
      padding: EdgeInsets.all(sp(4)),
      decoration: BoxDecoration(
        color: p.card,
        border: Border.all(color: p.border),
        borderRadius: BorderRadius.circular(radius2xl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: sp(2),
        children: [
          Row(
            spacing: sp(2),
            children: [
              Container(
                width: sp(7),
                height: sp(7),
                decoration: BoxDecoration(
                  // `${tint}1F`: 12% alpha.
                  color: tint.withValues(alpha: 0x1F / 255),
                  borderRadius: BorderRadius.circular(radiusLg),
                ),
                child: Icon(icon, size: 15, color: tint),
              ),
              Expanded(
                child: Text(
                  label.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tw(TwSize.xs, TwWeight.medium, p.foregroundMuted)
                      .copyWith(
                        fontSize: scaledFontSize(context, 12, max: 15),
                        letterSpacing:
                            0.025 * scaledFontSize(context, 12, max: 15),
                      ),
                ),
              ),
            ],
          ),
          ...children,
        ],
      ),
    );
    return fill ? Expanded(child: card) : card;
  }
}

class KpiCard extends StatelessWidget {
  const KpiCard({
    super.key,
    required this.icon,
    this.fill = true,
    required this.label,
    required this.value,
    required this.target,
    required this.ranges,
    required this.rangeLabels,
    required this.targetLabel,
    this.formatValue,
    this.lowerIsBetter = false,
    this.compareToTarget = false,
  });

  final IconData icon;

  /// Wraps the card in [Expanded]; turn off outside a Row.
  final bool fill;
  final String label;
  final num value;
  final num target;
  final List<num> ranges;
  final List<String> rangeLabels;
  final String targetLabel;
  final String Function(num value)? formatValue;
  final bool lowerIsBetter;
  final bool compareToTarget;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = kpiStatus(
      value: value,
      target: target,
      ranges: ranges,
      lowerIsBetter: lowerIsBetter,
      compareToTarget: compareToTarget,
    );
    final tint = switch (s.tone) {
      BulletStatusTone.good => p.live,
      BulletStatusTone.bad => p.danger,
      BulletStatusTone.warn => p.amber,
    };
    return _KpiFrame(
      fill: fill,
      icon: icon,
      tint: tint,
      label: label,
      children: [
        BulletChart(
          value: value,
          target: target,
          ranges: ranges,
          rangeLabels: rangeLabels,
          status: (label: rangeLabels[s.band], tone: s.tone),
          targetLabel: targetLabel,
          formatValue: formatValue,
          lowerIsBetter: lowerIsBetter,
        ),
      ],
    );
  }
}

enum KpiTone { brand, live, amber, muted }

class KpiStatCard extends StatelessWidget {
  const KpiStatCard({
    super.key,
    required this.icon,
    this.fill = true,
    required this.label,
    required this.value,
    this.secondaryLabel,
    this.secondaryValue,
    this.tone = KpiTone.brand,
  });

  final IconData icon;
  final bool fill;
  final String label;
  final String value;
  final String? secondaryLabel;
  final String? secondaryValue;
  final KpiTone tone;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final tint = switch (tone) {
      KpiTone.live => p.live,
      KpiTone.amber => p.amber,
      KpiTone.muted => p.foregroundMuted,
      KpiTone.brand => p.brand,
    };
    final secondarySize = scaledFontSize(context, 11, max: 14);
    return _KpiFrame(
      fill: fill,
      icon: icon,
      tint: tint,
      label: label,
      children: [
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: tw(
            TwSize.lg,
            TwWeight.semibold,
            p.foreground,
            mono: true,
          ).copyWith(fontSize: scaledFontSize(context, 18, max: 22)),
        ),
        if ((secondaryLabel ?? '').isNotEmpty &&
            (secondaryValue ?? '').isNotEmpty)
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            spacing: sp(2),
            children: [
              Flexible(
                child: Text(
                  secondaryLabel!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tw(
                    TwSize.xs,
                    TwWeight.regular,
                    p.foregroundMuted,
                  ).copyWith(fontSize: secondarySize),
                ),
              ),
              Text(
                secondaryValue!,
                maxLines: 1,
                style: tw(
                  TwSize.xs,
                  TwWeight.regular,
                  p.foregroundMuted,
                  mono: true,
                ).copyWith(fontSize: secondarySize),
              ),
            ],
          ),
      ],
    );
  }
}
