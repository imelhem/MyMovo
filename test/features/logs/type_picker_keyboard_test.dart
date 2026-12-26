// Regression: closing the expense-type picker while the keyboard hides
// rebuilt the fading dialog against disposed picker state (crash on device).
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/data/vehicles/vehicles.dart';

import '../../support/pump_app.dart';

void main() {
  testWidgets('closing the type picker as the keyboard hides does not crash', (
    tester,
  ) async {
    await pumpMyMovo(
      tester,
      seed: (db) async {
        await VehicleRepository(db)
            .create(const NewVehicle(make: 'A', model: 'B'));
      },
    );
    GoRouter.of(tester.element(find.byType(Scaffold).first))
        .push('/expense-form');
    await drainIo(tester);
    await tester.ensureVisible(
      find.bySemanticsLabel('Select expense types').last,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Select expense types').last);
    await drainIo(tester);
    tester.view.viewInsets = const FakeViewPadding(bottom: 600);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Car wash').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done (1)'));
    await tester.pump();
    tester.view.viewInsets = FakeViewPadding.zero;
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    await drainIo(tester);
  });
}
