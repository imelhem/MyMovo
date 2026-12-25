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

    final sheet = LayoutBuilder(
      builder: (context, box) {
        final gridWidth = box.maxWidth - 36;
        final columns = gridWidth < 300 || media.textScaler.scale(1) > 1.3
            ? 1
            : 2;
        final tileWidth = (gridWidth - 12 * (columns - 1)) / columns;
        return Container(
          height: math.min(840, maxHeight),
          padding: EdgeInsets.fromLTRB(
            18,
            12,
            18,
            math.max(media.padding.bottom, 16),
          ),
          decoration: BoxDecoration(
            color: dark ? const Color(0xFF262A31) : p.card,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            boxShadow: const [
              BoxShadow(
                color: Color.fromRGBO(0, 0, 0, 0.35),
                blurRadius: 24,
                offset: Offset(0, -8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 22),
                  decoration: BoxDecoration(
                    color: p.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              _header(l, p, dark, mayCreate),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(bottom: 4),
                  // RN flex-wrap rows stretch their items to the row's
                  // height (align-items: stretch).
                  child: Column(
                    spacing: 12,
                    children: [
                      for (var r = 0; r < _options.length; r += columns)
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: 12,
                            children: [
                              for (final option
                                  in _options.skip(r).take(columns))
                                _Tile(
                                  option: option,
                                  width: tileWidth,
                                  color: dark
                                      ? option.dark
                                      : _lightColor(p, option.key),
                                  background: dark
                                      ? const Color(0xFF0A0E14)
                                      : p.background,
                                  border: dark
                                      ? const Color(0xFF151B23)
                                      : p.border,
                                  enabled: mayCreate,
                                  onTap: () => widget.onOpen(
                                    addRecordRoutes[option.key]!,
                                  ),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              _footer(l, p),
            ],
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

  static Color _lightColor(AppPalette p, String key) => switch (key) {
    'service' => p.danger,
    'expense' || 'reminder' => p.amber,
    'reading' || 'checklist' || 'income' => p.live,
    _ => p.brand,
  };

  Widget _header(AppLocalizations l, AppPalette p, bool dark, bool mayCreate) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Row(
          spacing: 10,
          children: [
            Icon(Ionicons.addCircleOutline, size: 25, color: p.brand),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      l.commonAddRecordMenuTitle,
                      style: _sans(22, 28, p.foreground),
                    ),
                  ),
                  Text(
                    mayCreate
                        ? l.commonAddRecordSubtitle
                        : l.maintenanceUsersReadOnlyHint,
                    style: _code(11, 17, p.foregroundMuted),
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
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: dark ? const Color(0xFF1C2026) : p.background,
                    borderRadius: BorderRadius.circular(24),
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
    padding: const EdgeInsets.only(top: 12),
    child: Row(
      spacing: 8,
      children: [
        Expanded(
          child: Row(
            spacing: 5,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: p.live,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              Flexible(
                child: Text(
                  l.commonAddRecordLocalNote,
                  style: _code(10, 15, p.foregroundMuted),
                ),
              ),
            ],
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
                style: _code(10, 15, p.foregroundMuted),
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

/// FiraCode_400Regular.
TextStyle _code(double size, double line, Color color) => TextStyle(
  fontFamily: monoFont,
  fontFamilyFallback: const [arabicFont],
  fontSize: size,
  height: line / size,
  color: color,
);

class _Tile extends StatelessWidget {
  const _Tile({
    required this.option,
    required this.width,
    required this.color,
    required this.background,
    required this.border,
    required this.enabled,
    required this.onTap,
  });

  final _Option option;
  final double width;
  final Color color;
  final Color background;
  final Color border;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = context.palette;
    final (label, category, description) = _texts(l, option.key);
    final tint = color.withAlpha(0x26);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(15),
      side: BorderSide(color: border),
    );
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: Opacity(
        opacity: enabled ? 1 : 0.5,
        child: SizedBox(
          width: width,
          child: Material(
            color: background,
            shape: shape,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: enabled ? onTap : null,
              splashColor: tint,
              highlightColor: Colors.transparent,
              child: Container(
                constraints: const BoxConstraints(minHeight: 142),
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 1),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        spacing: 4,
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: tint,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(option.icon, size: 21, color: color),
                          ),
                          Flexible(
                            child: Text(
                              category.toUpperCase(),
                              textAlign: TextAlign.end,
                              style: _sans(
                                10,
                                12,
                                color,
                              ).copyWith(height: null, letterSpacing: 0.7),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(label, style: _sans(16, 21, p.foreground)),
                    Text(
                      description,
                      style: _code(
                        11,
                        16,
                        p.foregroundMuted,
                      ).copyWith(letterSpacing: 0.2),
                    ),
                  ],
                ),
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
