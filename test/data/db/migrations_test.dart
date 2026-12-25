// Port of the remaining cases of legacy-rn/test/integration/db/
// migrations.test.ts. Legacy `initializeDatabase` is, in Flutter, opening
// the database (drift creates or repairs the schema) and then
// runLegacyBootSteps. Seeding and the basic backfill are in
// legacy_boot_test.dart; schema parity is legacy_schema_parity_test.dart.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/db/database.dart';
import 'package:mymovo/data/db/legacy_boot.dart';
import 'package:mymovo/data/db/open_database.dart';
import 'package:mymovo/data/sql.dart';

Future<List<Map<String, Object?>>> rows(
  AppDatabase db,
  String sql, [
  List<Object?> args = const [],
]) async => [
  for (final r in await db.customSelect(sql, variables: sqlArgs(args)).get())
    r.data,
];

Future<int> count(AppDatabase db, String sql) async =>
    (await rows(db, sql)).single.values.first! as int;

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('mymovo-migrations-'));
  tearDown(() => dir.deleteSync(recursive: true));

  Future<AppDatabase> booted() async {
    final db = openDatabaseFile(File('${dir.path}/vehico.db'));
    addTearDown(db.close);
    await runLegacyBootSteps(db);
    return db;
  }

  group('boot is idempotent', () {
    test('booting twice produces an identical schema', () async {
      final db = await booted();
      const schema =
          "SELECT type, name, sql FROM sqlite_master WHERE name NOT LIKE 'sqlite_%' ORDER BY type, name";
      final first = await rows(db, schema);
      await runLegacyBootSteps(db);
      expect(await rows(db, schema), first);
      expect(first.length, greaterThan(20));
    });

    test('later boots do not duplicate seeded rows', () async {
      final db = await booted();
      final templates = await count(
        db,
        'SELECT COUNT(*) FROM checklist_templates',
      );
      final items = await count(
        db,
        'SELECT COUNT(*) FROM checklist_template_items',
      );
      await runLegacyBootSteps(db);
      await runLegacyBootSteps(db);
      expect(
        await count(db, 'SELECT COUNT(*) FROM checklist_templates'),
        templates,
      );
      expect(
        await count(db, 'SELECT COUNT(*) FROM checklist_template_items'),
        items,
      );
    });

    test('seeds exactly one default owner, with no PIN', () async {
      final db = await booted();
      await runLegacyBootSteps(db);
      final owners = await rows(
        db,
        "SELECT name, pin FROM users WHERE role = 'owner'",
      );
      expect(owners, [
        {'name': 'Owner', 'pin': null},
      ]);
    });
  });

  group('foreign keys are enforced', () {
    test('PRAGMA foreign_keys is on', () async {
      final db = await booted();
      expect(await count(db, 'PRAGMA foreign_keys'), 1);
    });

    test('deleting a vehicle cascades to its fuel logs and expenses', () async {
      final db = await booted();
      await db.customStatement(
        "INSERT INTO vehicles (make, model) VALUES ('Toyota','Corolla')",
      );
      await db.customStatement(
        'INSERT INTO fuel_logs (vehicle_id, liters, cost) VALUES (1, 10, 35)',
      );
      await db.customStatement(
        "INSERT INTO expenses (vehicle_id, category, amount) VALUES (1, 'Fuel', 35)",
      );
      await db.customStatement('DELETE FROM vehicles WHERE id = 1');
      expect(await count(db, 'SELECT COUNT(*) FROM fuel_logs'), 0);
      expect(await count(db, 'SELECT COUNT(*) FROM expenses'), 0);
    });
  });

  group('boot-time item backfill keeps legitimate zeros', () {
    late AppDatabase db;
    setUp(() async {
      db = await booted();
      await db.customStatement(
        "INSERT INTO vehicles (make, model) VALUES ('A', 'B')",
      );
    });

    Future<int> expense(
      String category,
      double amount,
      List<(String, double)> items, {
      double discount = 0,
    }) async {
      await db.customStatement(
        "INSERT INTO expenses (vehicle_id, date, category, amount, discount) VALUES (1, '2026-01-01', ?, ?, ?)",
        [category, amount, discount],
      );
      final id = await count(db, 'SELECT MAX(id) FROM expenses');
      for (final (c, a) in items) {
        await db.customStatement(
          'INSERT INTO expense_items (expense_id, category, amount) VALUES (?, ?, ?)',
          [id, c, a],
        );
      }
      return id;
    }

    Future<List<double>> amounts(int id) async => [
      for (final r in await rows(
        db,
        'SELECT amount FROM expense_items WHERE expense_id = ? ORDER BY id',
        [id],
      ))
        (r['amount']! as num).toDouble(),
    ];

    test('a blank first item of a split stays zero', () async {
      final id = await expense('Warranty', 100, [
        ('Warranty', 0),
        ('Labour', 100),
      ]);
      await runLegacyBootSteps(db);
      expect(await amounts(id), [0, 100]);
    });

    test('a three-way split with a blank first item keeps its sum', () async {
      final id = await expense('Fee', 90, [
        ('Fee', 0),
        ('Parts', 40),
        ('Labour', 50),
      ]);
      await runLegacyBootSteps(db);
      expect((await amounts(id)).reduce((a, b) => a + b), 90);
    });

    test('the parent amount and discount are never changed', () async {
      final id = await expense('Warranty', 100, [
        ('Warranty', 0),
        ('Labour', 100),
      ], discount: 5);
      await runLegacyBootSteps(db);
      expect(
        await rows(db, 'SELECT amount, discount FROM expenses WHERE id = ?', [
          id,
        ]),
        [
          {'amount': 100.0, 'discount': 5.0},
        ],
      );
    });

    test(
      'a single item awaiting backfill gets the amount, and keeps it',
      () async {
        final id = await expense('Fuel', 80, [('Fuel', 0)]);
        await runLegacyBootSteps(db);
        expect(await amounts(id), [80]);
        await runLegacyBootSteps(db);
        await runLegacyBootSteps(db);
        expect(await amounts(id), [80]);
      },
    );

    test('a healthy split is left alone', () async {
      final id = await expense('Parts', 100, [('Parts', 70), ('Labour', 30)]);
      await runLegacyBootSteps(db);
      expect(await amounts(id), [70, 30]);
    });

    test('items always sum to amount + discount', () async {
      await expense('A', 100, [('A', 0), ('B', 100)]);
      await expense('C', 60, [('C', 0), ('D', 70)], discount: 10);
      await expense('E', 80, [('E', 80)]);
      await runLegacyBootSteps(db);
      for (final r in await rows(
        db,
        'SELECT id, amount, discount FROM expenses',
      )) {
        final sum = (await amounts(r['id']! as int)).reduce((a, b) => a + b);
        expect(
          sum,
          closeTo((r['amount']! as num) + (r['discount']! as num), 1e-6),
        );
      }
    });
  });

  group('driver list migration', () {
    test('list drivers move to drivers, once', () async {
      final db = await booted();
      await db.customStatement(
        "INSERT INTO data_lists (category, name) VALUES ('driver', 'Ahmed')",
      );
      await runLegacyBootSteps(db);
      await runLegacyBootSteps(db);
      expect(
        await count(db, "SELECT COUNT(*) FROM drivers WHERE name = 'Ahmed'"),
        1,
      );
      expect(
        await count(
          db,
          "SELECT COUNT(*) FROM data_lists WHERE category = 'driver'",
        ),
        0,
      );
    });
  });

  test('deleted default checklists are not brought back', () async {
    final db = await booted();
    await db.customStatement('DELETE FROM checklist_templates');
    await runLegacyBootSteps(db);
    expect(await count(db, 'SELECT COUNT(*) FROM checklist_templates'), 0);
  });

  test('fuel_logs has the metadata columns fuel repair needs', () async {
    final db = await booted();
    final names = [
      for (final r in await rows(db, 'PRAGMA table_info(fuel_logs)')) r['name'],
    ];
    expect(names, containsAll(['fill_unit_at_write', 'conversion_version']));
  });
}
