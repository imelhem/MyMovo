// Port of legacy-rn/src/components/reports/reports-tab-bar.tsx: a sliding
// strip of category pills over a full-width rule whose brand segment
// underlines the active label, in content coordinates, moving with the
// scroll. The active pill is kept in view.
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../domain/reports/types.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../../l10n/report_strings.dart';
import '../../../shared/widgets/tw.dart';

const _indicatorHeight = 3.0;
const _indicatorDuration = Duration(milliseconds: 260);
const _stripInset = 16.0;
const _edgeGap = 8.0;

String reportTabLabel(AppLocalizations l, ReportTab tab) =>
    reportString(l, 'reports.tabs.${tab.name}');

/// Legacy `scrollCategoryIntoView`: the offset that brings [x, x+width]
/// into the viewport with an 8px margin, or null when it already is.
double? scrollTargetFor({
  required double x,
  required double width,
  required double viewport,
  required double content,
  required double current,
}) {
  if (viewport <= 0 || content <= 0) return null;
  final maxOffset = content - viewport > 0 ? content - viewport : 0.0;
  var target = current;
  if (x - _edgeGap < current) {
    target = x - _edgeGap;
  } else if (x + width + _edgeGap > current + viewport) {
    target = x + width + _edgeGap - viewport;
  }
  target = target.clamp(0, maxOffset);
  return (target - current).abs() < 1 ? null : target;
}

class ReportsTabBar extends StatefulWidget {
  const ReportsTabBar({super.key, required this.value, required this.onChange});

  final ReportTab value;
  final ValueChanged<ReportTab> onChange;

  @override
  State<ReportsTabBar> createState() => _ReportsTabBarState();
}

class _ReportsTabBarState extends State<ReportsTabBar>
    with SingleTickerProviderStateMixin {
  final _scroll = ScrollController();
  final _content = GlobalKey();
  final _tabKeys = {for (final t in ReportTab.values) t: GlobalKey()};
  final _labelKeys = {for (final t in ReportTab.values) t: GlobalKey()};
  late final _move = AnimationController(
    vsync: this,
    duration: _indicatorDuration,
  );
  Rect? _from;
  Rect? _to;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _place());
  }

  @override
  void didUpdateWidget(ReportsTabBar old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _place());
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    _move.dispose();
    super.dispose();
  }

  /// A rect in scroll-content coordinates.
  Rect? _rectOf(GlobalKey key) {
    final box = key.currentContext?.findRenderObject() as RenderBox?;
    final content = _content.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || content == null || !box.hasSize) return null;
    final origin = box.localToGlobal(Offset.zero, ancestor: content);
    return origin & box.size;
  }

  void _place() {
    if (!mounted) return;
    final tab = _rectOf(_tabKeys[widget.value]!);
    final label = _rectOf(_labelKeys[widget.value]!);
    if (tab == null || label == null) return;
    final target = Rect.fromLTWH(label.left, 0, label.width, _indicatorHeight);
    final reduce = MediaQuery.disableAnimationsOf(context);
    setState(() {
      if (reduce || _to == null) {
        _from = _to = target;
        _move.value = 1;
      } else {
        _from = _current;
        _to = target;
        _move.forward(from: 0);
      }
    });
    if (!_scroll.hasClients) return;
    final position = _scroll.position;
    final row = _content.currentContext?.findRenderObject() as RenderBox?;
    if (row == null) return;
    final rowWidth = row.size.width;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final next = scrollTargetFor(
      x: _stripInset + (rtl ? rowWidth - label.right : label.left),
      width: tab.width,
      viewport: position.viewportDimension,
      content: rowWidth + _stripInset * 2,
      current: position.pixels,
    );
    if (next == null) return;
    if (reduce) {
      _scroll.jumpTo(next);
    } else {
      _scroll.animateTo(
        next,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  Rect? get _current {
    final from = _from, to = _to;
    if (from == null || to == null) return to;
    return Rect.lerp(from, to, Curves.easeOutCubic.transform(_move.value));
  }

  void _step(int delta) {
    final next = widget.value.index + delta;
    if (next < 0 || next >= ReportTab.values.length) return;
    widget.onChange(ReportTab.values[next]);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    return Stack(
      children: [
        Semantics(
          container: true,
          onIncrease: () => _step(1),
          onDecrease: () => _step(-1),
          child: SingleChildScrollView(
            key: const Key('reports-category-strip'),
            controller: _scroll,
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: _stripInset),
            child: IntrinsicWidth(
              child: Column(
                key: _content,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    spacing: 8,
                    children: [
                      for (final tab in ReportTab.values)
                        _pill(p, l, tab, tab == widget.value),
                    ],
                  ),
                  // App UI design: no rule under the pills; the indicator
                  // keeps tracking the active pill, drawn invisibly.
                  SizedBox(
                    height: 0,
                    child: AnimatedBuilder(
                      animation: _move,
                      builder: (context, _) => CustomPaint(
                        key: const Key('reports-category-indicator'),
                        painter: ReportsIndicatorPainter(
                          _current,
                          const Color(0x00000000),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _pill(AppPalette p, AppLocalizations l, ReportTab tab, bool selected) {
    final label = reportTabLabel(l, tab);
    return Semantics(
      key: _tabKeys[tab],
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Pressed(
        opacity: 0.7,
        onTap: () => widget.onChange(tab),
        child: Container(
          height: 40,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: selected ? p.brand : p.backgroundElevated,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            key: _labelKeys[tab],
            maxLines: 1,
            style: selected
                ? tw(
                    TwSize.base,
                    TwWeight.semibold,
                    p.onBrand,
                  ).copyWith(fontSize: 15)
                : tw(
                    TwSize.base,
                    TwWeight.medium,
                    p.foreground,
                  ).copyWith(fontSize: 15),
          ),
        ),
      ),
    );
  }
}

class ReportsIndicatorPainter extends CustomPainter {
  ReportsIndicatorPainter(this.rect, this.color);

  final Rect? rect;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final r = rect;
    if (r == null) return;
    canvas.drawRect(
      Rect.fromLTWH(r.left, 0, r.width, size.height),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(ReportsIndicatorPainter old) =>
      old.rect != rect || old.color != color;
}
