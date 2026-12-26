// Port of legacy-rn/src/components/add-record-sheet.tsx. Every number in
// it is from the legacy StyleSheet, so literal pixels.
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/ionicons.dart';
import '../../app/session.dart';
import '../../app/shell.dart' show addRecordRoutes;
import '../../app/theme.dart';
import '../../data/users/users.dart';
import '../../l10n/gen/app_localizations.dart';

typedef _Option = ({String key, IconData icon, Color dark});

const _options = <_Option>[
  (key: 'fuel', icon: Ionicons.flashOutline, dark: Color(0xFF00DAF3)),
  (key: 'expense', icon: Ionicons.receiptOutline, dark: Color(0xFFFFB95F)),
  (key: 'service', icon: Ionicons.buildOutline, dark: Color(0xFFFFB4AB)),
  (
    key: 'reminder',
    icon: Ionicons.notificationsOutline,
    dark: Color(0xFFFFC681),
  ),
  (key: 'reading', icon: Ionicons.speedometerOutline, dark: Color(0xFF4EDEA3)),
  (key: 'route', icon: Ionicons.gitBranchOutline, dark: Color(0xFF9CF0FF)),
  (key: 'checklist', icon: Ionicons.listOutline, dark: Color(0xFF4EDEA3)),
  (key: 'income', icon: Ionicons.cashOutline, dark: Color(0xFF4EDEA3)),
];

