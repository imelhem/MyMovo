import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/data/checklists/checklists.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/features/checklists/checklist_form_screen.dart';
import 'package:mymovo/features/checklists/checklists_screen.dart';

import '../../support/form_helpers.dart';
import '../../support/pump_app.dart';

Future<void> seedRun(AppDatabase db, String name, List<bool> checks) async {
  final tpl = await ChecklistRepository(db).createTemplate(name);
  await ChecklistRepository(db).createRun(
    ChecklistRunInput(
      vehicleId: testCar,
      templateId: tpl,
      date: '2026-12-01',
      items: [
        for (final (i, c) in checks.indexed)
          (label: '$name item $i', checked: c),
      ],
    ),
  );
}

void main() {
  testWidgets('splits pending and completed runs; ticks an item', (
    tester,
  ) async {
    final db = await openFormAt(
      tester,
      '/checklists',
      seed: (db) async {
        await seedRun(db, 'Alpha', [true, false]);
        await seedRun(db, 'Beta', [true]);
      },
    );
    expect(find.byType(ChecklistsScreen), findsOneWidget);
    expect(find.text('Pending (1)'), findsOneWidget);
    expect(find.text('Completed (1)'), findsOneWidget);
    expect(find.text('2026-12-01 · 1/2 checked'), findsOneWidget);

    await tapVisible(tester, find.text('2026-12-01 · 1/2 checked'));
    await tapVisible(tester, find.bySemanticsLabel('Alpha item 1'));
    // The taller run rows push the heading above the fold.
    await tester.scrollUntilVisible(
      find.text('Pending (0)'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Pending (0)'), findsOneWidget);
    expect(find.text('Completed (2)'), findsOneWidget);
    final runs = (await tester.runAsync(
      () => ChecklistRepository(db).runs(testCar),
    ))!;
    expect(runs.every((r) => r.isComplete), isTrue);
  });

  testWidgets('edits templates: add, add an item, remove it, delete', (
    tester,
  ) async {
    final db = await openFormAt(tester, '/checklists');
    final templates = ChecklistRepository(db);
    final before = (await tester.runAsync(templates.templates))!.length;

    await tester.ensureVisible(find.byType(TextField).last);
    await tester.enterText(find.byType(TextField).last, ' Winter ');
    await tapVisible(tester, find.bySemanticsLabel('Add template'));
    expect(find.text('Winter'), findsOneWidget);
    expect((await tester.runAsync(templates.templates))!.length, before + 1);

    await tapVisible(tester, find.text('Winter'));
    final itemInput = find.widgetWithText(TextField, 'Add item…');
    await tester.enterText(itemInput, 'Snow chains');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await drainIo(tester);
    expect(find.text('Snow chains'), findsOneWidget);
    expect(find.text('1 item'), findsOneWidget);

    await tapVisible(tester, find.bySemanticsLabel('Remove Snow chains'));
    expect(find.text('Snow chains'), findsNothing);

    await tapVisible(tester, find.bySemanticsLabel('Delete Winter'));
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await drainIo(tester);
    expect(find.text('Winter'), findsNothing);
    expect((await tester.runAsync(templates.templates))!.length, before);
  });

  testWidgets('the bottom button starts a checklist for the vehicle', (
    tester,
  ) async {
    await openFormAt(tester, '/checklists');
    expect(
      find.text('Nothing pending. Tap + to start a checklist.'),
      findsOneWidget,
    );
    await tapVisible(tester, find.bySemanticsLabel('New Checklist'));
    expect(find.byType(ChecklistFormScreen), findsOneWidget);
  });
}
