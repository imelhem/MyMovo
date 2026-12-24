// Port of legacy-rn/test/unit/components/vehicle-deletion.test.tsx, against
// the deletion state rather than a harness widget.
import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/db/open_database.dart';
import 'package:mymovo/data/logs/incomes.dart';
import 'package:mymovo/data/logs/routes.dart';
import 'package:mymovo/data/reminders/reminders.dart';
import 'package:mymovo/data/vehicles/vehicles.dart';
import 'package:mymovo/shared/hooks/vehicle_deletion.dart';

void main() {
  late AppDatabase db;
  late Vehicle vehicle;
  late int deletedCalls;
  late VehicleDeletion deletion;

  setUp(() async {
    db = openMemoryDatabase();
    vehicle = (await VehicleRepository(db)
        .create(const NewVehicle(make: 'A', model: 'B')))!;
    deletedCalls = 0;
    deletion = VehicleDeletion(db: db, onDeleted: () async => deletedCalls++);
  });
  tearDown(() async {
    deletion.dispose();
    await db.close();
  });

  Future<Vehicle?> stored() => VehicleRepository(db).byId(vehicle.id);

  test('requires a second confirmation before deleting a vehicle with '
      'income logs', () async {
    await IncomeRepository(db).create(
      IncomeInput(
        vehicleId: vehicle.id,
        date: '2026-10-27',
        source: 'Client',
        amount: 10,
      ),
    );
    deletion.requestDelete(vehicle);
    await deletion.confirm();
    expect(deletion.stage, 2);
    expect(deletion.count, 1);
    expect(await stored(), isNotNull);
    expect(deletedCalls, 0);
    await deletion.confirm();
    expect(deletedCalls, 1);
    expect(await stored(), isNull);
    expect(deletion.vehicle, isNull);
  });

  test(
    'cancel on the second prompt preserves the vehicle and its records',
    () async {
      await ReminderRepository(db)
          .create(ReminderInput(vehicleId: vehicle.id, title: 'Test reminder'));
      deletion.requestDelete(vehicle);
      await deletion.confirm();
      expect(deletion.stage, 2);
      deletion.cancel();
      expect(deletion.vehicle, isNull);
      expect(await stored(), isNotNull);
      expect(await VehicleRepository(db).recordCount(vehicle.id), 1);
      expect(deletedCalls, 0);
    },
  );

  test('deletes an empty vehicle with the normal confirmation', () async {
    deletion.requestDelete(vehicle);
    await deletion.confirm();
    expect(deletedCalls, 1);
    expect(await stored(), isNull);
  });

  test(
    'checks the count again if a record was added during confirmation',
    () async {
      await ReminderRepository(
        db,
      ).create(ReminderInput(vehicleId: vehicle.id, title: 'First reminder'));
      deletion.requestDelete(vehicle);
      await deletion.confirm();
      expect(deletion.stage, 2);
      await RouteRepository(db).create(
        RouteInput(
          vehicleId: vehicle.id,
          routeType: RouteType.trip,
          distance: 5,
        ),
      );
      await deletion.confirm();
      expect(deletion.busy, isFalse);
      expect(deletion.count, 2);
      expect(await stored(), isNotNull);
      expect(deletedCalls, 0);
      await deletion.confirm();
      expect(deletedCalls, 1);
    },
  );
}
