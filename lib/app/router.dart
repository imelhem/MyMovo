import '../features/logs/expense_form_screen.dart';
import '../features/reports/reports_screen.dart';
import '../features/settings/about_screen.dart';
import '../features/dev/ui_stress_screen.dart';
import '../features/onboarding/language_screen.dart';
import '../features/onboarding/vehicle_screen.dart';
import '../features/onboarding/welcome_screen.dart';
import '../features/settings/app_settings_screen.dart';
import '../shared/widgets/onboarding.dart';
import '../features/settings/backup_screen.dart';
import '../features/settings/language_screen.dart';
import '../features/settings/list_editor_screen.dart';
import '../features/settings/manage_data_screen.dart';
import '../features/settings/users_screen.dart';
import '../features/settings/lock_screen.dart';
import '../features/settings/pro_screen.dart';
import '../features/vehicles/widget_entry_screen.dart';
import '../core/widget_navigation.dart';
import '../features/settings/privacy_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/maintenance/drivers_screen.dart';
import '../features/maintenance/maintenance_screen.dart';
import '../features/logs/log_view_screen.dart';
import '../features/logs/log_screen.dart';
import '../features/vehicles/garage_list_screen.dart';
import '../features/vehicles/vehicle_details_screen.dart';
import '../features/fleet/fleet_screen.dart';
import '../features/logs/history_screen.dart';
import '../features/vehicles/cars_screen.dart';
import '../features/logs/log_list_screen.dart';
import '../shared/widgets/segment_control.dart';
import '../features/vehicles/vehicle_form_screen.dart';
import '../features/logs/fuel_log_form_screen.dart';
import '../features/logs/route_form_screen.dart';
import '../features/logs/incomes_screen.dart';
import '../features/logs/income_form_screen.dart';
import '../features/checklists/checklists_screen.dart';
import '../features/reminders/maintenance_schedules_redirect.dart';
import '../features/checklists/checklist_run_screen.dart';
import '../features/reminders/safety_checks_screen.dart';
import '../features/insurance/insurance_screen.dart';
import '../features/insurance/insurance_form_screen.dart';
import '../features/checklists/checklist_form_screen.dart';
import '../features/logs/reading_form_screen.dart';
import '../features/logs/maintenance_form_screen.dart';
import '../features/reminders/reminder_form_screen.dart';
import '../features/reminders/schedule_form_screen.dart';
import '../features/garage/garage_screen.dart';
import '../features/reminders/reminders_screen.dart';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'onboarding.dart';
import 'routes.dart';
import 'shell.dart';
import 'unmigrated_screen.dart';

/// Builds a screen for a registered route. Migrated screens are added here
/// as they land; everything else gets [UnmigratedScreen].
typedef ScreenBuilder = Widget Function(
  BuildContext context,
  GoRouterState state,
);

