// Port of legacy-rn/src/components/search-panel.tsx: the record search used by
// History, Garage and Reports — text box, type chips, time range picker,
// custom dates and a result total.
import 'package:material_ui/material_ui.dart';

import '../../app/ionicons.dart';
import '../../app/mdi_icons.dart';
import '../../app/theme.dart';
import '../../data/activity/dashboard.dart';
import '../../l10n/gen/app_localizations.dart';
import 'form_fields.dart';
import 'tw.dart';

String rangeLabel(AppLocalizations l, RangeKey key) => switch (key) {
  RangeKey.all => l.commonTimeRangeAllTime,
  RangeKey.today => l.commonTimeRangeToday,
  RangeKey.week => l.commonTimeRangeThisWeek,
  RangeKey.currentMonth => l.commonTimeRangeCurrentMonth,
  RangeKey.prevMonth => l.commonTimeRangePreviousMonth,
  RangeKey.last3 => l.commonTimeRangeLast3Months,
  RangeKey.last6 => l.commonTimeRangeLast6Months,
  RangeKey.lastYear => l.commonTimeRangeLastYear,
  RangeKey.currentYear => l.commonTimeRangeCurrentYear,
  RangeKey.custom => l.commonTimeRangeCustomRange,
};

typedef SearchTypeOption = ({String key, String label});

class SearchPanel extends StatefulWidget {
  const SearchPanel({
    super.key,
    required this.query,
    required this.onQuery,
    required this.typeOptions,
    required this.typeFilter,
    required this.onTypeFilter,
    required this.range,
    required this.onRange,
    required this.customStart,
    required this.onCustomStart,
    required this.customEnd,
    required this.onCustomEnd,
    required this.totalText,
  });

  final String query;
  final ValueChanged<String> onQuery;
  final List<SearchTypeOption> typeOptions;
  final String typeFilter;
  final ValueChanged<String> onTypeFilter;
  final RangeKey range;
  final ValueChanged<RangeKey> onRange;
  final String customStart;
  final ValueChanged<String> onCustomStart;
  final String customEnd;
  final ValueChanged<String> onCustomEnd;
  final String totalText;

  @override
  State<SearchPanel> createState() => _SearchPanelState();
}

class _SearchPanelState extends State<SearchPanel> {
  late final _controller = TextEditingController(text: widget.query);

