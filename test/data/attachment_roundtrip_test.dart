// Port of legacy-rn/test/integration/db/attachment-roundtrip.test.ts.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/backup/tables.dart';
import 'package:mymovo/data/checklists/checklists.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/db/open_database.dart';
import 'package:mymovo/data/logs/expenses.dart';
import 'package:mymovo/data/logs/fuel_logs.dart';
import 'package:mymovo/data/logs/incomes.dart';
import 'package:mymovo/data/logs/maintenance.dart';
import 'package:mymovo/data/logs/readings.dart';
import 'package:mymovo/data/logs/routes.dart';
import 'package:mymovo/data/patch.dart';
import 'package:mymovo/data/reminders/reminders.dart';
import 'package:mymovo/data/vehicles/vehicles.dart';
import 'package:sqlite3/sqlite3.dart' as raw;

const original = '["data:image/png;base64,dGVzdA=="]';
const replacement = '["file:///attachments/replacement.jpg"]';
const date = '2026-10-26';

typedef Case = ({
  int id,
  Future<String?> Function(int id) reload,
  Future<void> Function(int id, String? attachments) change,
});

void main() {
  late AppDatabase db;
  late int v;

  setUp(() async {
    db = openMemoryDatabase();
    v = (await VehicleRepository(db).create(
      const NewVehicle(make: 'A', model: 'B', name: 'Attachment test'),
    ))!.id;
  });
  tearDown(() => db.close());

  test('photos are created, reloaded, replaced and cleared on every editable '
      'record type', () async {
    FuelLogInput fuel(String? a) => FuelLogInput(
      vehicleId: v,
      date: date,
      odometer: 100,
      liters: 10,
      cost: 20,
      pricePerLiter: 2,
      fullTank: true,
      station: null,
      attachments: a,
    );
    ExpenseInput expense(String? a) => ExpenseInput(
      vehicleId: v,
      date: date,
      category: 'Parking',
      amount: 10,
      description: null,
      attachments: a,
    );
    MaintenanceInput service(String? a) => MaintenanceInput(
      vehicleId: v,
      date: date,
      serviceType: 'Oil',
      cost: 30,
      description: null,
      attachments: a,
    );
    ReadingInput reading(String? a) =>
        ReadingInput(vehicleId: v, date: date, odometer: 110, attachments: a);
    RouteInput route(String? a) =>
        RouteInput(vehicleId: v, routeType: RouteType.trip, attachments: a);
    IncomeInput income(String? a) => IncomeInput(
      vehicleId: v,
      date: date,
      source: 'Trip',
      amount: 50,
      attachments: a,
    );
    final fuels = FuelLogRepository(db);
    final expenses = ExpenseRepository(db);
    final services = MaintenanceRepository(db);
    final readings = ReadingRepository(db);
    final routes = RouteRepository(db);
    final incomes = IncomeRepository(db);
    final reminders = ReminderRepository(db);
    final cases = <Case>[
      (
        id: (await fuels.create(fuel(original))).id,
        reload: (id) async => (await fuels.byId(id))?.attachments,
        change: (id, a) => fuels.update(id, fuel(a)),
      ),
      (
        id: (await expenses.create(expense(original))).id,
        reload: (id) async => (await expenses.byId(id))?.attachments,
        change: (id, a) => expenses.update(id, expense(a)),
      ),
      (
        id: (await services.create(service(original))).id,
        reload: (id) async => (await services.byId(id))?.attachments,
        change: (id, a) => services.update(id, service(a)),
      ),
      (
        id: (await readings.create(reading(original)))!.id,
        reload: (id) async => (await readings.byId(id))?.attachments,
        change: (id, a) => readings.update(id, reading(a)),
      ),
      (
        id: (await routes.create(route(original)))!.id,
        reload: (id) async => (await routes.byId(id))?.attachments,
        change: (id, a) => routes.update(id, route(a)),
      ),
      (
        id: (await incomes.create(income(original)))!.id,
        reload: (id) async => (await incomes.byId(id))?.attachments,
        change: (id, a) => incomes.update(id, income(a)),
      ),
      (
        id: (await reminders.create(
          ReminderInput(
            vehicleId: v,
            title: 'Service',
            dueDate: date,
            attachments: original,
          ),
        ))!.id,
        reload: (id) async => (await reminders.byId(id))?.attachments,
        change: (id, a) =>
            reminders.update(id, ReminderPatch(attachments: Patch(a))),
      ),
    ];
    for (final (i, c) in cases.indexed) {
      expect(await c.reload(c.id), original, reason: '$i');
      await c.change(c.id, replacement);
      expect(await c.reload(c.id), replacement, reason: '$i');
      await c.change(c.id, null);
      expect(await c.reload(c.id), isNull, reason: '$i');
    }
  });

  test('checklist photos persist; a status-only reminder update keeps its '
      'photos', () async {
    final run = await ChecklistRepository(db).createRun(
      ChecklistRunInput(
        vehicleId: v,
        date: date,
        attachments: original,
        items: const [(label: 'Tires', checked: true)],
      ),
    );
    expect(
      (await ChecklistRepository(db).runById(run!.id))!.attachments,
      original,
    );
    final reminders = ReminderRepository(db);
    final reminder = await reminders.create(
      ReminderInput(vehicleId: v, title: 'Oil', attachments: original),
    );
    await reminders.update(reminder!.id, const ReminderPatch(status: 'done'));
    expect((await reminders.byId(reminder.id))!.attachments, original);
  });

  test(
    'an old install gains the attachment columns once; backups carry them',
    () async {
      final dir = Directory.systemTemp.createTempSync('mymovo_attach');
      addTearDown(() => dir.deleteSync(recursive: true));
      final file = File('${dir.path}/vehico.db');
      final fresh = openDatabaseFile(file);
      await fresh.customSelect('SELECT 1').get();
      await fresh.close();
      const tables = ['fuel_logs', 'incomes', 'reminders', 'checklist_runs'];
      final conn = raw.sqlite3.open(file.path);
      for (final table in tables) {
        conn.execute('ALTER TABLE $table DROP COLUMN attachments');
      }
      conn.execute('PRAGMA user_version = 1');
      conn.close();
      for (var open = 0; open < 2; open++) {
        final db = openDatabaseFile(file);
        for (final table in tables) {
          final columns = await db
              .customSelect('PRAGMA table_info($table)')
              .get();
          expect(
            columns.where((c) => c.read<String>('name') == 'attachments'),
            hasLength(1),
            reason: table,
          );
          expect(
            backupTables.firstWhere((t) => t.name == table).columns,
            contains('attachments'),
          );
        }
        await db.close();
      }
    },
  );
}
