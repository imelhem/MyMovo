import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/gen/app_localizations.dart';
import '../shared/widgets/add_record_sheet.dart';
import '../shared/widgets/tw.dart';
import 'ionicons.dart';
import 'theme.dart';

/// Shared by the add-record sheet and the Android widget shortcuts
/// (legacy src/lib/add-record-navigation.ts).
const addRecordRoutes = {
  'fuel': '/fuel-log-form',
  'expense': '/expense-form',
  'service': '/maintenance-form',
  'reminder': '/reminder-form',
  'reading': '/reading-form',
  'route': '/route-form',
  'checklist': '/checklist-form',
  'income': '/income-form',
};

/// Space a main tab's scrolling list leaves at its end so the last row can
/// scroll fully clear of the floating tab bar: the bar's height, its offset
/// from the bottom (the safe area, at least 12), and a gap. Legacy used a
/// fixed `pb-32`/`pb-16`/120px per screen, which the bar could cover on
/// devices with a tall home indicator or large text (UX Phase 1,
/// 2026-12-25).
double tabBarClearance(BuildContext context) {
  final media = MediaQuery.of(context);
  return tabBarHeight(media.textScaler) +
      _tabBarBottom(media.padding.bottom) +
      sp(4);
}

/// The pill's height: the taller of a tab (padding, icon, gap, one label
/// line) and the + button, plus its 1px border top and bottom.
double tabBarHeight(TextScaler scaler) {
  final label = scaler.scale(10) * _labelLineHeight;
  final tab = sp(2.5) * 2 + 22 + sp(0.5) + label;
  return (tab > sp(14) ? tab : sp(14)) + 2;
}

/// FiraSans' natural line height (ascent + descent) per font size.
const _labelLineHeight = 1.25;

double _tabBarBottom(double bottomInset) => bottomInset > 12 ? bottomInset : 12;

/// Bottom-tab shell: Garage, Reports, [+], Reminders, Settings, as the
/// legacy floating pill bar (src/components/tab-bar.tsx). Screens draw
/// under it and end their lists with [tabBarClearance] of padding.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = context.palette;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final tabs = [
      (l.commonTabsGarage, Ionicons.carSport, '/', location == '/'),
      (
        l.commonTabsReports,
        Ionicons.barChart,
        '/reports',
        location.startsWith('/reports'),
      ),
      (
        l.commonTabsReminders,
        Ionicons.notifications,
        '/maintenance/reminders',
        location.startsWith('/maintenance'),
      ),
      (
        l.commonTabsSettings,
        Ionicons.settings,
        '/settings',
        location.startsWith('/settings'),
      ),
    ];

    Widget tab(int i) {
      final (label, icon, route, active) = tabs[i];
      final color = active ? p.brand : p.foregroundMuted;
      return Expanded(
        child: Semantics(
          button: true,
          selected: active,
          label: label,
          excludeSemantics: true,
          child: Pressed(
            onTap: () => context.go(route),
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: sp(2.5)),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: sp(0.5),
                children: [
                  Icon(icon, color: color, size: 22),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tw(
                      TwSize.px10,
                      active ? TwWeight.semibold : TwWeight.regular,
                      color,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final addButton = Expanded(
      child: Pressed(
        semanticLabel: l.commonAddLog,
        onTap: () => showAddRecordSheet(context),
        // h-14 w-14 with -mt-6 inside a centred py-2.5 slot: RN lays it
        // out 10.5px (half the negative margin) above the slot's centre.
        child: Transform.translate(
          offset: Offset(0, -sp(3)),
          child: Center(
            child: Container(
              width: sp(14),
              height: sp(14),
              decoration: BoxDecoration(
                color: p.brand,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: p.brand.withValues(alpha: dark ? 0.35 : 0.14),
                    blurRadius: dark ? 10 : 6,
                  ),
                ],
              ),
              child: Icon(Ionicons.add, size: 30, color: p.onBrand),
            ),
          ),
        ),
      ),
    );

    return Scaffold(
      body: Stack(
        children: [
          SafeArea(bottom: false, child: child),
          PositionedDirectional(
            start: 12,
            end: 12,
            bottom: _tabBarBottom(bottomInset),
            child: Center(
              child: ConstrainedBox(
                key: const Key('tab-bar'),
                constraints: const BoxConstraints(maxWidth: 560),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: p.card,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: p.border),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x4D000000),
                        blurRadius: 16,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: sp(2)),
                    child: Row(
                      spacing: sp(2),
                      children: [tab(0), tab(1), addButton, tab(2), tab(3)],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
