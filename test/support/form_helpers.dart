// Shared steps for the form screen tests.
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/vehicles/vehicles.dart';

import 'pump_app.dart';

/// The vehicle [openFormAt] seeds: Toyota Corolla at 1000 km.
late int testCar;

/// Boots the app with one vehicle (plus [seed]) and pushes [location].
Future<AppDatabase> openFormAt(
  WidgetTester tester,
  String location, {
  OdometerUnit unit = OdometerUnit.km,
  Future<void> Function(AppDatabase db)? seed,
  List<Override> overrides = const [],
}) async {
  final db = await pumpMyMovo(
    tester,
    overrides: overrides,
    seed: (db) async {
      testCar = (await VehicleRepository(db).create(
        NewVehicle(
          make: 'Toyota',
          model: 'Corolla',
          odometer: 1000,
          odometerUnit: unit,
        ),
      ))!.id;
      await seed?.call(db);
    },
  );
  GoRouter.of(tester.element(find.byType(Scaffold).first)).push(location);
  await drainIo(tester);
  return db;
}

/// Scrolls [finder] into view and taps it, then lets IO finish.
Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  // A focused field scrolls itself back into view on every rebuild.
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await drainIo(tester);
}

/// The text input labelled [label] (its semantic label, not the uppercase
/// caption).
Finder field(String label) => find.descendant(
  of: find.bySemanticsLabel(label),
  matching: find.byType(TextField),
);

String fieldText(WidgetTester tester, String label) =>
    tester.widget<TextField>(field(label)).controller!.text;

/// Picks (or adds) [name] in the single-choice list field labelled [label].
Future<void> pickListItem(
  WidgetTester tester,
  String label,
  String name,
) async {
  await tapVisible(tester, find.bySemanticsLabel(label).last);
  await tester.enterText(field('Search or add $label'), name);
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await drainIo(tester);
}