/// Opens the Add logs menu over the whole app. A tile closes it and pushes
/// its form ([open] replaces the push in tests).
Future<void> showAddRecordSheet(
  BuildContext context, {
  void Function(String route)? open,
}) {
  final reduce = MediaQuery.disableAnimationsOf(context);
  final go = open ?? (route) => context.push(route);
  return showGeneralDialog<void>(
    context: context,
    // The overlay is its own close button (below), as legacy's.
    barrierDismissible: false,
    barrierColor: const Color.fromRGBO(0, 0, 0, 0.65),
    transitionDuration: reduce
        ? Duration.zero
        : const Duration(milliseconds: 240),
    transitionBuilder: (_, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
    pageBuilder: (sheetContext, _, _) => AddRecordSheet(
      onClose: () => Navigator.of(sheetContext).pop(),
      onOpen: (route) {
        Navigator.of(sheetContext).pop();
        go(route);
      },
    ),
  );
}

class AddRecordSheet extends ConsumerStatefulWidget {
  const AddRecordSheet({
    super.key,
    required this.onClose,
    required this.onOpen,
  });

  final VoidCallback onClose;
  final void Function(String route) onOpen;

  @override
  ConsumerState<AddRecordSheet> createState() => _AddRecordSheetState();
}

class _AddRecordSheetState extends ConsumerState<AddRecordSheet>
    with SingleTickerProviderStateMixin {
  // translateY 36 -> 0, 240ms, ease-out cubic.
  late final _slide = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 240),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _slide.value = 1;
    } else if (!_slide.isAnimating && _slide.value == 0) {
      _slide.forward();
    }
  }

  @override
  void dispose() {
    _slide.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = context.palette;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final media = MediaQuery.of(context);
    final mayCreate = ref.watch(sessionProvider).can(UserAction.create);
    final height = media.size.height;
    final maxHeight = height - media.padding.top - 12;

    // App UI design: fill-ups and expenses are most of what people log, so
    // they are two large cards; the other six sit in a compact grid.
    final sheet = LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth - 40;
        final large = media.textScaler.scale(1) > 1.3;
        final columns = width < 300 || large ? 2 : 3;
        Widget open(_Option o, Widget Function(VoidCallback? onTap) build) =>
            build(
              mayCreate ? () => widget.onOpen(addRecordRoutes[o.key]!) : null,
            );
        final big = _options.take(2).toList();
        final small = _options.skip(2).toList();
        return Container(
          constraints: BoxConstraints(maxHeight: maxHeight),
          padding: EdgeInsets.fromLTRB(
            20,
            12,
            20,
            math.max(media.padding.bottom, 20),
          ),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            boxShadow: const [
              BoxShadow(
                color: Color.fromRGBO(0, 0, 0, 0.25),
                blurRadius: 24,
                offset: Offset(0, -8),
              ),
            ],
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 5,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: p.border,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                _header(l, p, dark, mayCreate),
                // Side by side the cards share the taller one's height.
                IntrinsicHeight(
                  child: Flex(
                    direction: large ? Axis.vertical : Axis.horizontal,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 12,
                    children: [
                      for (final (i, o) in big.indexed)
                        _wrap(
                          large,
                          open(
                            o,
                            (onTap) => _BigCard(
                              option: o,
                              fill: i == 0 ? p.hero : p.amberFill,
                              ink: i == 0
                                  ? const Color(0xFFFFFFFF)
                                  : p.onAmberFill,
                              onTap: onTap,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(2, 20, 2, 10),
                  child: Text(
                    l.commonAddRecordMore,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: p.foregroundMuted,
                    ),
                  ),
                ),
                GridView.count(
                  crossAxisCount: columns,
                  shrinkWrap: true,
                  // Not the screen's safe-area padding.
                  padding: EdgeInsets.zero,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: large ? 1.4 : width / columns / 92,
                  children: [
                    for (final o in small)
                      open(
                        o,
                        (onTap) => _Tile(
                          option: o,
                          color: _lightColor(p, o.key, dark),
                          background: p.background,
                          onTap: onTap,
                        ),
                      ),
                  ],
                ),
                _footer(l, p),
              ],
            ),
          ),
        );
      },
    );

    return Stack(
      children: [
        Positioned.fill(
          child: Semantics(
            button: true,
            label: l.commonClose,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: widget.onClose,
            ),
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 560, maxHeight: maxHeight),
            child: AnimatedBuilder(
              animation: _slide,
              builder: (_, child) => Transform.translate(
                offset: Offset(
                  0,
                  36 * (1 - Curves.easeOutCubic.transform(_slide.value)),
                ),
                child: child,
              ),
              child: Material(type: MaterialType.transparency, child: sheet),
            ),
          ),
        ),
      ],
    );
  }

  static Widget _wrap(bool vertical, Widget child) =>
      vertical ? child : Expanded(child: child);

  /// Icon colours: legacy light hues from the palette; dark keeps the
  /// legacy dark hues on the Classic theme and the palette's elsewhere.
  static Color _lightColor(AppPalette p, String key, bool dark) {
    if (dark && identical(p, AppPalette.dark)) {
      return _options.firstWhere((o) => o.key == key).dark;
    }
    return switch (key) {
      'service' => p.danger,
      'expense' || 'reminder' => p.amber,
      'reading' || 'checklist' || 'income' => p.live,
      _ => p.brand,
    };
  }

  Widget _header(AppLocalizations l, AppPalette p, bool dark, bool mayCreate) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Row(
          spacing: 10,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      l.commonAddRecordMenuTitle,
                      style: _sans(
                        26,
                        30,
                        p.foreground,
                      ).copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Text(
                    mayCreate
                        ? l.commonAddRecordSubtitle
                        : l.maintenanceUsersReadOnlyHint,
                    style: TextStyle(
                      fontSize: 15,
                      height: 20 / 15,
                      color: p.foregroundMuted,
                    ),
                  ),
                ],
              ),
            ),
            Semantics(
              button: true,
              label: l.commonAddRecordCloseMenu,
              excludeSemantics: true,
              child: GestureDetector(
                onTap: widget.onClose,
                child: Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: p.background,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Ionicons.close,
                    size: 22,
                    color: p.foregroundMuted,
                  ),
                ),
              ),
            ),
          ],
        ),
      );

  Widget _footer(AppLocalizations l, AppPalette p) => Padding(
    padding: const EdgeInsets.only(top: 16),
    child: Row(
      spacing: 8,
      children: [
        Icon(Ionicons.phonePortraitOutline, size: 16, color: p.foregroundMuted),
        Expanded(
          child: Text(
            l.commonAddRecordLocalNote,
            style: TextStyle(
              fontSize: 14,
              height: 19 / 14,
              color: p.foregroundMuted,
            ),
          ),
        ),
        Semantics(
          button: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onClose,
            child: Container(
              constraints: const BoxConstraints(minHeight: 44),
              padding: const EdgeInsets.symmetric(horizontal: 4),
              alignment: Alignment.center,
              child: Text(
                l.commonAddRecordDismiss,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: p.brand,
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// FiraSans_600SemiBold.
TextStyle _sans(double size, double line, Color color) => TextStyle(
  fontFamily: sansFont,
  fontFamilyFallback: const [arabicFont],
  fontWeight: FontWeight.w600,
  fontSize: size,
  height: line / size,
  color: color,
);

/// One of the six less frequent record types: icon over label.
class _Tile extends StatelessWidget {
  const _Tile({
    required this.option,
    required this.color,
    required this.background,
    required this.onTap,
  });

  final _Option option;
  final Color color;
  final Color background;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = context.palette;
    final (label, _, _) = _texts(l, option.key);
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      excludeSemantics: true,
      child: Opacity(
        opacity: onTap != null ? 1 : 0.5,
        child: Material(
          color: background,
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            splashColor: color.withAlpha(0x26),
            highlightColor: Colors.transparent,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 8,
                children: [
                  Icon(option.icon, size: 24, color: color),
                  Text(
                    label,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      height: 18 / 14,
                      fontWeight: FontWeight.w500,
                      color: p.foreground,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static (String, String, String) _texts(AppLocalizations l, String key) =>
      switch (key) {
        'fuel' => (
          l.commonAddRecordMenuFuelLabel,
          l.commonAddRecordMenuFuelCategory,
          l.commonAddRecordMenuFuelDescription,
        ),
        'expense' => (
          l.commonAddRecordMenuExpenseLabel,
          l.commonAddRecordMenuExpenseCategory,
          l.commonAddRecordMenuExpenseDescription,
        ),
        'service' => (
          l.commonAddRecordMenuServiceLabel,
          l.commonAddRecordMenuServiceCategory,
          l.commonAddRecordMenuServiceDescription,
        ),
        'reminder' => (
          l.commonAddRecordMenuReminderLabel,
          l.commonAddRecordMenuReminderCategory,
          l.commonAddRecordMenuReminderDescription,
        ),
        'reading' => (
          l.commonAddRecordMenuReadingLabel,
          l.commonAddRecordMenuReadingCategory,
          l.commonAddRecordMenuReadingDescription,
        ),
        'route' => (
          l.commonAddRecordMenuRouteLabel,
          l.commonAddRecordMenuRouteCategory,
          l.commonAddRecordMenuRouteDescription,
        ),
        'checklist' => (
          l.commonAddRecordMenuChecklistLabel,
          l.commonAddRecordMenuChecklistCategory,
          l.commonAddRecordMenuChecklistDescription,
        ),
        _ => (
          l.commonAddRecordMenuIncomeLabel,
          l.commonAddRecordMenuIncomeCategory,
          l.commonAddRecordMenuIncomeDescription,
        ),
      };
}

/// Fill-up or expense: a large filled card with icon, label and hint.
class _BigCard extends StatelessWidget {
  const _BigCard({
    required this.option,
    required this.fill,
    required this.ink,
    required this.onTap,
  });

  final _Option option;
  final Color fill;
  final Color ink;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final (label, _, description) = _Tile._texts(l, option.key);
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      excludeSemantics: true,
      child: Opacity(
        opacity: onTap != null ? 1 : 0.5,
        child: Material(
          color: fill,
          borderRadius: BorderRadius.circular(22),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            highlightColor: Colors.transparent,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 10,
                children: [
                  Icon(option.icon, size: 28, color: ink),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 18,
                      height: 22 / 18,
                      fontWeight: FontWeight.w700,
                      color: ink,
                    ),
                  ),
                  Text(
                    description,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 14, height: 19 / 14, color: ink),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
