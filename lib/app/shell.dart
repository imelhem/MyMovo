import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/gen/app_localizations.dart';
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

/// Bottom-tab shell: Garage, Reports, [+], Reminders, Settings
/// (legacy src/components/tab-bar.tsx).
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = context.palette;
    final tabs = [
      (l.commonTabsGarage, Icons.directions_car_filled_rounded, '/'),
      (l.commonTabsReports, Icons.bar_chart_rounded, '/reports'),
      (
        l.commonTabsReminders,
        Icons.notifications_rounded,
        '/maintenance/reminders',
      ),
      (l.commonTabsSettings, Icons.settings_rounded, '/settings'),
    ];
    final selected = tabs.indexWhere((t) => t.$3 == location);

    Widget tab(int i) {
      final (label, icon, route) = tabs[i];
      final active = i == selected;
      final color = active ? p.brand : p.foregroundMuted;
      return Expanded(
        child: Semantics(
          button: true,
          selected: active,
          label: label,
          child: InkWell(
            onTap: () => context.go(route),
            child: SizedBox(
              height: 64,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: color, size: 22),
                  const SizedBox(height: 2),
                  Text(
                    label,
                    style: TextStyle(fontSize: 11, color: color),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(bottom: false, child: child),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: p.card,
          border: Border(top: BorderSide(color: p.border)),
        ),
        child: SafeArea(
          top: false,
          // Fixed height: bottomNavigationBar gets the whole screen as its
          // max height, and the Center below would otherwise fill it.
          child: SizedBox(
            height: 64,
            child: Row(
              children: [
                tab(0),
                tab(1),
                Expanded(
                  child: Center(
                    child: Semantics(
                      button: true,
                      label: l.commonAddRecordTitle,
                      child: FloatingActionButton.small(
                        heroTag: 'add-record',
                        elevation: 0,
                        backgroundColor: p.brand,
                        foregroundColor: p.onBrand,
                        onPressed: () => showAddRecordSheet(context),
                        child: const Icon(Icons.add_rounded, size: 28),
                      ),
                    ),
                  ),
                ),
                tab(2),
                tab(3),
              ],
            ),
          ),
        ),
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
