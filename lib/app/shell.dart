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

/// Bottom-tab shell: Garage, Reports, [+], Reminders, Settings: a floating
/// rounded bar with the add button inline (App UI design; legacy
/// src/components/tab-bar.tsx was a pill with a raised button). Screens draw
/// under it and leave 128px of bottom padding (legacy `pb-32`).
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
      (l.vehiclesGarage, Ionicons.carSport, '/', location == '/'),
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
        // App UI design: a rounded square inside the bar, not raised.
        child: Center(
          child: Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: p.brand,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(Ionicons.add, size: 28, color: p.onBrand),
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
            bottom: bottomInset > 12 ? bottomInset : 12,
            child: Center(
              child: ConstrainedBox(
                key: const Key('tab-bar'),
                constraints: const BoxConstraints(maxWidth: 560),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: p.card,
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(color: p.border),
                    boxShadow: [
                      BoxShadow(
                        color: dark
                            ? const Color(0x59000000)
                            : const Color(0x1F102524),
                        blurRadius: 24,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: sp(2),
                      vertical: sp(2),
                    ),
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