final Map<String, ScreenBuilder> migratedScreens = {
  '/': (context, state) => const GarageScreen(),
  '/app-settings': (context, state) => const AppSettingsScreen(),
  '/language': (context, state) => const LanguageScreen(),
  '/about': (context, state) => const AboutScreen(),
  '/manage-data': (context, state) => const ManageDataScreen(),
  '/users': (context, state) => const UsersScreen(),
  '/widget': (context, state) => WidgetEntryScreen(
    vehicleId: state.uri.queryParameters['vehicleId'],
    action: state.uri.queryParameters['action'],
  ),
  '/pro': (context, state) => const ProScreen(),
  '/backup': (context, state) => const BackupScreen(),
  '/ui-stress': (context, state) => const UiStressScreen(),
  '/onboarding/welcome': (context, state) => const OnboardingWelcomeScreen(),
  '/onboarding/language': (context, state) => const OnboardingLanguageScreen(),
  '/onboarding/vehicle': (context, state) => const OnboardingVehicleScreen(),
  for (final step in onboardingSteps)
    step.path: (context, state) => OnboardingFeatureStepScreen(step: step),
  '/lock': (context, state) =>
      LockScreen(widgetReturnTo: state.uri.queryParameters['widgetReturnTo']),
  '/list-editor': (context, state) =>
      ListEditorScreen(params: state.uri.queryParameters),
  '/privacy': (context, state) => const PrivacyScreen(),
  '/expense-form': (context, state) => ExpenseFormScreen(
    idParam: state.uri.queryParameters['id'],
    vehicleParam: state.uri.queryParameters['vehicleId'],
    reminderParam: state.uri.queryParameters['reminderId'],
  ),
  '/maintenance-form': (context, state) => MaintenanceFormScreen(
    idParam: state.uri.queryParameters['id'],
    vehicleParam: state.uri.queryParameters['vehicleId'],
    reminderParam: state.uri.queryParameters['reminderId'],
  ),
  '/reminder-form': (context, state) => ReminderFormScreen(
    idParam: state.uri.queryParameters['id'],
    vehicleParam: state.uri.queryParameters['vehicleId'],
    suggestion: state.uri.queryParameters['suggestion'],
  ),
  '/maintenance-schedule-form': (context, state) => ScheduleFormScreen(
    idParam: state.uri.queryParameters['id'],
    vehicleParam: state.uri.queryParameters['vehicleId'],
    templateParam: state.uri.queryParameters['template'],
  ),
  '/reading-form': (context, state) => ReadingFormScreen(
    idParam: state.uri.queryParameters['id'],
    vehicleParam: state.uri.queryParameters['vehicleId'],
  ),
  '/checklist-form': (context, state) => ChecklistFormScreen(
    vehicleParam: state.uri.queryParameters['vehicleId'],
    templateParam: state.uri.queryParameters['templateId'],
  ),
  '/insurance-form': (context, state) => InsuranceFormScreen(
    idParam: state.uri.queryParameters['id'],
    vehicleParam: state.uri.queryParameters['vehicleId'],
  ),
  '/insurance': (context, state) =>
      InsuranceScreen(vehicleParam: state.uri.queryParameters['vehicleId']),
  '/safety-checks': (context, state) =>
      SafetyChecksScreen(vehicleParam: state.uri.queryParameters['vehicleId']),
  '/checklist-run': (context, state) =>
      ChecklistRunScreen(runParam: state.uri.queryParameters['runId']),
  '/maintenance-schedules': (context, state) => MaintenanceSchedulesRedirect(
    vehicleParam: state.uri.queryParameters['vehicleId'],
  ),
  '/checklists': (context, state) => const ChecklistsScreen(),
  '/income-form': (context, state) => IncomeFormScreen(
    idParam: state.uri.queryParameters['id'],
    vehicleParam: state.uri.queryParameters['vehicleId'],
  ),
  '/incomes': (context, state) =>
      IncomesScreen(vehicleParam: state.uri.queryParameters['vehicleId']),
  '/route-form': (context, state) => RouteFormScreen(
    idParam: state.uri.queryParameters['id'],
    vehicleParam: state.uri.queryParameters['vehicleId'],
  ),
  '/fuel-log-form': (context, state) => FuelLogFormScreen(
    idParam: state.uri.queryParameters['id'],
    vehicleParam: state.uri.queryParameters['vehicleId'],
    reminderParam: state.uri.queryParameters['reminderId'],
  ),
  '/vehicle-form': (context, state) =>
      VehicleFormScreen(idParam: state.uri.queryParameters['id']),
  '/logs': (context, state) => const LogListScreen(segment: SegmentValue.fuel),
  '/logs/expenses': (context, state) =>
      const LogListScreen(segment: SegmentValue.expenses),
  '/cars': (context, state) => const CarsScreen(),
  '/history': (context, state) => const HistoryScreen(),
  '/fleet': (context, state) => const FleetScreen(),
  '/vehicle/:id': (context, state) => VehicleDetailsScreen(
    idParam: state.pathParameters['id'],
    source: state.uri.queryParameters['source'],
  ),
  '/garage': (context, state) =>
      GarageListScreen(pickerId: state.uri.queryParameters['pickerId']),
  '/log': (context, state) => LogScreen(
    segmentParam: state.uri.queryParameters['segment'],
    vehicleParam: state.uri.queryParameters['vehicleId'],
  ),
  '/log-view': (context, state) => LogViewScreen(
    kindParam: state.uri.queryParameters['kind'],
    idParam: state.uri.queryParameters['id'],
  ),
  '/maintenance': (context, state) => const MaintenanceScreen(),
  '/maintenance/drivers': (context, state) => const DriversScreen(),
  '/settings': (context, state) => const SettingsScreen(),
  '/reports': (context, state) =>
      ReportsScreen(params: state.uri.queryParameters),
  '/maintenance/reminders': (context, state) => RemindersScreen(
    vehicleParam: state.uri.queryParameters['vehicleId'],
    reminderParam: state.uri.queryParameters['reminderId'],
  ),
};