  @override
  void didUpdateWidget(SearchPanel old) {
    super.didUpdateWidget(old);
    if (widget.query != _controller.text) _controller.text = widget.query;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final searching = widget.query.trim().isNotEmpty;
    final range = widget.range;
    final activeRange =
        range == RangeKey.custom &&
            widget.customStart.isNotEmpty &&
            widget.customEnd.isNotEmpty
        ? rtl
              ? '${widget.customEnd} ← ${widget.customStart}'
              : '${widget.customStart} → ${widget.customEnd}'
        : rangeLabel(l, range);
    return Padding(
      padding: EdgeInsets.only(bottom: sp(1)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: sp(2),
        children: [
          Container(
            padding: EdgeInsets.symmetric(horizontal: sp(4), vertical: sp(1)),
            decoration: BoxDecoration(
              color: p.card,
              border: Border.all(color: p.border),
              borderRadius: BorderRadius.circular(radius2xl),
            ),
            child: Row(
              spacing: sp(2),
              children: [
                Icon(Ionicons.search, size: 18, color: p.foregroundMuted),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    onChanged: widget.onQuery,
                    autofocus: true,
                    textInputAction: TextInputAction.search,
                    style: tw(TwSize.base, TwWeight.regular, p.foreground),
                    cursorColor: p.brand,
                    decoration: InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(vertical: sp(2.5)),
                      hintText: l.commonSearchPlaceholder,
                      hintStyle: tw(
                        TwSize.base,
                        TwWeight.regular,
                        p.foregroundMuted,
                      ),
                    ),
                  ),
                ),
                if (searching)
                  Pressed(
                    semanticLabel: l.commonSearchClearSearch,
                    onTap: () => widget.onQuery(''),
                    child: Padding(
                      // hitSlop 8
                      padding: const EdgeInsets.all(8),
                      child: Icon(
                        Ionicons.closeCircle,
                        size: 18,
                        color: p.foregroundMuted,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Wrap(
            spacing: sp(2),
            runSpacing: sp(2),
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final option in widget.typeOptions)
                _chip(p, option, option.key == widget.typeFilter),
            ],
          ),
          Pressed(
            semanticLabel: l.commonTimeRangeLabel,
            onTap: _openRange,
            child: Container(
              padding: EdgeInsetsDirectional.fromSTEB(
                sp(4),
                sp(2.5),
                sp(2.5),
                sp(2.5),
              ),
              decoration: BoxDecoration(
                color: p.card,
                border: Border.all(color: p.border),
                borderRadius: BorderRadius.circular(radius2xl),
              ),
              child: ExcludeSemantics(
                child: Row(
                  spacing: sp(3),
                  children: [
                    Icon(Ionicons.calendarOutline, size: 18, color: p.brand),
                    Expanded(
                      child: Text(
                        activeRange,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tw(TwSize.base, TwWeight.regular, p.foreground),
                      ),
                    ),
                    Container(
                      width: sp(9),
                      height: sp(9),
                      decoration: BoxDecoration(
                        color: p.brand,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Ionicons.chevronDown,
                        size: 20,
                        color: p.onBrand,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (range == RangeKey.custom)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: sp(3),
              children: [
                Expanded(
                  child: DateField(
                    label: l.commonTimeRangeStartDate,
                    value: widget.customStart,
                    onChanged: widget.onCustomStart,
                  ),
                ),
                Expanded(
                  child: DateField(
                    label: l.commonTimeRangeEndDate,
                    value: widget.customEnd,
                    onChanged: widget.onCustomEnd,
                  ),
                ),
              ],
            ),
          Text(
            widget.totalText,
            style: tw(TwSize.xs, TwWeight.bold, p.foreground),
          ),
        ],
      ),
    );
  }

  Widget _chip(AppPalette p, SearchTypeOption option, bool active) => Semantics(
    inMutuallyExclusiveGroup: true,
    selected: active,
    child: Pressed(
      semanticLabel: option.label,
      onTap: () => widget.onTypeFilter(option.key),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: sp(3), vertical: sp(1.5)),
        decoration: BoxDecoration(
          color: active ? p.brand : p.card,
          border: Border.all(color: active ? p.brand : p.border),
          borderRadius: BorderRadius.circular(9999),
        ),
        child: ExcludeSemantics(
          child: Text(
            option.label,
            style: tw(
              TwSize.xs,
              active ? TwWeight.semibold : TwWeight.regular,
              active ? p.onBrand : p.foreground,
            ),
          ),
        ),
      ),
    ),
  );

  Future<void> _openRange() => showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: const Color(0x99000000),
    transitionDuration: const Duration(milliseconds: 200),
    transitionBuilder: (context, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
    pageBuilder: (dialog, _, _) {
      final p = dialog.palette;
      final l = AppLocalizations.of(dialog);
      void close() => Navigator.of(dialog).pop();
      return SafeArea(
        child: Center(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: sp(6)),
            child: Material(
              type: MaterialType.transparency,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(dialog).height * 0.8,
                ),
                child: Container(
                  padding: EdgeInsets.all(sp(4)),
                  decoration: BoxDecoration(
                    color: p.card,
                    border: Border.all(color: p.border),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: EdgeInsets.only(bottom: sp(3)),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              l.commonTimeRangeLabel,
                              style: tw(TwSize.lg, TwWeight.bold, p.foreground),
                            ),
                            Pressed(
                              opacity: 0.7,
                              semanticLabel: l.commonClose,
                              onTap: close,
                              child: Container(
                                width: sp(9),
                                height: sp(9),
                                decoration: BoxDecoration(
                                  color: p.backgroundElevated,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Ionicons.close,
                                  size: 20,
                                  color: p.foreground,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Flexible(
                        child: ListView(
                          shrinkWrap: true,
                          padding: EdgeInsets.only(bottom: sp(1)),
                          children: [
                            for (final key in RangeKey.values)
                              Padding(
                                padding: EdgeInsets.only(bottom: sp(1)),
                                child: _rangeOption(p, l, key, () {
                                  widget.onRange(key);
                                  close();
                                }),
                              ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.only(top: sp(3)),
                        child: Pressed(
                          opacity: 0.9,
                          onTap: close,
                          child: Container(
                            alignment: Alignment.center,
                            padding: EdgeInsets.symmetric(vertical: sp(3.5)),
                            decoration: BoxDecoration(
                              color: p.brand,
                              borderRadius: BorderRadius.circular(radius2xl),
                            ),
                            child: Text(
                              l.commonTimeRangeDone,
                              style: tw(
                                TwSize.base,
                                TwWeight.semibold,
                                p.onBrand,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );

  Widget _rangeOption(
    AppPalette p,
    AppLocalizations l,
    RangeKey key,
    VoidCallback onTap,
  ) {
    final active = key == widget.range;
    final label = rangeLabel(l, key);
    return Semantics(
      inMutuallyExclusiveGroup: true,
      selected: active,
      child: Pressed(
        opacity: 0.7,
        semanticLabel: label,
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(sp(3)),
          child: ExcludeSemantics(
            child: Row(
              spacing: sp(3),
              children: [
                Container(
                  width: sp(6),
                  height: sp(6),
                  decoration: BoxDecoration(
                    color: active ? p.brand : null,
                    border: Border.all(color: active ? p.brand : p.border),
                    shape: BoxShape.circle,
                  ),
                  child: active
                      ? Icon(Ionicons.checkmark, size: 14, color: p.onBrand)
                      : null,
                ),
                Expanded(
                  child: Text(
                    label,
                    style: tw(
                      TwSize.base,
                      active ? TwWeight.semibold : TwWeight.regular,
                      p.foreground,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The "no matches" art legacy's search screens share: a boom gate in an
/// amber tile over a short striped post.
class SearchNoMatchesArt extends StatelessWidget {
  const SearchNoMatchesArt({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    Widget stripe() => Container(
      width: sp(1),
      height: sp(3),
      color: p.foregroundMuted.withValues(alpha: 0.4),
    );
    return Padding(
      padding: EdgeInsets.only(bottom: sp(3)),
      child: Column(
        spacing: sp(2),
        children: [
          Container(
            padding: EdgeInsets.all(sp(4)),
            decoration: BoxDecoration(
              // `bg-amber/10`: the Tailwind class is the brand colour; the
              // glyph's `palette.amber` is the real amber.
              color: p.amberClass.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(radius2xl),
            ),
            child: Icon(MdiIcons.boomGate, size: 72, color: p.amber),
          ),
          Container(
            width: sp(16),
            height: sp(8),
            decoration: BoxDecoration(
              color: p.backgroundElevated,
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(radiusXl),
              ),
            ),
            child: Column(
              children: [
                stripe(),
                SizedBox(height: sp(2)),
                stripe(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
