// A form opened straight from a link (Android widget, notification) is
// alone on the stack: Close and Back go to the Garage, not out of the app.
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/features/garage/garage_screen.dart';
import 'package:mymovo/features/logs/expense_form_screen.dart';

import '../support/form_helpers.dart';
import '../support/pump_app.dart';

void main() {
  Future<void> openAlone(WidgetTester tester) async {
    await openFormAt(tester, '/settings');
    GoRouter.of(tester.element(find.byType(Scaffold).first))
        .go('/expense-form');
    await drainIo(tester);
    expect(find.byType(ExpenseFormScreen), findsOneWidget);
  }

  testWidgets('Close goes to the Garage', (tester) async {
    await openAlone(tester);
    await tester.tap(find.bySemanticsLabel('Close').first);
    await drainIo(tester);
    expect(find.byType(GarageScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Back goes to the Garage', (tester) async {
    await openAlone(tester);
    final handled = await tester.binding.handlePopRoute();
    await drainIo(tester);
    expect(handled, isTrue);
    expect(find.byType(GarageScreen), findsOneWidget);
  });
}
