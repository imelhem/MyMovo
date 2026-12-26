// Manage data and the list editor. Legacy had no test for either screen;
// the list rules themselves are covered by test/data/lists_test.dart.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/app/ionicons.dart';
import 'package:mymovo/app/providers.dart';
import 'package:mymovo/data/lists/lists.dart';
import 'package:mymovo/features/reports/reports_screen.dart';
import 'package:mymovo/features/settings/list_editor_screen.dart';
import 'package:mymovo/features/settings/manage_data_screen.dart';
import 'package:mymovo/shared/widgets/swipeable_row.dart';

import '../../support/form_helpers.dart' show tapVisible;
import '../../support/pump_app.dart';

Future<void> open(WidgetTester tester, String path) async {
  await pumpMyMovo(tester);
  GoRouter.of(tester.element(find.byType(Scaffold).first)).push(path);
  await drainIo(tester);
}

Future<List<String>> names(WidgetTester tester, ListCategory c) async {
  final db = ProviderScope.containerOf(
    tester.element(find.byType(Scaffold).last),
  ).read(databaseProvider);
  final items = await tester.runAsync(() => ListRepository(db).items(c));
  return [for (final i in items!) i.name];
}

void main() {
  testWidgets('Manage data lists every category with its count', (
    tester,
  ) async {
    await open(tester, '/manage-data');
    expect(find.byType(ManageDataScreen), findsOneWidget);
    expect(find.text('Charging networks', findRichText: true), findsOneWidget);
    await tapVisible(tester, find.text('Gas stations', findRichText: true));
    final editor = tester.widget<ListEditorScreen>(
      find.byType(ListEditorScreen),
    );
    expect(editor.params['category'], 'gas_station');
  });

  testWidgets('fuel types are fixed: no add button, no edit', (tester) async {
    await open(tester, '/list-editor?category=fuel_type');
    expect(find.byIcon(Ionicons.add), findsNothing);
    expect(find.byIcon(Ionicons.pencil), findsNothing);
    expect(
      tester
          .widgetList<SwipeableRow>(find.byType(SwipeableRow))
          .every((r) => r.disabled),
      isTrue,
    );
  });

  testWidgets('add, rename and delete an entry', (tester) async {
    await open(tester, '/list-editor?category=gas_station');
    expect(find.text('Gas stations'), findsOneWidget);

    await tester.tap(find.byIcon(Ionicons.add));
    await tester.pumpAndSettle();
    expect(find.text('Add entry'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '  Shell  ');
    await tester.pump();
    await tester.tap(
      find.text('Add').last,
    ); // the editor's save, not the header
    await drainIo(tester);
    expect(await names(tester, ListCategory.gasStation), contains('Shell'));
    expect(find.text('Shell'), findsOneWidget);
    expect(find.text('Not used yet'), findsOneWidget);

    await tester.tap(find.text('Shell'));
    await tester.pumpAndSettle();
    expect(find.text('Edit entry'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Shell Express');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await drainIo(tester);
    expect(await names(tester, ListCategory.gasStation), ['Shell Express']);

    tester.widget<SwipeableRow>(find.byType(SwipeableRow)).onDelete();
    await tester.pumpAndSettle();
    expect(find.text('Delete'), findsWidgets);
    await tester.tap(find.text('Delete').last);
    await drainIo(tester);
    expect(await names(tester, ListCategory.gasStation), isEmpty);
    expect(find.text('Nothing saved yet'), findsOneWidget);
  });

  testWidgets('a blank name cannot be saved', (tester) async {
    await open(tester, '/list-editor?category=place');
    final before = await names(tester, ListCategory.place);
    await tester.tap(find.byIcon(Ionicons.add));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '   ');
    await tester.pump();
    await tester.tap(
      find.text('Add').last,
    ); // the editor's save, not the header
    await drainIo(tester);
    expect(find.text('Add entry'), findsOneWidget);
    expect(await names(tester, ListCategory.place), before);
  });

  testWidgets('an expense category opens its expense report', (tester) async {
    await open(tester, '/list-editor?category=expense_category');
    final first = (await names(tester, ListCategory.expenseCategory)).first;
    await tapVisible(tester, find.text(first));
    final reports = tester.widget<ReportsScreen>(find.byType(ReportsScreen));
    expect(reports.params, {'tab': 'expense', 'category': first});
  });

  testWidgets('an unknown category falls back to fuel types', (tester) async {
    await open(tester, '/list-editor?category=nope');
    expect(find.text('Fuel types'), findsOneWidget);
    expect(find.byIcon(Ionicons.add), findsNothing);
  });
}