Widget _screenFor(
  LegacyRoute route,
  BuildContext context,
  GoRouterState state,
) {
  final builder = migratedScreens[route.path];
  if (builder != null) return builder(context, state);
  return UnmigratedScreen(route: route, state: state);
}

Page<void> _page(LegacyRoute route, BuildContext context, GoRouterState state) {
  final screen = _screenFor(route, context, state);
  final child = route.presentation == Presentation.tab
      ? screen
      : _AloneBackGuard(child: screen);
  return switch (route.presentation) {
    Presentation.tab => NoTransitionPage(key: state.pageKey, child: child),
    Presentation.modal => MaterialPage(
      key: state.pageKey,
      fullscreenDialog: true,
      child: child,
    ),
    Presentation.push => MaterialPage(key: state.pageKey, child: child),
  };
}

/// The App Lock half of legacy `AppGate` (src/app/_layout.tsx): while
/// locked, every location except `/lock` goes to `/lock`, carrying a
/// validated widget destination to resume after unlock. A redirect runs
/// before any page builds, so a locked screen never mounts (legacy's
/// render-time guard).
String? lockRedirect(bool locked, Uri uri) {
  if (!locked || uri.path == '/lock') return null;
  final back = uri.path == '/widget'
      ? widgetReturnPath(
          uri.queryParameters['vehicleId'],
          uri.queryParameters['action'],
        )
      : null;
  return Uri(
    path: '/lock',
    queryParameters: back == null ? null : {'widgetReturnTo': back},
  ).toString();
}

GoRouter buildRouter({
  String initialLocation = '/',
  bool Function()? locked,
  bool Function()? onboarding,
  Listenable? refresh,
}) {
  final tabs = legacyRoutes.where((r) => r.presentation == Presentation.tab);
  final stack = legacyRoutes.where((r) => r.presentation != Presentation.tab);
  return GoRouter(
    initialLocation: initialLocation,
    refreshListenable: refresh,
    // Legacy AppGate: the lock first, then onboarding.
    redirect: (context, state) =>
        lockRedirect(locked?.call() ?? false, state.uri) ??
        onboardingRedirect(onboarding?.call() ?? false, state.uri),
    routes: [
      ShellRoute(
        builder: (context, state, child) =>
            AppShell(location: state.uri.path, child: child),
        routes: [
          for (final r in tabs)
            GoRoute(
              path: r.path,
              pageBuilder: (context, state) => _page(r, context, state),
            ),
        ],
      ),
      for (final r in stack)
        GoRoute(
          path: r.path,
          pageBuilder: (context, state) => _page(r, context, state),
        ),
    ],
  );
}

extension LegacyNavigation on BuildContext {
  /// Closes this screen; one opened straight from a link (widget,
  /// notification) has nothing under it, so it goes to the Garage instead.
  void popOrHome() => canPop() ? pop() : go('/');

  /// Legacy `router.push(path)`: a tab destination switches tabs; anything
  /// else is pushed.
  void openLegacy(String location) {
    final path = Uri.parse(location).path;
    final tab = legacyRoutes.any(
      (r) => r.path == path && r.presentation == Presentation.tab,
    );
    tab ? go(location) : push(location);
  }
}

/// A screen opened straight from a link (widget, notification) is alone on
/// the stack; Back takes it to the Garage rather than out of the app.
class _AloneBackGuard extends StatelessWidget {
  const _AloneBackGuard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final alone = !GoRouter.of(context).canPop();
    if (!alone) return child;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go('/');
      },
      child: child,
    );
  }
}
