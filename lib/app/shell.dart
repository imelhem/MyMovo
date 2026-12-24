import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/gen/app_localizations.dart';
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

/// Bottom-tab shell: Garage, Reports, [+], Reminders, Settings, as the
/// legacy floating pill bar (src/components/tab-bar.tsx). Screens draw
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
            bottom: bottomInset > 12 ? bottomInset : 12,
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

/// Interim add-record sheet. The full port of
/// legacy src/components/add-record-sheet.tsx (role checks, descriptions,
/// vehicle context) is tracked in docs/migration/TRACKER.md.
Future<void> showAddRecordSheet(BuildContext context) {
  final l = AppLocalizations.of(context);
  final items = [
    ('fuel', l.commonAddRecordMenuFuelLabel, Icons.local_gas_station_rounded),
    ('expense', l.commonAddRecordMenuExpenseLabel, Icons.receipt_long_rounded),
    ('service', l.commonAddRecordMenuServiceLabel, Icons.build_rounded),
    ('reminder', l.commonAddRecordMenuReminderLabel, Icons.alarm_rounded),
    ('reading', l.commonAddRecordMenuReadingLabel, Icons.speed_rounded),
    ('route', l.commonAddRecordMenuRouteLabel, Icons.route_rounded),
    ('checklist', l.commonAddRecordMenuChecklistLabel, Icons.checklist_rounded),
    ('income', l.commonAddRecordMenuIncomeLabel, Icons.payments_rounded),
  ];
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheet) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(
              l.commonAddRecordTitle,
              style: Theme.of(sheet).textTheme.titleMedium,
            ),
          ),
          for (final (kind, label, icon) in items)
            ListTile(
              leading: Icon(icon),
              title: Text(label),
              onTap: () {
                Navigator.of(sheet).pop();
                context.push(addRecordRoutes[kind]!);
              },
            ),
        ],
      ),
    ),
  );
}
