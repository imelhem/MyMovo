// Ports legacy-rn/test/integration/db/log-validation.test.ts and
// log-validation-context.test.ts.
import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/db/open_database.dart';
import 'package:mymovo/data/logs/expenses.dart';
import 'package:mymovo/data/logs/fuel_logs.dart';
import 'package:mymovo/data/logs/maintenance.dart';
import 'package:mymovo/data/logs/readings.dart';
import 'package:mymovo/data/sql.dart';
import 'package:mymovo/data/validation/log_validation.dart';
import 'package:mymovo/data/validation/validation_history.dart';
import 'package:mymovo/data/vehicles/vehicles.dart';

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

  FuelLogInput fuel(String date, num odometer) => FuelLogInput(
    vehicleId: vehicleId,
    date: date,
    odometer: odometer,
    liters: 40,
    cost: 80,
    pricePerLiter: 2,
    fullTank: true,
    station: null,
    fuelType: 'Gasoline',
    notes: 'Not needed by validation',
    attachments: '["large-receipt"]',
  );

  List<String> check(LogDraft d, List<LogDraft> h) => [
    for (final i in checkLog(d, h, '2026-11-02')) '$i',
  ];

  test(
    'checks persisted fuel with comparable unit prices and quantities',
    () async {
      for (var i = 0; i < 5; i++) {
        await FuelLogRepository(db).create(fuel('2026-10-${10 + i}', 100 + i));
      }
      final history = await loadValidationHistory(db, vehicleId);
      final issues = checkLog(
        LogDraft(
          kind: LogKind.fuel,
          vehicleId: vehicleId,
          date: '2026-10-27',
          category: 'Gasoline',
          quantity: 120,
          unitPrice: 5,
          amount: 600,
          odometer: 200,
        ),
        history,
        '2026-10-27',
      );
      expect(
        [
          for (final i in issues)
            if (i.code == 'unusualValue') i.field,
        ],
        ['amount', 'quantity', 'unitPrice'],
      );
    },
  );

  test(
    'creates acknowledgement storage and removes it with the vehicle',
    () async {
      await db.customInsert(
        'INSERT INTO log_validation_acknowledgements (vehicle_id,kind,draft_json,warnings_json) VALUES (?,?,?,?)',
        variables: sqlArgs([vehicleId, 'fuel', '{}', '[]']),
      );
      Future<int> count() async =>
          (await db
                  .customSelect(
                    'SELECT count(*) AS n FROM log_validation_acknowledgements',
                  )
                  .getSingle())
              .read<int>('n');
      expect(await count(), 1);
      await db.customStatement('DELETE FROM vehicles WHERE id = ?', [
        vehicleId,
      ]);
      expect(await count(), 0);
    },
  );

  test('preserves an explicit zero service total despite retained parts and labor costs', () async {
    final repo = MaintenanceRepository(db);
    final record = await repo.create(
      MaintenanceInput(
        vehicleId: vehicleId,
        date: '2026-10-29',
        type: MaintenanceKind.preventive,
        serviceType: 'Oil',
        description: null,
        cost: 0,
        totalCost: 0,
        partsCost: 60,
        laborCost: 40,
        discount: 100,
      ),
    );
    final saved = await repo.byId(record.id);
    expect(saved?.totalCost, 0);
    expect(saved?.discount, 100);
  });

  for (final kind in [LogKind.fuel, LogKind.expense, LogKind.service]) {
    test('bounded ${kind.name} context preserves warnings', () async {
      for (var i = 1; i <= 35; i++) {
        final date = '2026-10-${((i % 28) + 1).toString().padLeft(2, '0')}';
        switch (kind) {
          case LogKind.fuel:
            await FuelLogRepository(db).create(fuel(date, i * 100));
          case LogKind.expense:
            await ExpenseRepository(db).create(
              ExpenseInput(
                vehicleId: vehicleId,
                date: date,
                category: 'Parking',
                categories: const ['Parking', 'Tax'],
                items: const [
                  (category: 'Parking', amount: 40),
                  (category: 'Tax', amount: 40),
                ],
                amount: 80,
                odometer: i * 100,
                description: null,
              ),
            );
          default:
            await MaintenanceRepository(db).create(
              MaintenanceInput(
                vehicleId: vehicleId,
                date: date,
                serviceType: 'Oil',
                serviceTypes: const ['Oil', 'Filter'],
                items: const [
                  (serviceType: 'Oil', amount: 40),
                  (serviceType: 'Filter', amount: 40),
                ],
                cost: 80,
                totalCost: 80,
                odometer: i * 100,
                description: null,
              ),
            );
        }
      }
      await ReadingRepository(db).create(
        ReadingInput(vehicleId: vehicleId, date: '2026-10-20', odometer: 5000),
      );
      final full = await loadValidationHistory(db, vehicleId);
      for (final date in ['2026-10-15', '2026-10-28', '2026-11-01']) {
        final draft = LogDraft(
          kind: kind,
          vehicleId: vehicleId,
          date: date,
          time: '09:00',
          category: switch (kind) {
            LogKind.fuel => 'Gasoline',
            LogKind.expense => 'parking|tax',
            _ => 'filter|oil',
          },
          amount: 800,
          quantity: kind == LogKind.fuel ? 100 : null,
          unitPrice: kind == LogKind.fuel ? 8 : null,
          odometer: 100,
        );
        final bounded = await loadValidationHistory(db, vehicleId, draft);
        expect(bounded.length, lessThanOrEqualTo(13));
        expect(check(draft, bounded), check(draft, full));
      }
      final emptyTime = LogDraft(
        kind: kind,
        vehicleId: vehicleId,
        date: '2026-10-20',
        time: '',
        odometer: 100,
      );
      expect(
        check(emptyTime, await loadValidationHistory(db, vehicleId, emptyTime)),
        check(emptyTime, full),
      );
      // A duplicate at a different time still counts, even outside the recent ten.
      final draft = full
          .firstWhere((row) => row.kind == kind)
          .copyWith(time: '00:01');
      expect(
        check(draft, await loadValidationHistory(db, vehicleId, draft)),
        check(draft, full),
      );
    });
  }
}
