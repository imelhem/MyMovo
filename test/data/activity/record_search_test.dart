// Port of legacy-rn/test/integration/db/log-search.test.ts.
import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/activity/activity.dart';
import 'package:mymovo/data/activity/record_search.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/db/open_database.dart';
import 'package:mymovo/data/drivers/drivers.dart';
import 'package:mymovo/data/logs/expenses.dart';
import 'package:mymovo/data/logs/fuel_logs.dart';
import 'package:mymovo/data/logs/routes.dart';
import 'package:mymovo/data/vehicles/vehicles.dart';

final labels = RecordSearchLabels(
  kind: (kind) => kind.name,
  fuelType: (fuelType) => fuelType ?? '',
  convertLiters: (liters) => liters,
  pricePerFillUnit: (price) => price,
);

void main() {
  late AppDatabase db;
  late int vehicleId;

  setUp(() async {
    db = openMemoryDatabase();
    vehicleId = (await VehicleRepository(
      db,
    ).create(const NewVehicle(make: 'A', model: 'B')))!.id;
  });
  tearDown(() => db.close());

  int count(List<TimelineItem> items, String query) =>
      items.where((i) => matchesTimelineItem(i, query, labels)).length;

  test('matches gas station, charging station, network and numeric details '
      'without unrelated results', () async {
    final fuel = FuelLogRepository(db);
    await fuel.create(
      FuelLogInput(
        vehicleId: vehicleId,
        date: '2026-10-27',
        odometer: 15000,
        liters: 40,
        cost: 80,
        pricePerLiter: 2,
        fullTank: true,
        station: 'Shell Central',
      ),
    );
    await fuel.create(
      FuelLogInput(
        vehicleId: vehicleId,
        date: '2026-10-28',
        odometer: 15100,
        liters: 0,
        cost: 20,
        pricePerLiter: null,
        fullTank: false,
        station: null,
        chargingStation: 'North Plaza',
        chargingNetwork: 'Volt Network',
        chargingKwh: 25,
        fuelType: 'Electric',
      ),
    );
    final items = await ActivityRepository(db).load(vehicleId);
    expect(count(items, 'shell central ٤٠'), 1);
    expect(count(items, 'north plaza volt'), 1);
    expect(count(items, '15,000'), 1);
    expect(count(items, 'nonexistent station'), 0);
  });

  test('resolves driver and place names for expenses and trips, and searches '
      'line items', () async {
    final driver = await DriverRepository(db)
        .create(const DriverInput(name: 'Rami Driver'));
    final place = await db.customInsert(
      "INSERT INTO data_lists(category,name) VALUES ('place', 'Café West')",
    );
    await ExpenseRepository(db).create(
      ExpenseInput(
        vehicleId: vehicleId,
        date: '2026-10-27',
        category: 'Parking',
        categories: const ['Parking'],
        items: const [(category: 'Parking', amount: 15)],
        amount: 15,
        description: null,
        driverId: driver!.id,
        locationId: place,
        paymentMethod: 'Visa',
      ),
    );
    await RouteRepository(db).create(
      RouteInput(
        vehicleId: vehicleId,
        startDate: '2026-10-27',
        endDate: '2026-10-27',
        originPlaceId: place,
        driverId: driver.id,
        routeType: RouteType.freight,
        contractor: 'Acme Logistics',
        weight: 350,
        reason: 'Delivery',
      ),
    );
    final items = await ActivityRepository(db).load(vehicleId);
    expect(count(items, 'rami cafe'), 2);
    expect(count(items, 'Visa Parking 15'), 1);
    expect(count(items, 'acme 350 delivery'), 1);
  });

  test('normalizeSearch folds accents, case and Eastern Arabic digits', () {
    expect(normalizeSearch('Café ٤٢ ۷'), 'cafe 42 7');
  });
}
