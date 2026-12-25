// Port of legacy-rn/src/components/reports/period-selector.tsx: one summary
// card (entry count and the resolved period) that opens the eight period
// presets, with custom dates, in a fading bottom sheet.
import 'package:material_ui/material_ui.dart';

import '../../../app/ionicons.dart';
import '../../../app/theme.dart';
import '../../../data/activity/dashboard.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../../shared/widgets/form_fields.dart';
import '../../../shared/widgets/search_panel.dart' show rangeLabel;
import '../../../shared/widgets/tw.dart';

const periodPresets = [
  RangeKey.today,
  RangeKey.week,
  RangeKey.currentMonth,
  RangeKey.prevMonth,
  RangeKey.last3,
  RangeKey.last6,
  RangeKey.currentYear,
  RangeKey.custom,
];

class PeriodSelector extends StatelessWidget {
  const PeriodSelector({
    super.key,
    required this.range,
    required this.onRange,
    required this.customStart,
    required this.onCustomStart,
    required this.customEnd,
    required this.onCustomEnd,
    required this.entryCount,
  });

  final RangeKey range;
  final ValueChanged<RangeKey> onRange;
  final String customStart;
  final ValueChanged<String> onCustomStart;
  final String customEnd;
  final ValueChanged<String> onCustomEnd;

  /// Rows already present in the loaded dataset.
  final int entryCount;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    // The same resolver the dataset loader uses.
    final bounds = rangeBounds(range, customStart.trim(), customEnd.trim());
    final current = periodPresets.contains(range)
        ? rangeLabel(l, range)
        : l.commonTimeRangeCustomRange;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: sp(4)),
      child: Semantics(
        button: true,
        label: l.reportsPeriodChange,
        hint: l.reportsPeriodCurrent(current),
        excludeSemantics: false,
        child: Pressed(
          opacity: 0.7,
          onTap: () => _open(context),
          child: Container(
            constraints: BoxConstraints(minHeight: sp(11)),
            padding: EdgeInsets.symmetric(horizontal: sp(4)),
            decoration: BoxDecoration(
              color: p.card,
              border: Border.all(color: p.border),
              borderRadius: BorderRadius.circular(radius2xl),
            ),
            child: Row(
              spacing: sp(3),
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        l.reportsPeriodEntries(entryCount),
                        style: tw(TwSize.base, TwWeight.semibold, p.foreground),
                      ),
                      Text(
                        bounds == null
                            ? l.reportsPeriodAllTime
                            : periodRangeText(bounds.from, bounds.to),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tw(
                          TwSize.xs,
                          TwWeight.regular,
                          p.foregroundMuted,
                          mono: true,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Ionicons.calendarOutline,
                  size: 20,
                  color: p.foregroundMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _open(BuildContext context) {
    var start = customStart;
    var end = customEnd;
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: AppLocalizations.of(context).commonClose,
      barrierColor: const Color(0x80000000),
      transitionDuration: const Duration(milliseconds: 200),
      transitionBuilder: (context, animation, _, child) =>
          FadeTransition(opacity: animation, child: child),
      pageBuilder: (dialog, _, _) => StatefulBuilder(
        builder: (dialog, setSheet) {
          final p = dialog.palette;
          final l = AppLocalizations.of(dialog);
          void close() => Navigator.of(dialog).pop();
          return Align(
            alignment: Alignment.bottomCenter,
            child: Material(
              type: MaterialType.transparency,
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.all(sp(4)).add(
                  EdgeInsets.only(bottom: MediaQuery.paddingOf(dialog).bottom),
                ),
                decoration: BoxDecoration(
                  color: p.card,
                  border: Border(top: BorderSide(color: p.border)),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(20),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: EdgeInsets.only(bottom: sp(3)),
                      child: Text(
                        l.reportsPeriodTitle,
                        style: tw(TwSize.lg, TwWeight.semibold, p.foreground),
                      ),
                    ),
                    ConstrainedBox(
                      constraints: BoxConstraints(maxHeight: sp(72)),
                      child: ListView(
                        shrinkWrap: true,
                        padding: EdgeInsets.zero,
                        children: [
                          for (final key in periodPresets)
                            _preset(p, l, key, () {
                              onRange(key);
                              close();
                            }),
                        ],
                      ),
                    ),
                    if (range == RangeKey.custom)
                      Padding(
                        padding: EdgeInsets.only(top: sp(2)),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: sp(2),
                          children: [
                            Expanded(
                              child: DateField(
                                label: l.commonTimeRangeStartDate,
                                value: start,
                                onChanged: (v) {
                                  setSheet(() => start = v);
                                  onCustomStart(v);
                                },
                              ),
                            ),
                            Expanded(
                              child: DateField(
                                label: l.commonTimeRangeEndDate,
                                value: end,
                                onChanged: (v) {
                                  setSheet(() => end = v);
                                  onCustomEnd(v);
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    Padding(
                      padding: EdgeInsets.only(top: sp(3)),
                      child: Semantics(
                        button: true,
                        child: Pressed(
                          opacity: 0.8,
                          onTap: close,
                          child: Container(
                            alignment: Alignment.center,
                            padding: EdgeInsets.symmetric(vertical: sp(3)),
                            decoration: BoxDecoration(
                              color: p.brand,
                              borderRadius: BorderRadius.circular(radius2xl),
                            ),
                            child: Text(
                              l.commonDone,
                              style: tw(
                                TwSize.base,
                                TwWeight.semibold,
                                p.onBrand,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _preset(
    AppPalette p,
    AppLocalizations l,
    RangeKey key,
    VoidCallback onTap,
  ) {
    final active = key == range;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: active,
      child: Pressed(
        opacity: 0.7,
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: sp(2), vertical: sp(3)),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                rangeLabel(l, key),
                style: active
                    ? tw(TwSize.base, TwWeight.semibold, p.foreground)
                    : tw(TwSize.base, TwWeight.regular, p.foregroundMuted),
              ),
              if (active) Icon(Ionicons.checkmark, size: 18, color: p.brand),
            ],
          ),
        ),
      ),
    );
  }
}

/// The selected period as one left-to-right run, start date first, without
/// the brackets legacy wrapped it in. The LTR isolate keeps the ISO dates
/// and the dash in reading order inside RTL (Arabic) layouts, where the
/// bracketed legacy text came out mirrored (UX Phase 1, 2026-12-25).
String periodRangeText(String from, String to) =>
    '\u2066$from \u2013 $to\u2069';
