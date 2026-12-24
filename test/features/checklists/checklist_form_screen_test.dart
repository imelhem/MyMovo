import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/checklists/checklists.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/features/checklists/checklist_form_screen.dart';

import '../../support/form_helpers.dart';

Future<List<ChecklistRun>> runs(WidgetTester tester, AppDatabase db) async =>
    (await tester.runAsync(() => ChecklistRepository(db).runs(testCar)))!;

void main() {
  testWidgets('runs the linked template with the ticked items', (
    tester,
  ) async {
    final db = await openFormAt(tester, '/checklist-form?templateId=2');
    expect(find.byType(ChecklistFormScreen), findsOneWidget);
    expect(find.text('New Checklist'), findsOneWidget);
    expect(find.text('Items (0/5)'), findsOneWidget);
    await tapVisible(tester, find.bySemanticsLabel('Clean windshield'));
    await tapVisible(tester, find.bySemanticsLabel('Check engine oil'));
    expect(find.text('Items (2/5)'), findsOneWidget);
    // Tapping again unticks.
    await tapVisible(tester, find.bySemanticsLabel('Check engine oil'));
    expect(find.text('Save checklist (1/5)'), findsOneWidget);
    await tapVisible(tester, find.text('Save checklist (1/5)'));
    final run = (await runs(tester, db)).single;
    expect(run.templateId, 2);
    expect(
      [
        for (final i in run.items)
          if (i.checked) i.label,
      ],
      ['Clean windshield'],
    );
    expect(run.items, hasLength(5));
    expect(find.byType(ChecklistFormScreen), findsNothing);
  });

  testWidgets('switching template resets the items', (tester) async {
    await openFormAt(tester, '/checklist-form?templateId=2');
    await tapVisible(tester, find.bySemanticsLabel('Clean windshield'));
    await tapVisible(tester, find.bySemanticsLabel('Pre-trip inspection (8)'));
    expect(find.text('Items (0/8)'), findsOneWidget);
    expect(find.bySemanticsLabel('Lights and signals'), findsOneWidget);
  });

  testWidgets('an unknown template falls back to the first one', (
    tester,
  ) async {
    final db = await openFormAt(tester, '/checklist-form?templateId=999');
    final first = (await tester.runAsync(
      () => ChecklistRepository(db).templates(),
    ))!.first;
    expect(find.text('Items (0/${first.itemCount})'), findsOneWidget);
  });

  testWidgets('without templates it asks for a checklist', (tester) async {
    final db = await openFormAt(
      tester,
      '/checklist-form',
      seed: (db) async {
        await db.customStatement('DELETE FROM checklist_template_items');
        await db.customStatement('DELETE FROM checklist_templates');
      },
    );
    await tapVisible(tester, find.text('Save checklist (0/0)'));
    expect(find.text('Select a checklist.'), findsOneWidget);
    expect(await runs(tester, db), isEmpty);
  });
}
