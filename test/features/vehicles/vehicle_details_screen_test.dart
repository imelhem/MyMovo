import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/app/format.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/data/settings/app_settings.dart';
import 'package:mymovo/data/vehicles/vehicles.dart';
import 'package:mymovo/features/vehicles/vehicle_details_screen.dart';

import '../../support/form_helpers.dart';

void main() {
  test('addedStamp splits the SQLite timestamp', () {
    final f = AppFormat(AppSettings.defaults, 'en');
    expect(addedStamp(f, null), isNull);
    expect(addedStamp(f, '  '), isNull);
    expect(
      addedStamp(f, '2026-03-04 09:15:22'),
      '${f.date('2026-03-04')} · 09:15',
    );
    expect(addedStamp(f, '2026-03-04'), f.date('2026-03-04'));
  });

  testWidgets('shows the vehicle and toggles it inactive', (tester) async {
    final db = await openFormAt(tester, '/vehicle/1');
    expect(find.byType(VehicleDetailsScreen), findsOneWidget);
    expect(find.text('Toyota Corolla'), findsWidgets);
    expect(find.text('Make'), findsOneWidget);
    expect(find.text('1,000 km'), findsOneWidget);
    expect(find.text('Log hours'), findsNothing);

    await tester.scrollUntilVisible(
      find.byType(Switch),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    final vehicle = await VehicleRepository(db).byId(testCar);
    expect(vehicle!.isActive, isFalse);
  });
}
