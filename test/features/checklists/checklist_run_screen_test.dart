import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/checklists/checklists.dart';
import 'package:mymovo/features/checklists/checklist_run_screen.dart';
import 'package:mymovo/features/reminders/maintenance_schedules_redirect.dart';
import 'package:mymovo/features/reminders/reminders_screen.dart';

import '../../support/form_helpers.dart';

void main() {
  testWidgets('ticks items, saving each, until all done', (tester) async {
    final db = await openFormAt(
      tester,
      '/checklist-run?runId=1',
      seed: (db) async {
        await ChecklistRepository(db).createRun(
          ChecklistRunInput(
            vehicleId: testCar,
            templateId: null,
            date: '2026-12-01',
            time: '08:30',
            notes: 'Before the trip',
            items: [
              (label: 'Lights', checked: true),
              (label: 'Tires', checked: false),
            ],
          ),
        );
      },
    );
    expect(find.byType(ChecklistRunScreen), findsOneWidget);
    expect(find.text('2026-12-01 · 08:30'), findsOneWidget);
    expect(find.text('Before the trip'), findsOneWidget);
    expect(find.text('1/2 checked'), findsOneWidget);
    expect(find.text('All done'), findsNothing);
    await tapVisible(tester, find.bySemanticsLabel('Tires'));
    expect(find.text('2/2 checked'), findsOneWidget);
    expect(find.text('All done'), findsOneWidget);
    final run = (await tester.runAsync(
      () => ChecklistRepository(db).runById(1),
    ))!;
    expect(run.isComplete, isTrue);
  });

  testWidgets('a missing run says nothing is pending', (tester) async {
    await openFormAt(tester, '/checklist-run?runId=99');
    expect(
      find.text('Nothing pending. Tap + to start a checklist.'),
      findsOneWidget,
    );
  });

  test('old schedule links keep the vehicle', () {
    expect(
      MaintenanceSchedulesRedirect.target('4'),
      '/maintenance/reminders?vehicleId=4',
    );
    expect(MaintenanceSchedulesRedirect.target(null), '/maintenance/reminders');
  });

  testWidgets('/maintenance-schedules opens Reminders', (tester) async {
    await openFormAt(tester, '/maintenance-schedules?vehicleId=1');
    expect(find.byType(MaintenanceSchedulesRedirect), findsNothing);
    expect(find.byType(RemindersScreen), findsOneWidget);
  });
}
