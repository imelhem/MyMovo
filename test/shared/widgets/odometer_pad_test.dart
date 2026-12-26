// The odometer is typed on a PIN-style keypad sheet (App UI design).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/shared/widgets/form_fields.dart';

import '../../support/pump_app.dart';

void main() {
  testWidgets('a tap opens the keypad; Done writes the digits', (tester) async {
    final controller = TextEditingController();
    await pumpInApp(
      tester,
      OdometerDrumField(
        label: 'Odometer (km)',
        controller: controller,
        unit: 'km',
        placeholder: '1000',
        last: 1000,
        formatDistance: (d) => '$d km',
      ),
    );
    await tester.tap(find.byType(OdometerDrumField));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('odometer-pad')), findsOne);

    for (final d in ['1', '0', '5', '0']) {
      await tester.tap(find.bySemanticsLabel(d).last);
      await tester.pump();
    }
    expect(find.text('50 km since the last reading'), findsOne);
    await tester.tap(find.bySemanticsLabel('Delete digit'));
    await tester.tap(find.bySemanticsLabel('9').last);
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Done'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('odometer-pad')), findsNothing);
    expect(controller.text, '1059');
  });

  testWidgets('typing replaces the reading instead of extending it', (
    tester,
  ) async {
    final controller = TextEditingController(text: '1200');
    await pumpInApp(
      tester,
      OdometerDrumField(label: 'Odometer', controller: controller),
    );
    await tester.tap(find.byType(OdometerDrumField));
    await tester.pumpAndSettle();
    for (final d in ['1', '3', '0', '0']) {
      await tester.tap(find.bySemanticsLabel(d).last);
      await tester.pump();
    }
    await tester.tap(find.bySemanticsLabel('Done'));
    await tester.pumpAndSettle();
    expect(controller.text, '1300');

    // Done before any key keeps the reading.
    await tester.tap(find.byType(OdometerDrumField));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Done'));
    await tester.pumpAndSettle();
    expect(controller.text, '1300');
  });

  testWidgets('closing the keypad keeps the old reading', (tester) async {
    final controller = TextEditingController(text: '1200');
    await pumpInApp(
      tester,
      OdometerDrumField(label: 'Odometer', controller: controller),
    );
    await tester.tap(find.byType(OdometerDrumField));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('3').last);
    await tester.tap(find.bySemanticsLabel('Close'));
    await tester.pumpAndSettle();
    expect(controller.text, '1200');
  });
}
