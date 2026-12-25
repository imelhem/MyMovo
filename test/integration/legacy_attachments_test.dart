// Plan §4.4: attachment and photo URIs the legacy app stored keep working
// when the iOS container path has changed since they were saved.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/core/utils/photo.dart';
import 'package:mymovo/data/logs/fuel_logs.dart';
import 'package:mymovo/data/vehicles/vehicles.dart';
import 'package:mymovo/shared/widgets/attachment_field.dart';
import 'package:mymovo/shared/widgets/vehicle_dropdown.dart'
    show documentRootProvider;
import 'package:path/path.dart' as p;

import '../support/pump_app.dart';

const _oldContainer =
    'file:///var/mobile/Containers/Data/Application/OLD-UUID/Documents';

void main() {
  late Directory root;
  setUp(() => root = Directory.systemTemp.createTempSync('legacy_attach'));
  tearDown(() => root.deleteSync(recursive: true));

  File place(String folder, String name) =>
      File(p.join(root.path, folder, name))
        ..createSync(recursive: true)
        ..writeAsBytesSync([0xFF, 0xD8, 0xFF]);

  List<Override> rootOverride() => [
    documentRootProvider.overrideWith((_) async => root),
  ];

  testWidgets('a stored attachments JSON with a stale iOS path shows the '
      'files where they are now', (tester) async {
    final current = place('attachments', 'attachment-1-a.jpg');
    final unchanged = place('attachments', 'attachment-2-b.png');
    final stored = jsonEncode([
      '$_oldContainer/attachments/attachment-1-a.jpg',
      Uri.file(unchanged.path).toString(),
    ]);
    await pumpMyMovo(
      tester,
      overrides: rootOverride(),
      seed: (db) async {
        final car = (await VehicleRepository(
          db,
        ).create(const NewVehicle(make: 'Toyota', model: 'Hilux')))!.id;
        await FuelLogRepository(db).create(
          FuelLogInput(
            vehicleId: car,
            date: '2026-12-01',
            odometer: 1100,
            liters: 40,
            cost: 80,
            pricePerLiter: 2,
            fullTank: true,
            station: null,
            attachments: stored,
          ),
        );
      },
    );
    GoRouter.of(tester.element(find.byType(Scaffold).first))
        .push('/log-view?kind=fuel&id=1');
    await drainIo(tester);

    await tester.scrollUntilVisible(
      find.byType(AttachmentField),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await drainIo(tester);
    final shown = tester
        .widgetList<Image>(
          find.descendant(
            of: find.byType(AttachmentField),
            matching: find.byType(Image),
          ),
        )
        .map(
          (i) => switch (i.image) {
            ResizeImage(:final FileImage imageProvider) => imageProvider,
            final FileImage f => f,
            final other => throw StateError('$other'),
          },
        )
        .map((f) => f.file.path)
        .toSet();
    expect(shown, {current.path, unchanged.path});
  });

  test('deleting a photo with a stale iOS path removes the file where it '
      'is now', () {
    final photo = place('vehicle-photos', 'vehicle-9.jpg');
    removePhoto('$_oldContainer/vehicle-photos/vehicle-9.jpg', root);
    expect(photo.existsSync(), isFalse);
  });

  test('without the document root only the stored path is tried, as '
      'legacy', () {
    final photo = place('vehicle-photos', 'vehicle-9.jpg');
    removePhoto('$_oldContainer/vehicle-photos/vehicle-9.jpg');
    expect(photo.existsSync(), isTrue);
    removePhoto(Uri.file(photo.path).toString());
    expect(photo.existsSync(), isFalse);
  });

  test('a path outside the legacy folders is never redirected', () {
    final other = place('SQLite', 'vehico.db');
    removePhoto('$_oldContainer/SQLite/vehico.db', root);
    expect(other.existsSync(), isTrue);
  });
}
