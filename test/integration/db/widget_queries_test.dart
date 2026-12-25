// Port of legacy-rn/test/integration/db/widget-queries.test.ts. Runs the
// Android widgets' own SQL assets (read by WidgetRepository.kt straight from
// vehico.db) against the Flutter app's schema.
import 'dart:io';

import 'package:drift/drift.dart' show Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/db/open_database.dart';

const _assets = 'android/app/src/main/assets';

String _sql(String file) => File('$_assets/$file').readAsStringSync();
String _query(String name) => _sql('vehicle_widget_$name.sql');

void main() {
  late AppDatabase db;
  late int first;
  late int second;

  Future<List<Map<String, Object?>>> all(
    String sql, [
    List<Object?> args = const [],
  ]) async => [
    for (final row
        in await db
            .customSelect(sql, variables: [for (final a in args) Variable(a)])
            .get())
      row.data,
  ];

  Future<int> seedVehicle(String name, int odometer) async {
    await db.customStatement(
      'INSERT INTO vehicles (name, make, model, fuel_type, odometer, '
      "odometer_unit) VALUES (?, 'Make', 'Model', 'Gasoline', ?, 'km')",
      [name, odometer],
    );
    return (await all('SELECT last_insert_rowid() AS id')).single['id']! as int;
  }

  Future<String?> next(int id, int odometer) async {
    final rows = await all(_query('reminder'), [odometer, id, odometer, id]);
    return rows.firstOrNull?['title'] as String?;
  }

  setUp(() async {
    db = openMemoryDatabase();
    first = await seedVehicle('First', 1000);
    second = await seedVehicle('Second', 2000);
  });
  tearDown(() => db.close());

  test('the packaged SQL is legacy\'s plus only the safety-check filter', () {
    const filter =
        '    AND id NOT IN (SELECT reminder_id FROM safety_check_plans '
        'WHERE reminder_id IS NOT NULL)\n';
    for (final file in [
      'vehicle_widget_vehicles.sql',
      'vehicle_widget_reminder.sql',
      'widget_reminders.sql',
    ]) {
      expect(
        _sql(file).replaceFirst(filter, ''),
        File('legacy-rn/native/vehicle-widget/assets/$file').readAsStringSync(),
        reason: file,
      );
    }
  });

  test(
    'safety-check reminders stay off the widget, as on the Reminders tab',
    () async {
      for (final (title, date) in [
        ('Tire pressure check', '2000-01-01'),
        ('Oil top-up', '2099-01-01'),
      ]) {
        await db.customStatement(
          'INSERT INTO reminders(vehicle_id,title,status,due_date) '
          "VALUES (?,?,'pending',?)",
          [first, title, date],
        );
      }
      await db.customStatement(
        'INSERT INTO safety_check_plans (vehicle_id, kind, log_interval, '
        'day_interval, last_checked_at, log_cursor, reminder_id) VALUES '
        "(?, 'tires', 10, 30, '2026-01-01', '', 1)",
        [first],
      );
      expect(await next(first, 1000), 'Oil top-up');
      final rows = await all(_sql('widget_reminders.sql'), [
        1000,
        first,
        1000,
        first,
      ]);
      expect([for (final r in rows) r['title']], ['Oil top-up']);
    },
  );

  test('lists active cars only, retaining each car id and plate for widget '
      'setup', () async {
    await db.customStatement(
      'UPDATE vehicles SET license_plate = ? WHERE id = ?',
      ['ABC-123', first],
    );
    await db.customStatement('UPDATE vehicles SET is_active = 0 WHERE id = ?', [
      second,
    ]);
    final rows = await all(_query('vehicles'));
    expect(rows, hasLength(1));
    expect(rows.single['id'], first);
    expect(rows.single['label'], 'First');
    expect(rows.single['license_plate'], 'ABC-123');
  });

  test('scopes each widget reminder to its own selected car', () async {
    await db.customStatement(
      'INSERT INTO reminders(vehicle_id,title,status,due_date) '
      "VALUES (?,?,'pending','2099-01-01')",
      [first, 'First task'],
    );
    await db.customStatement(
      'INSERT INTO reminders(vehicle_id,title,status,due_date) '
      "VALUES (?,?,'pending','2000-01-01')",
      [second, 'Second task'],
    );
    expect(await next(first, 1000), 'First task');
    expect(await next(second, 2000), 'Second task');
  });

  test('prioritizes overdue tasks and excludes completed reminders', () async {
    for (final (name, status, date) in [
      ('Done', 'done', '1999-01-01'),
      ('Future', 'pending', '2099-01-01'),
      ('Overdue', 'pending', '2000-01-01'),
    ]) {
      await db.customStatement(
        'INSERT INTO reminders(vehicle_id,title,status,due_date) '
        'VALUES (?,?,?,?)',
        [first, name, status, date],
      );
    }
    expect(await next(first, 1000), 'Overdue');
  });

  test('includes recurring service schedules without duplicating their '
      'generated reminders', () async {
    await db.customStatement(
      'INSERT INTO maintenance_schedules(vehicle_id,name,next_due_distance,'
      "distance_interval) VALUES (?, 'Oil service',900,1000)",
      [first],
    );
    await db.customStatement(
      'INSERT INTO reminders(vehicle_id,title,status,description,'
      "due_odometer) VALUES (?, 'Duplicate bridge', 'pending', "
      "'[schedule:1]', 800)",
      [first],
    );
    expect(await next(first, 1000), 'Oil service');
  });

  test('handles empty and deleted vehicle data without choosing a different '
      'car', () async {
    expect(await next(first, 1000), isNull);
    await db.customStatement('DELETE FROM vehicles WHERE id = ?', [first]);
    final list = await all(_query('vehicles'));
    expect([for (final v in list) v['id']], [second]);
    expect(await next(first, 1000), isNull);
  });

  test('bounds the reminders widget list and excludes another car', () async {
    for (var i = 0; i < 5; i++) {
      await db.customStatement(
        'INSERT INTO reminders(vehicle_id,title,status,due_date) '
        "VALUES (?,?,'pending','2099-01-01')",
        [first, 'Task $i'],
      );
    }
    await db.customStatement(
      'INSERT INTO reminders(vehicle_id,title,status,due_date) '
      "VALUES (?,?,'pending','1999-01-01')",
      [second, 'Other car'],
    );
    final rows = await all(_sql('widget_reminders.sql'), [
      1000,
      first,
      1000,
      first,
    ]);
    expect([for (final r in rows) r['title']], ['Task 0', 'Task 1']);
  });
}
