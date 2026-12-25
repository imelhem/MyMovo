// Ports legacy-rn/test/unit/components/reminder-card.test.tsx, plus the
// urgency badge and the /ui-stress fixtures screen.
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/data/reminders/reminders.dart';
import 'package:mymovo/features/dev/ui_stress_screen.dart';
import 'package:mymovo/l10n/gen/app_localizations_en.dart';
import 'package:mymovo/shared/widgets/reminder_card.dart';

import '../../support/pump_app.dart';

Reminder reminder({
  String title = 'Oil change',
  String status = 'pending',
  num? dueOdometer = 1000,
  String? dueDate,
}) => Reminder(
  id: 1,
  vehicleId: 2,
  title: title,
  description: null,
  attachments: null,
  kind: 'maintenance',
  category: null,
  dueDate: dueDate,
  time: null,
  dueOdometer: dueOdometer,
  frequencyType: null,
  frequencyValue: null,
  periodUnit: null,
  periodValue: null,
  repeatCount: null,
  completedCount: 0,
  status: status,
  notified: false,
  lastCompletedAt: null,
  createdAt: '2026-11-02',
);

Finder semantics(String label) => find.byWidgetPredicate(
  (w) => w is Semantics && w.properties.label == label,
);

void main() {
  testWidgets('keeps editing and logging as separate actions', (tester) async {
    var edits = 0, logs = 0;
    await pumpInApp(
      tester,
      ReminderCard(
        reminder: reminder(),
        odometer: 100,
        onPress: () => edits++,
        onLog: () => logs++,
      ),
    );
    await tester.tap(semantics('Log Oil change'));
    expect((logs, edits), (1, 0));
    await tester.tap(find.text('Oil change'));
    expect((logs, edits), (1, 1));
  });

  testWidgets('hides the log action when logging is not permitted', (
    tester,
  ) async {
    await pumpInApp(
      tester,
      ReminderCard(reminder: reminder(), odometer: 100, onPress: () {}),
    );
    expect(find.text('Log it'), findsNothing);
  });

  group('urgency badge', () {
    final l = AppLocalizationsEn();
    final now = DateTime(2026, 12, 25, 12);
    String km(num v) => '${v.toInt()} km';
    ReminderUrgency of(Reminder r, num? odometer) =>
        reminderUrgency(r, odometer, l, km: km, now: now);

    test('distance left wins over the date', () {
      final u = of(reminder(dueDate: '2026-12-26'), 100);
      expect(u.badge, '900 km left');
      expect(u.severity, ReminderSeverity.due);
    });

    test('past the odometer or the date reads Overdue', () {
      expect(of(reminder(), 1000).badge, 'Overdue');
      expect(of(reminder(), 1000).severity, ReminderSeverity.overdue);
      final byDate = of(reminder(dueOdometer: null, dueDate: '2026-12-01'), 0);
      expect(byDate.badge, 'Overdue');
    });

    test('days left, else Next', () {
      final soon = of(reminder(dueOdometer: null, dueDate: '2027-01-04'), 0);
      expect(soon.badge, '10 days left');
      expect(soon.severity, ReminderSeverity.due);
      final far = of(reminder(dueOdometer: null, dueDate: '2027-12-31'), 0);
      expect(far.severity, ReminderSeverity.ok);
      expect(of(reminder(dueOdometer: null), 0).badge, 'Next');
    });

    test('a stored overdue status wins', () {
      final u = of(reminder(status: 'overdue', dueOdometer: 99999), 0);
      expect(u.badge, 'Overdue');
      expect(u.severity, ReminderSeverity.overdue);
    });
  });

  group('/ui-stress', () {
    testWidgets('renders every fixture without layout errors', (tester) async {
      tester.view.physicalSize = const Size(400, 9000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpMyMovo(tester, initialLocation: '/ui-stress');
      for (final s in uiStressScenarios) {
        expect(find.text(s.label), findsOneWidget);
      }
      expect(
        find.byType(ReminderCard),
        findsNWidgets(uiStressScenarios.length),
      );
      expect(find.text('Log it'), findsNWidgets(7));
      expect(tester.takeException(), isNull);
    });

    testWidgets('release builds go home', (tester) async {
      final router = GoRouter(
        initialLocation: '/ui-stress',
        routes: [
          GoRoute(path: '/', builder: (_, _) => const Text('home')),
          GoRoute(
            path: '/ui-stress',
            builder: (_, _) => const UiStressScreen(debug: false),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();
      expect(find.text('home'), findsOneWidget);
      expect(find.byType(ReminderCard), findsNothing);
    });
  });
}
