/// Every screen of the legacy Expo Router app, with its Flutter path.
///
/// Paths are the legacy URLs, unchanged, so deep links (`mymovo://...`, the
/// Android widget, notification payloads) keep working. A route that isn't
/// [MigrationStatus.done] renders a placeholder that names its legacy source.
///
/// test/app/route_registry_test.dart fails if a screen file under
/// legacy-rn/src/app has no entry here. Update [status] as screens land, and
/// keep docs/migration/TRACKER.md in step.
library;

enum MigrationStatus { notStarted, inProgress, done }

enum Presentation {
  /// One of the bottom-tab destinations.
  tab,

  /// Pushed onto the root stack.
  push,

  /// Legacy `presentation: 'modal', animation: 'slide_from_bottom'`.
  modal,
}

class LegacyRoute {
  const LegacyRoute(
    this.path,
    this.legacyFile, {
    this.presentation = Presentation.push,
    this.status = MigrationStatus.notStarted,
  });

  /// go_router path; dynamic segments use `:name`.
  final String path;

  /// Source file, relative to legacy-rn/src/app.
  final String legacyFile;
  final Presentation presentation;
  final MigrationStatus status;
}

const legacyRoutes = <LegacyRoute>[
  // Tabs (legacy src/app/(tabs) and the custom tab bar).
  LegacyRoute(
    '/',
    '(tabs)/index.tsx',
    presentation: Presentation.tab,
    status: MigrationStatus.inProgress,
  ),
  LegacyRoute(
    '/reports',
    '(tabs)/reports.tsx',
    presentation: Presentation.tab,
    status: MigrationStatus.inProgress,
  ),
  LegacyRoute(
    '/maintenance/reminders',
    '(tabs)/maintenance/reminders.tsx',
    presentation: Presentation.tab,
    status: MigrationStatus.inProgress,
  ),
  LegacyRoute(
    '/settings',
    '(tabs)/settings.tsx',
    presentation: Presentation.tab,
    status: MigrationStatus.inProgress,
  ),
  LegacyRoute(
    '/maintenance',
    '(tabs)/maintenance/index.tsx',
    status: MigrationStatus.inProgress,
  ),
  LegacyRoute(
    '/maintenance/drivers',
    '(tabs)/maintenance/drivers.tsx',
    status: MigrationStatus.inProgress,
  ),
  LegacyRoute(
    '/logs',
    '(tabs)/logs/index.tsx',
    status: MigrationStatus.inProgress,
  ),
  LegacyRoute(
    '/logs/expenses',
    '(tabs)/logs/expenses.tsx',
    status: MigrationStatus.inProgress,
  ),

  // Root stack.
  LegacyRoute(
    '/vehicle/:id',
    'vehicle/[id].tsx',
    status: MigrationStatus.inProgress,
  ),
  LegacyRoute(
    '/vehicle-form',
    'vehicle-form.tsx',
    presentation: Presentation.modal,
    status: MigrationStatus.inProgress,
  ),
  LegacyRoute('/history', 'history.tsx', status: MigrationStatus.inProgress),
  LegacyRoute('/garage', 'garage.tsx', status: MigrationStatus.inProgress),
  LegacyRoute('/cars', 'cars.tsx', status: MigrationStatus.inProgress),
  LegacyRoute('/fleet', 'fleet.tsx', status: MigrationStatus.inProgress),
  LegacyRoute(
    '/app-settings',
    'app-settings.tsx',
    status: MigrationStatus.inProgress,
  ),
  LegacyRoute(
    '/manage-data',
    'manage-data.tsx',
    status: MigrationStatus.inProgress,
  ),
  LegacyRoute('/about', 'about.tsx', status: MigrationStatus.inProgress),
  LegacyRoute('/privacy', 'privacy.tsx', status: MigrationStatus.inProgress),
  LegacyRoute('/backup', 'backup.tsx', status: MigrationStatus.inProgress),
  LegacyRoute('/pro', 'pro.tsx', status: MigrationStatus.inProgress),
  LegacyRoute(
    '/list-editor',
    'list-editor.tsx',
    status: MigrationStatus.inProgress,
  ),
  LegacyRoute('/users', 'users.tsx', status: MigrationStatus.inProgress),
  LegacyRoute('/incomes', 'incomes.tsx', status: MigrationStatus.inProgress),
  LegacyRoute('/lock', 'lock.tsx', status: MigrationStatus.inProgress),
  LegacyRoute('/language', 'language.tsx', status: MigrationStatus.inProgress),
  LegacyRoute('/widget', 'widget.tsx', status: MigrationStatus.inProgress),
  LegacyRoute('/log', 'log.tsx', status: MigrationStatus.inProgress),
  LegacyRoute('/log-view', 'log-view.tsx', status: MigrationStatus.inProgress),
  LegacyRoute(
    '/checklists',
    'checklists.tsx',
    status: MigrationStatus.inProgress,
  ),
  LegacyRoute(
    '/checklist-run',
    'checklist-run.tsx',
    status: MigrationStatus.inProgress,
  ),
  LegacyRoute(
    '/insurance',
    'insurance.tsx',
    status: MigrationStatus.inProgress,
  ),
  LegacyRoute(
    '/maintenance-schedules',
    'maintenance-schedules.tsx',
    status: MigrationStatus.inProgress,
  ),
  LegacyRoute(
    '/ui-stress',
    'ui-stress.tsx',
    status: MigrationStatus.inProgress,
  ),

  // Modal forms.
  LegacyRoute(
    '/fuel-log-form',
    'fuel-log-form.tsx',
    presentation: Presentation.modal,
    status: MigrationStatus.inProgress,
  ),
  LegacyRoute(
    '/expense-form',
    'expense-form.tsx',
    presentation: Presentation.modal,
    status: MigrationStatus.inProgress,
  ),
  LegacyRoute(
    '/maintenance-form',
    'maintenance-form.tsx',
    presentation: Presentation.modal,
    status: MigrationStatus.inProgress,
  ),
  LegacyRoute(
    '/reminder-form',
    'reminder-form.tsx',
    presentation: Presentation.modal,
    status: MigrationStatus.inProgress,
  ),
  LegacyRoute(
    '/route-form',
    'route-form.tsx',
    presentation: Presentation.modal,
    status: MigrationStatus.inProgress,
  ),
  LegacyRoute(
    '/reading-form',
    'reading-form.tsx',
    presentation: Presentation.modal,
    status: MigrationStatus.inProgress,
  ),
  LegacyRoute(
    '/income-form',
    'income-form.tsx',
    presentation: Presentation.modal,
    status: MigrationStatus.inProgress,
  ),
  LegacyRoute(
    '/checklist-form',
    'checklist-form.tsx',
    presentation: Presentation.modal,
    status: MigrationStatus.inProgress,
  ),
  LegacyRoute(
    '/insurance-form',
    'insurance-form.tsx',
    presentation: Presentation.modal,
    status: MigrationStatus.inProgress,
  ),
  LegacyRoute(
    '/safety-checks',
    'safety-checks.tsx',
    presentation: Presentation.modal,
    status: MigrationStatus.inProgress,
  ),
  LegacyRoute(
    '/maintenance-schedule-form',
    'maintenance-schedule-form.tsx',
    presentation: Presentation.modal,
    status: MigrationStatus.inProgress,
  ),

  // Onboarding.
  LegacyRoute(
    '/onboarding/welcome',
    'onboarding/welcome.tsx',
    status: MigrationStatus.inProgress,
  ),
  LegacyRoute(
    '/onboarding/language',
    'onboarding/language.tsx',
    status: MigrationStatus.inProgress,
  ),
  LegacyRoute(
    '/onboarding/vehicle',
    'onboarding/vehicle.tsx',
    status: MigrationStatus.inProgress,
  ),
  LegacyRoute(
    '/onboarding/features/fuel',
    'onboarding/features/fuel.tsx',
    status: MigrationStatus.inProgress,
  ),
  LegacyRoute(
    '/onboarding/features/expenses',
    'onboarding/features/expenses.tsx',
    status: MigrationStatus.inProgress,
  ),
  LegacyRoute(
    '/onboarding/features/maintenance',
    'onboarding/features/maintenance.tsx',
    status: MigrationStatus.inProgress,
  ),
  LegacyRoute(
    '/onboarding/features/checklists',
    'onboarding/features/checklists.tsx',
    status: MigrationStatus.inProgress,
  ),
  LegacyRoute(
    '/onboarding/features/reports',
    'onboarding/features/reports.tsx',
    status: MigrationStatus.inProgress,
  ),
  LegacyRoute(
    '/onboarding/features/fleet',
    'onboarding/features/fleet.tsx',
    status: MigrationStatus.inProgress,
  ),
];
