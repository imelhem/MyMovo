// Port of legacy-rn/src/components/swipeable-row.tsx: swipe toward the
// start edge to reveal a delete action at the end edge. Rendered plain when
// [disabled] or the session may not delete.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/ionicons.dart';
import '../../app/session.dart';
import '../../app/theme.dart';
import '../../data/users/users.dart' show UserAction;
import '../../l10n/gen/app_localizations.dart';
import 'tw.dart';

class SwipeableRow extends ConsumerStatefulWidget {
  const SwipeableRow({
    super.key,
    required this.child,
    required this.onDelete,
    this.disabled = false,
  });

  final Widget child;
  final VoidCallback onDelete;
  final bool disabled;

  @override
  ConsumerState<SwipeableRow> createState() => _SwipeableRowState();
}

class _SwipeableRowState extends ConsumerState<SwipeableRow>
    with SingleTickerProviderStateMixin {
  /// `w-20` plus the `ml-2` gap.
  static final double _actionWidth = sp(20) + sp(2);

  /// Legacy `rightThreshold`.
  static const double _threshold = 40;

  /// Legacy `friction`: the row moves half as far as the finger.
  static const double _friction = 2;

  late final _offset = AnimationController(
    vsync: this,
    lowerBound: 0,
    upperBound: 1,
    duration: const Duration(milliseconds: 200),
  );

  @override
  void dispose() {
    _offset.dispose();
    super.dispose();
  }

  void _drag(DragUpdateDetails d, bool rtl) {
    // Toward the start edge opens: leftward in LTR, rightward in RTL.
    final delta = (rtl ? d.primaryDelta! : -d.primaryDelta!) / _friction;
    _offset.value = (_offset.value + delta / _actionWidth).clamp(0, 1);
  }

  void _end() {
    if (_offset.value * _actionWidth >= _threshold) {
      _offset.forward();
    } else {
      _offset.reverse();
    }
  }

  void _delete() {
    _offset.reverse();
    widget.onDelete();
  }

  @override
  Widget build(BuildContext context) {
    final canDelete = ref.watch(
      sessionProvider.select((s) => s.can(UserAction.delete)),
    );
    if (widget.disabled || !canDelete) return widget.child;
    final p = context.palette;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return GestureDetector(
      onHorizontalDragUpdate: (d) => _drag(d, rtl),
      onHorizontalDragEnd: (_) => _end(),
      child: AnimatedBuilder(
        animation: _offset,
        builder: (context, child) {
          final shift = _offset.value * _actionWidth;
          return Stack(
            children: [
              if (shift > 0)
                PositionedDirectional(
                  top: 0,
                  bottom: 0,
                  end: 0,
                  width: shift,
                  child: ClipRect(
                    child: OverflowBox(
                      alignment: AlignmentDirectional.centerStart,
                      minWidth: _actionWidth,
                      maxWidth: _actionWidth,
                      child: Padding(
                        padding: EdgeInsetsDirectional.only(start: sp(2)),
                        child: Pressed(
                          opacity: 1,
                          semanticLabel: AppLocalizations.of(context)
                              .commonDelete,
                          onTap: _delete,
                          child: Container(
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: p.danger,
                              borderRadius: BorderRadius.circular(radius2xl),
                            ),
                            child: const Icon(
                              Ionicons.trash,
                              size: 22,
                              color: Color(0xFFFFFFFF),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              Transform.translate(
                offset: Offset(rtl ? shift : -shift, 0),
                child: child,
              ),
            ],
          );
        },
        child: widget.child,
      ),
    );
  }
}
