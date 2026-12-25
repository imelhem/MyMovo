// Ports legacy-rn/test/unit/db/startup.test.ts and
// test/integration/db/startup-simulation.test.ts, plus the boot-time
// backfills and seeds of legacy-rn/src/db/database.ts.
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/db/database.dart';
import 'package:mymovo/data/db/legacy_boot.dart';
import 'package:mymovo/data/db/open_database.dart';

Future<int> count(AppDatabase db, String sql) async =>
    (await db.customSelect(sql).getSingle()).data.values.first as int;

Future<void> vehicle(AppDatabase db, [int? driverId]) => db.customStatement(
  "INSERT INTO vehicles (make, model, driver_id) VALUES ('Toyota', 'Corolla', ?)",
  [driverId],
);

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('mymovo-boot-'));
  tearDown(() => dir.deleteSync(recursive: true));

  AppDatabase memory() {
    final db = openMemoryDatabase();
    addTearDown(db.close);
    return db;
  }

  group('startup simulations', () {
    test('a fresh install and ten more boots keep user data', () async {
      final db = openDatabaseFile(File('${dir.path}/healthy.db'));
      addTearDown(db.close);
      await runLegacyBootStepsForStartup(db);
      await vehicle(db);
      for (var boot = 0; boot < 10; boot++) {
        await runLegacyBootStepsForStartup(db);
      }
      expect(await count(db, 'SELECT COUNT(*) FROM vehicles'), 1);
      expect(await count(db, 'SELECT COUNT(*) FROM users'), 1);
      expect(await count(db, 'SELECT COUNT(*) FROM checklist_templates'), 4);
      expect(await count(db, 'SELECT COUNT(*) FROM reminder_templates'), 6);
    });

    test('a valid driver assignment gets its vehicle_drivers link', () async {
      final db = memory();
      await runLegacyBootSteps(db);
      await db.customStatement(
        "INSERT INTO drivers (id, name) VALUES (99, 'Valid driver')",
      );
      await vehicle(db, 99);
      await runLegacyBootStepsForStartup(db);
      final row = await db
          .customSelect('SELECT driver_id FROM vehicle_drivers')
          .getSingle();
      expect(row.read<int>('driver_id'), 99);
    });

    test(
      'a stale driver id no longer blocks startup (legacy failed every boot)',
      () async {
        final db = memory();
        await runLegacyBootSteps(db);
        await vehicle(db, 999);
        await runLegacyBootStepsForStartup(db);
        expect(await count(db, 'SELECT COUNT(*) FROM vehicles'), 1);
        expect(await count(db, 'SELECT COUNT(*) FROM vehicle_drivers'), 0);
      },
    );

    test(
      'a held write lock defeats both attempts; the next boot works',
      () async {
        final path = '${dir.path}/locked.db';
        final owner = openDatabaseFile(File(path));
        addTearDown(owner.close);
        await runLegacyBootSteps(owner);
        // Same lock semantics, a 1 ms busy wait instead of production's 3 s.
        final contender = AppDatabase(
          NativeDatabase(
            File(path),
            setup: (db) => db.execute('PRAGMA busy_timeout = 1;'),
          ),
        );
        addTearDown(contender.close);
        await contender.customSelect('SELECT 1').get();
        final raw = NativeDatabase(File(path));
        final holder = AppDatabase(raw);
        addTearDown(holder.close);
        await holder.customSelect('SELECT 1').get();
        await holder.customStatement('BEGIN IMMEDIATE');
        try {
          await expectLater(
            runLegacyBootStepsForStartup(contender),
            throwsA(predicate(isBusyError)),
          );
        } finally {
          await holder.customStatement('ROLLBACK');
        }
        await runLegacyBootStepsForStartup(contender);
      },
    );

    test('an interrupted boot rolls back and the next boot recovers', () async {
      final path = '${dir.path}/interrupted.db';
      final db = openDatabaseFile(File(path));
      addTearDown(db.close);
      await db.customSelect('SELECT 1').get();
      await db.customStatement('''
        CREATE TRIGGER interrupt BEFORE INSERT ON checklist_template_items
        BEGIN SELECT RAISE(ABORT, 'simulated interruption'); END''');
      await expectLater(
        runLegacyBootStepsForStartup(db),
        throwsA(predicate((e) => '$e'.contains('simulated interruption'))),
      );
      expect(await count(db, 'SELECT COUNT(*) FROM checklist_templates'), 0);
      await db.customStatement('DROP TRIGGER interrupt');
      await runLegacyBootStepsForStartup(db);
      expect(await count(db, 'SELECT COUNT(*) FROM checklist_templates'), 4);
    });

    test('read-only storage stops startup', () async {
      final db = memory();
      await runLegacyBootSteps(db);
      await db.customStatement(
        "DELETE FROM app_settings WHERE key = 'checklists_seed_version'",
      );
      await db.customStatement('PRAGMA query_only = ON');
      await expectLater(
        runLegacyBootStepsForStartup(db),
        throwsA(predicate((e) => '$e'.contains('readonly'))),
      );
    });

    test('only busy and locked errors are retried', () {
      expect(isBusyError(Exception('database is locked')), isTrue);
      expect(isBusyError(Exception('SQLITE_BUSY: database busy')), isTrue);
      expect(isBusyError(Exception('Database Locked')), isTrue);
      expect(isBusyError(Exception('disk full')), isFalse);
    });
  });

  group('line item backfill', () {
    test(
      'a single-category expense gets one item with the full amount',
      () async {
        final db = memory();
        await vehicle(db);
        await db.customStatement(
          "INSERT INTO expenses (vehicle_id, date, category, amount) VALUES (1, '2026-01-01', 'Parking', 12.5)",
        );
        await db.customStatement(
          "INSERT INTO maintenance_records (vehicle_id, date, service_type, total_cost) VALUES (1, '2026-01-01', 'Oil change', 80)",
        );
        await runLegacyBootSteps(db);
        await runLegacyBootSteps(db);
        final expense = await db
            .customSelect('SELECT category, amount FROM expense_items')
            .get();
        expect(expense.map((r) => (r.data['category'], r.data['amount'])), [
          ('Parking', 12.5),
        ]);
        final service = await db
            .customSelect('SELECT service_type, amount FROM maintenance_items')
            .get();
        expect(service.map((r) => (r.data['service_type'], r.data['amount'])), [
          ('Oil change', 80.0),
        ]);
      },
    );

    test('a zero inside a real split survives every boot', () async {
      final db = memory();
      await vehicle(db);
      await db.customStatement(
        "INSERT INTO expenses (vehicle_id, date, category, amount) VALUES (1, '2026-01-01', 'Parking', 100)",
      );
      await db.customStatement(
        "INSERT INTO expense_items (expense_id, category, amount) VALUES (1, 'Parking', 0), (1, 'Tolls', 100)",
      );
      for (var boot = 0; boot < 3; boot++) {
        await runLegacyBootSteps(db);
      }
      final rows = await db
          .customSelect(
            'SELECT category, amount FROM expense_items ORDER BY category',
          )
          .get();
      expect(rows.map((r) => (r.data['category'], r.data['amount'])), [
        ('Parking', 0.0),
        ('Tolls', 100.0),
      ]);
    });
  });

  group('drivers from lists', () {
    test('list drivers become drivers, keeping a free id', () async {
      final db = memory();
      await db.customStatement(
        "INSERT INTO drivers (id, name) VALUES (5, 'Already here')",
      );
      await db.customStatement(
        "INSERT INTO data_lists (id, category, name) VALUES (7, 'driver', ' Sam '), (5, 'driver', 'Lee'), (9, 'driver', 'already HERE'), (10, 'driver', '  ')",
      );
      await ensureDriversSeededFromLists(db);
      final rows = await db
          .customSelect('SELECT id, name FROM drivers ORDER BY name')
          .get();
      final byName = {
        for (final r in rows) r.read<String>('name'): r.read<int>('id'),
      };
      expect(byName.keys, ['Already here', 'Lee', 'Sam']);
      expect(byName['Sam'], 7);
      // Lee's id 5 was taken, so Lee gets a new one.
      expect(byName['Lee'], isNot(5));
      expect(
        await count(
          db,
          "SELECT COUNT(*) FROM data_lists WHERE category = 'driver'",
        ),
        0,
      );
    });
  });

  group('seeds', () {
    test(
      'checklists and templates seed once; deleted ones stay deleted',
      () async {
        final db = memory();
        await runLegacyBootSteps(db);
        final items = await db
            .customSelect(
              "SELECT label, position FROM checklist_template_items WHERE template_id = (SELECT id FROM checklist_templates WHERE name = 'Fuel stop check') ORDER BY position",
            )
            .get();
        expect(items.map((r) => r.read<String>('label')), [
          'Record odometer reading',
          'Check tire pressure',
          'Clean windshield',
          'Check engine oil',
          'Top up washer fluid',
        ]);
        expect(items.first.read<int>('position'), 1);
        final oil = await db
            .customSelect(
              "SELECT kind, due_mode, due_odometer, frequency_type, frequency_value, repeat_count, is_default FROM reminder_templates WHERE name = 'Oil change'",
            )
            .getSingle();
        expect(oil.data, {
          'kind': 'maintenance',
          'due_mode': 'odometer',
          'due_odometer': 10000.0,
          'frequency_type': 'km',
          'frequency_value': 10000.0,
          'repeat_count': 0,
          'is_default': 1,
        });

        await db.customStatement('DELETE FROM checklist_templates');
        await db.customStatement('DELETE FROM reminder_templates');
        await runLegacyBootSteps(db);
        expect(await count(db, 'SELECT COUNT(*) FROM checklist_templates'), 0);
        expect(await count(db, 'SELECT COUNT(*) FROM reminder_templates'), 0);
      },
    );

    test(
      'a fresh install from the legacy seed gains nothing at boot',
      () async {
        final db = openMemoryDatabase(
          seedJson: File('assets/seed/legacy_seed.json').readAsStringSync(),
        );
        addTearDown(db.close);
        Future<List<int>> counts() async => [
          for (final t in [
            'checklist_templates',
            'checklist_template_items',
            'reminder_templates',
            'data_lists',
            'drivers',
            'users',
          ])
            await count(db, 'SELECT COUNT(*) FROM $t'),
        ];
        final before = await counts();
        await runLegacyBootSteps(db);
        expect(await counts(), before);
      },
    );
  });
}
