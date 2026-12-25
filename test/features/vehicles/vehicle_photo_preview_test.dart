// Port of legacy-rn/test/unit/components/vehicle-photo-preview.test.tsx.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/data/vehicles/vehicles.dart';
import 'package:mymovo/features/vehicles/vehicle_details_screen.dart';
import 'package:mymovo/shared/widgets/vehicle_dropdown.dart'
    show documentRootProvider;

import '../../support/pump_app.dart';

/// A 1×1 transparent PNG.
const png = [
  137,
  80,
  78,
  71,
  13,
  10,
  26,
  10,
  0,
  0,
  0,
  13,
  73,
  72,
  68,
  82,
  0,
  0,
  0,
  1,
  0,
  0,
  0,
  1,
  8,
  6,
  0,
  0,
  0,
  31,
  21,
  196,
  137,
  0,
  0,
  0,
  13,
  73,
  68,
  65,
  84,
  120,
  156,
  99,
  0,
  1,
  0,
  0,
  5,
  0,
  1,
  13,
  10,
  45,
  180,
  0,
  0,
  0,
  0,
  73,
  69,
  78,
  68,
  174,
  66,
  96,
  130,
];

String location(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(VehicleDetailsScreen)))
        .routerDelegate
        .currentConfiguration
        .last
        .matchedLocation;

Future<void> open(
  WidgetTester tester, {
  String? photoUri,
  String initial = '/vehicle/1',
  String? push,
}) async {
  final root = Directory.systemTemp.createTempSync('mymovo_photo');
  addTearDown(() => root.deleteSync(recursive: true));
  await pumpMyMovo(
    tester,
    initialLocation: initial,
    overrides: [documentRootProvider.overrideWith((_) async => root)],
    seed: (db) async {
      await VehicleRepository(db).create(
        NewVehicle(
          make: 'Widget',
          model: 'car',
          photoUri: photoUri?.replaceFirst('<root>', root.path),
        ),
      );
      if (photoUri != null) {
        final file = File(
          Uri.parse(photoUri.replaceFirst('<root>', root.path)).toFilePath(),
        );
        file.parent.createSync(recursive: true);
        file.writeAsBytesSync(png);
      }
    },
  );
  if (push != null) {
    GoRouter.of(tester.element(find.byType(Scaffold).last)).push(push);
    await drainIo(tester);
  }
}

void main() {
  testWidgets('the vehicle photo shows, contained, beside Change photo', (
    tester,
  ) async {
    await open(tester, photoUri: 'file://<root>/vehicle-photos/car-1.png');
    final image = tester.widget<Image>(find.byType(Image));
    expect(image.fit, BoxFit.contain);
    expect(image.semanticLabel, 'Widget car');
    expect(tester.getSize(find.byType(Image)).height, greaterThan(0));
    expect(find.bySemanticsLabel('Change photo'), findsOneWidget);
  });

  testWidgets('no photo offers Add photo', (tester) async {
    await open(tester);
    expect(find.bySemanticsLabel('Add photo'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  for (final (source, history, expected) in [
    ('widget', true, '/'),
    (null, false, '/'),
    (null, true, '/maintenance/reminders'),
  ]) {
    testWidgets('Close from ${source ?? 'the app'} with${history ? '' : 'out'} '
        'history goes to $expected', (tester) async {
      final path = source == null ? '/vehicle/1' : '/vehicle/1?source=$source';
      await open(
        tester,
        initial: history ? '/maintenance/reminders' : path,
        push: history ? path : null,
      );
      await tester.tap(
        find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.label == 'Close',
        ),
      );
      await drainIo(tester);
      expect(find.byType(VehicleDetailsScreen), findsNothing);
      final router = GoRouter.of(tester.element(find.byType(Scaffold).last));
      expect(router.routerDelegate.currentConfiguration.uri.path, expected);
    });
  }
}
