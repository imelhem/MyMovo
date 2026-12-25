// Ports legacy-rn/test/integration/backup/restore.test.ts and
// delete-file.test.ts: real SQLite (in memory) and real files (a temp dir).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/backup/backup.dart';
import 'package:mymovo/data/backup/store.dart';
import 'package:mymovo/data/backup/tables.dart';
import 'package:mymovo/data/backup/types.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/db/open_database.dart';
import 'package:mymovo/data/sql.dart';

import '../../support/fake_media.dart';

const password = 'correct horse battery staple';
const vehicleName = 'Test Car';
const appVersion = '2.0.0';
const slow = Timeout(Duration(minutes: 3));

Matcher throwsCode(String code) =>
    throwsA(isA<BackupException>().having((e) => e.code, 'code', code));

Future<int> seedVehicle(AppDatabase db, {String name = vehicleName, int? id}) =>
    db.customInsert(
      'INSERT INTO vehicles (${id == null ? '' : 'id, '}name, make, model, '
      "fuel_type, odometer, odometer_unit) VALUES (${id == null ? '' : '$id, '}"
      "?, 'Toyota', 'Corolla', 'Gasoline', 0, 'km')",
      variables: sqlArgs([name]),
    );

void main() {
  late AppDatabase db;
  late Directory root;
  late BackupService service;

  BackupService serviceFor(AppDatabase target) => BackupService(
    target,
    FileBackupStore(() async => root, FakeMedia()),
    appVersion: appVersion,
  );

  setUp(() async {
    db = openMemoryDatabase();
    await db.customSelect('SELECT 1').get();
    root = await Directory.systemTemp.createTemp('mymovo_backup');
    service = serviceFor(db);
  });

  tearDown(() async {
    await db.close();
    await root.delete(recursive: true);
  });

  Future<int> count(String table) async =>
      (await db.customSelect('SELECT COUNT(*) AS n FROM $table').getSingle())
          .read<int>('n');

  Future<T?> first<T>(String sql, String column) async =>
      (await db.customSelect(sql).getSingleOrNull())?.data[column] as T?;

  /// One fuel expense on the shared test vehicle.
  Future<int> expenseVehicle(num amount, [AppDatabase? target]) async {
    final t = target ?? db;
    final existing = await t
        .customSelect(
          'SELECT id FROM vehicles WHERE name = ?',
          variables: sqlArgs([vehicleName]),
        )
        .getSingleOrNull();
    final v = existing?.read<int>('id') ?? await seedVehicle(t);
    await t.customStatement(
      'INSERT INTO expenses (vehicle_id, date, category, amount, discount) '
      "VALUES ($v, '2026-09-30', 'Fuel', $amount, 0)",
    );
    return v;
  }

  /// A payload exported from a SEPARATE database, as from another install.
  Future<JsonMap> payloadFrom([
    Future<void> Function(AppDatabase)? seed,
  ]) async {
    final source = openMemoryDatabase();
    try {
      await seed?.call(source);
      return await serviceFor(source).buildPayload();
    } finally {
      await source.close();
    }
  }

  Future<void> sourceWithExpense(AppDatabase source) async {
    await expenseVehicle(10, source);
  }

  JsonMap tablesOf(JsonMap payload) => payload['tables'] as JsonMap;
  List rowsOf(JsonMap payload, String table) =>
      tablesOf(payload)[table] as List;

  /// Through JSON and back, as a file would carry it.
  JsonMap roundTrip(JsonMap payload) =>
      jsonDecode(jsonEncode(payload)) as JsonMap;

  group('buildPayload', () {
    test('includes every manifest table and excludes scan_jobs', () async {
      final payload = await service.buildPayload();
      expect(
        tablesOf(payload).keys.toList()..sort(),
        backupTables.map((t) => t.name).toList()..sort(),
      );
      expect(tablesOf(payload).containsKey('scan_jobs'), isFalse);
    });

    test('every manifest column exists in the schema', () async {
      for (final spec in backupTables) {
        final cols =
            (await db.customSelect('PRAGMA table_info(${spec.name})').get())
                .map((r) => r.read<String>('name'))
                .toSet();
        expect(cols, containsAll(spec.columns), reason: spec.name);
      }
    });

    test('captures rows', () async {
      final v = await expenseVehicle(12.5);
      final payload = await service.buildPayload();
      final expenses = rowsOf(payload, 'expenses');
      expect(expenses, hasLength(1));
      expect(expenses.first['amount'], 12.5);
      expect(expenses.first['vehicle_id'], v);
      expect(rowsOf(payload, 'fuel_logs'), isEmpty);
    });

    test('reads app_settings without assuming an id column', () async {
      await db.customStatement(
        'INSERT OR REPLACE INTO app_settings (key, value, updated_at) '
        "VALUES ('unit_system', 'imperial', datetime('now'))",
      );
      final rows = rowsOf(await service.buildPayload(), 'app_settings');
      final mine = rows.firstWhere((r) => r['key'] == 'unit_system');
      expect(mine['value'], 'imperial');
      for (final row in rows) {
        expect((row as Map).containsKey('id'), isFalse);
        expect(row['key'], isA<String>());
      }
    });
  });

  group('serializeBackup / parseBackupFile', () {
    test('writes a plaintext envelope with no crypto fields', () async {
      final file = await service.serializeBackup(
        await service.buildPayload(),
        encrypt: false,
      );
      expect(file['formatVersion'], backupFormatVersion);
      expect(file['encrypted'], false);
      expect(file['appVersion'], appVersion);
      expect(file.containsKey('payload'), isTrue);
      expect(file.containsKey('ciphertext'), isFalse);
      expect(
        RegExp(r'^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d\.\d{3}Z$')
            .hasMatch(file['createdAt'] as String),
        isTrue,
      );
    });

    test('encrypts, keeps metadata clear, round-trips, rejects a wrong '
        'password and asks for a missing one', () async {
      await expenseVehicle(99.5);
      final file = await service.serializeBackup(
        await service.buildPayload(),
        encrypt: true,
        password: password,
      );
      expect(file['encrypted'], true);
      expect(file['algorithm'], cipherAlgorithm);
      expect(file['kdf'], kdfAlgorithm);
      expect(file['iterations'], pbkdf2Iterations);
      expect(file.containsKey('createdAt'), isTrue);
      expect(file.containsKey('payload'), isFalse);
      final raw = jsonEncode(file);
      expect(raw.contains('"tables"'), isFalse);

      final parsed = await parseBackupFile(raw, password);
      expect(rowsOf(parsed, 'expenses').single['amount'], 99.5);

      await expectLater(
        parseBackupFile(raw, 'not it'),
        throwsCode('decrypt_failed'),
      );
      await expectLater(parseBackupFile(raw), throwsCode('password_required'));
    }, timeout: slow);

    test('rejects a newer format version and malformed JSON', () async {
      final file = await service.serializeBackup(
        await service.buildPayload(),
        encrypt: false,
      );
      await expectLater(
        parseBackupFile(
          jsonEncode({...file, 'formatVersion': backupFormatVersion + 1}),
        ),
        throwsCode('unsupported_version'),
      );
      await expectLater(
        parseBackupFile('{not json'),
        throwsCode('corrupt_file'),
      );
    });

    test('rejects a non-integer format version', () async {
      for (final bad in [1.5, -1, null]) {
        final raw = jsonEncode({
          'formatVersion': bad,
          'createdAt': '2026-01-01T00:00:00.000Z',
          'encrypted': false,
          'payload': {
            'schema': {},
            'tables': {},
            'attachments': {'files': []},
          },
        });
        await expectLater(parseBackupFile(raw), throwsCode('corrupt_file'));
      }
    });

    test(
      'migrates a v0 payload whose tables sit at the payload root',
      () async {
        await expenseVehicle(12);
        final withRows = await service.buildPayload();
        final v0 = jsonEncode({
          'formatVersion': 0,
          'appVersion': '0.0.1',
          'createdAt': '2026-01-01T00:00:00.000Z',
          'encrypted': false,
          'payload': withRows['tables'],
        });
        final parsed = await parseBackupFile(v0);
        expect(rowsOf(parsed, 'expenses'), hasLength(1));
        expect(validatePayload(parsed).ok, isTrue);
      },
    );
  });

  group('validatePayload', () {
    test('accepts a freshly built payload', () async {
      expect(validatePayload(await service.buildPayload()).ok, isTrue);
    });

    test('rejects a payload missing a required table', () async {
      final payload = await service.buildPayload();
      tablesOf(payload).remove('fuel_logs');
      final result = validatePayload(payload);
      expect(result.ok, isFalse);
      expect(result.errors.any((e) => e.code == 'missing_table'), isTrue);
    });

    test(
      'rejects a row that points at a parent absent from the backup',
      () async {
        final payload = await service.buildPayload();
        tablesOf(payload)['expenses'] = [
          {
            'id': 1,
            'vehicle_id': 999,
            'date': '2026-09-30',
            'category': 'Fuel',
            'amount': 10,
            'discount': 0,
          },
        ];
        final result = validatePayload(payload);
        expect(result.ok, isFalse);
        expect(
          result.errors.any((e) => e.code == 'dangling_reference'),
          isTrue,
        );
      },
    );

    test('warns but does not fail on a missing soft reference', () async {
      final v = await expenseVehicle(10);
      final payload = await service.buildPayload();
      tablesOf(payload)['expenses'] = [
        {
          'id': 1,
          'vehicle_id': v,
          'date': '2026-09-30',
          'category': 'Fuel',
          'amount': 10,
          'discount': 0,
          'driver_id': 4242,
        },
      ];
      final result = validatePayload(payload);
      expect(result.ok, isTrue);
      expect(
        result.warnings.any((w) => w.code == 'dangling_soft_reference'),
        isTrue,
      );
    });
  });

  group('applyRestore: replace', () {
    test('reinstalls the file and discards local-only rows', () async {
      await expenseVehicle(10);
      final filePayload = roundTrip(await service.buildPayload());
      await expenseVehicle(777);
      expect(await count('expenses'), 2);

      final outcome = await applyRestore(db, filePayload, RestoreMode.replace);

      expect(outcome.inserted['expenses'], 1);
      expect(await count('expenses'), 1);
      expect(await first<double>('SELECT amount FROM expenses', 'amount'), 10);
    });

    test('preserves ids so cross-table references stay valid', () async {
      final v = await expenseVehicle(10);
      final filePayload = roundTrip(await service.buildPayload());
      await applyRestore(db, filePayload, RestoreMode.replace);
      expect(
        await first<int>('SELECT vehicle_id FROM expenses', 'vehicle_id'),
        v,
      );
    });

    test('refuses an invalid payload and writes nothing', () async {
      await expenseVehicle(10);
      final payload = await service.buildPayload();
      tablesOf(payload).remove('vehicles');
      await expectLater(
        applyRestore(db, payload, RestoreMode.replace),
        throwsCode('validation_failed'),
      );
      expect(await count('expenses'), 1);
    });
  });

  group('applyRestore: merge', () {
    test('never overwrites an existing row', () async {
      final payload = await payloadFrom(sourceWithExpense);
      await expenseVehicle(10);
      await db.customStatement("UPDATE expenses SET notes = 'local edit'");

      final outcome = await applyRestore(db, payload, RestoreMode.merge);

      expect(outcome.skipped['expenses'], 1);
      expect(outcome.inserted['expenses'], 0);
      expect(
        await first<String>('SELECT notes FROM expenses', 'notes'),
        'local edit',
      );
    });

    test('inserts file rows that are new locally', () async {
      final payload = await payloadFrom(sourceWithExpense);
      final outcome = await applyRestore(db, payload, RestoreMode.merge);
      expect(outcome.inserted['vehicles'], 1);
      expect(outcome.inserted['expenses'], 1);
      expect(await count('vehicles'), 1);
      expect(await count('expenses'), 1);
    });

    test('remaps children onto the pre-existing parent id', () async {
      final payload = await payloadFrom(sourceWithExpense);
      expect(rowsOf(payload, 'vehicles').single['id'], 1);
      expect(rowsOf(payload, 'expenses').single['vehicle_id'], 1);

      await seedVehicle(db, id: 500);
      await db.customStatement(
        'INSERT INTO expenses (id, vehicle_id, date, category, amount, '
        "discount) VALUES (900, 500, '2026-09-30', 'Fuel', 10, 0)",
      );

      final outcome = await applyRestore(db, payload, RestoreMode.merge);

      expect(outcome.skipped['vehicles'], 1);
      expect(outcome.skipped['expenses'], 1);
      expect(outcome.inserted['vehicles'], 0);
      expect(outcome.inserted['expenses'], 0);
      expect(await count('vehicles'), 1);
      expect(
        await first<int>(
          'SELECT vehicle_id FROM expenses WHERE id = 900',
          'vehicle_id',
        ),
        500,
      );
    });

    test(
      'inserts a child under a fresh parent id when the parent is new',
      () async {
        final payload = await payloadFrom(sourceWithExpense);
        await seedVehicle(db, name: 'Unrelated Car', id: 1);

        final outcome = await applyRestore(db, payload, RestoreMode.merge);

        expect(outcome.inserted['vehicles'], 1);
        expect(outcome.inserted['expenses'], 1);
        final vehicleId = await first<int>(
          'SELECT vehicle_id FROM expenses',
          'vehicle_id',
        );
        expect(vehicleId, isNot(1));
        expect(
          await first<String>(
            'SELECT name FROM vehicles WHERE id = $vehicleId',
            'name',
          ),
          vehicleName,
        );
      },
    );

    test(
      'a new child of a duplicate parent lands on the existing parent',
      () async {
        final payload = await payloadFrom(sourceWithExpense);
        await seedVehicle(db, id: 500);

        final outcome = await applyRestore(db, payload, RestoreMode.merge);

        expect(outcome.skipped['vehicles'], 1);
        expect(outcome.inserted['expenses'], 1);
        expect(
          await first<int>('SELECT vehicle_id FROM expenses', 'vehicle_id'),
          500,
        );
        expect(await count('vehicles'), 1);
      },
    );

    test('merges a table that has no id column, never overwriting', () async {
      await db.customStatement(
        'INSERT OR REPLACE INTO app_settings (key, value, updated_at) '
        "VALUES ('theme', 'light', datetime('now'))",
      );
      final payload = roundTrip(await service.buildPayload());
      tablesOf(payload)['app_settings'] = [
        ...rowsOf(payload, 'app_settings'),
        {'key': 'theme', 'value': 'dark', 'updated_at': '2026-09-30 00:00:00'},
        {'key': 'locale', 'value': 'es', 'updated_at': '2026-09-30 00:00:00'},
      ];

      final outcome = await applyRestore(db, payload, RestoreMode.merge);

      expect(outcome.inserted['app_settings'], 1);
      expect(outcome.skipped['app_settings'], greaterThanOrEqualTo(1));
      expect(
        await first<String>(
          "SELECT value FROM app_settings WHERE key = 'locale'",
          'value',
        ),
        'es',
      );
      expect(
        await first<String>(
          "SELECT value FROM app_settings WHERE key = 'theme'",
          'value',
        ),
        'light',
      );
    });
  });

  group('exportBackup / restoreBackup', () {
    test('writes a .mymovo file that list() can see', () async {
      final result = await service.exportBackup(encrypt: false);
      expect(result.stored.uri, endsWith('.mymovo'));
      expect(result.stored.name, startsWith('mymovo-'));
      expect(result.stored.sizeBytes, greaterThan(0));
      final listed = await service.store.list();
      expect(listed.map((b) => b.uri), contains(result.stored.uri));
    });

    test('round-trips through a real file in replace mode, with a safety '
        'backup', () async {
      await expenseVehicle(42.25);
      final uri = (await service.exportBackup(encrypt: false)).stored.uri;
      await db.customStatement('DELETE FROM expenses');
      final before = (await service.store.list()).length;

      final outcome = await service.restoreBackup(
        uri,
        mode: RestoreMode.replace,
      );

      expect(outcome.mode, RestoreMode.replace);
      expect(await count('expenses'), 1);
      expect(
        await first<double>('SELECT amount FROM expenses', 'amount'),
        42.25,
      );
      expect((await service.store.list()).length, before + 1);
      // The safety file is a valid backup of the state before the restore.
      final safety = await parseBackupFile(
        await File(outcome.safetyBackupUri!).readAsString(),
      );
      expect(rowsOf(safety, 'expenses'), isEmpty);
    });

    test('creates a safety backup for merge too', () async {
      await expenseVehicle(11);
      final uri = (await service.exportBackup(encrypt: false)).stored.uri;
      final before = (await service.store.list()).length;
      final outcome = await service.restoreBackup(uri, mode: RestoreMode.merge);
      expect((await service.store.list()).length, before + 1);
      final safety = await parseBackupFile(
        await File(outcome.safetyBackupUri!).readAsString(),
      );
      expect(rowsOf(safety, 'expenses'), hasLength(1));
    });

    test('restores an encrypted file end to end; a wrong password changes '
        'nothing', () async {
      await expenseVehicle(33.5);
      final uri = (await service.exportBackup(
        encrypt: true,
        password: password,
      )).stored.uri;
      await db.customStatement('DELETE FROM expenses');

      await expectLater(
        service.restoreBackup(uri, mode: RestoreMode.replace, password: 'x'),
        throwsCode('decrypt_failed'),
      );
      expect(await count('expenses'), 0);

      await service.restoreBackup(
        uri,
        mode: RestoreMode.replace,
        password: password,
      );
      expect(
        await first<double>('SELECT amount FROM expenses', 'amount'),
        33.5,
      );
    }, timeout: slow);

    test('reports a missing file', () async {
      await expectLater(
        service.restoreBackup(
          '/nope/missing.mymovo',
          mode: RestoreMode.replace,
        ),
        throwsCode('file_missing'),
      );
    });

    test('deletes only the selected backup file', () async {
      await seedVehicle(db);
      final a = await service.exportBackup(
        encrypt: false,
        fileName: 'delete-this',
      );
      final b = await service.exportBackup(
        encrypt: false,
        fileName: 'keep-this',
      );
      final kept = await service.store.read(b.stored.uri);
      await service.store.delete(a.stored.uri);
      final uris = (await service.store.list()).map((f) => f.uri);
      expect(uris, isNot(contains(a.stored.uri)));
      expect(uris, contains(b.stored.uri));
      expect(await service.store.read(b.stored.uri), kept);
      expect(await count('vehicles'), 1);
    });
  });

  group('inspectBackup', () {
    test('identifies a plaintext backup and reports its metadata', () async {
      final result = await service.exportBackup(encrypt: false);
      final info = await service.inspectBackup(result.stored.uri);
      expect(info.encrypted, isFalse);
      expect(info.formatVersion, backupFormatVersion);
      expect(info.appVersion, appVersion);
      expect(DateTime.tryParse(info.createdAt), isNotNull);
      expect(info.sizeBytes, result.stored.sizeBytes);
    });

    test(
      'rejects a corrupt file, a future format and a missing file',
      () async {
        final broken = await service.store.write('broken.mymovo', '{not json');
        await expectLater(
          service.inspectBackup(broken.uri),
          throwsCode('corrupt_file'),
        );
        final raw =
            jsonEncode(
              await service.serializeBackup(
                await service.buildPayload(),
                encrypt: false,
              ),
            ).replaceFirst(
              '"formatVersion":$backupFormatVersion',
              '"formatVersion":${backupFormatVersion + 1}',
            );
        final future = await service.store.write('future.mymovo', raw);
        await expectLater(
          service.inspectBackup(future.uri),
          throwsCode('unsupported_version'),
        );
        await expectLater(
          service.inspectBackup('/nope/missing.mymovo'),
          throwsCode('file_missing'),
        );
      },
    );
  });

  group('optional tables (insurance, schedules)', () {
    Future<void> seedInsuranceAndSchedule(int vehicle) async {
      await db.customStatement(
        'INSERT INTO insurance_policies (vehicle_id, provider, policy_number, '
        "premium, start_date, status) VALUES ($vehicle, 'Acme Insurance', "
        "'POL-1', 450, '2026-01-01', 'active')",
      );
      await db.customStatement(
        'INSERT INTO maintenance_schedules (vehicle_id, name, category, '
        "distance_interval, status) VALUES ($vehicle, 'Oil Change', 'Engine', "
        "10000, 'normal')",
      );
    }

    test('exports and restores both tables through a real file', () async {
      final v = await seedVehicle(db);
      await seedInsuranceAndSchedule(v);
      final uri = (await service.exportBackup(encrypt: false)).stored.uri;
      await db.customStatement('DELETE FROM insurance_policies');
      await db.customStatement('DELETE FROM maintenance_schedules');

      await service.restoreBackup(uri, mode: RestoreMode.replace);

      expect(await count('insurance_policies'), 1);
      expect(await count('maintenance_schedules'), 1);
      expect(
        await first<int>(
          'SELECT vehicle_id FROM insurance_policies',
          'vehicle_id',
        ),
        v,
      );
    });

    test('accepts a file from before these tables, with warnings', () async {
      final v = await seedVehicle(db);
      await seedInsuranceAndSchedule(v);
      final payload = await service.buildPayload();
      tablesOf(payload)
        ..remove('insurance_policies')
        ..remove('maintenance_schedules');
      final result = validatePayload(payload);
      expect(result.ok, isTrue);
      final tables = result.warnings
          .where((w) => w.code == 'missing_optional_table')
          .map((w) => w.table);
      expect(
        tables,
        containsAll(['insurance_policies', 'maintenance_schedules']),
      );

      // Replace then leaves them empty.
      final outcome = await applyRestore(db, payload, RestoreMode.replace);
      expect(await count('insurance_policies'), 0);
      expect(await count('maintenance_schedules'), 0);
      expect(
        outcome.warnings.any((w) => w.code == 'missing_optional_table'),
        isTrue,
      );
    });

    test('rejects an insurance row whose vehicle is absent', () async {
      await seedVehicle(db);
      final payload = await service.buildPayload();
      tablesOf(payload)['insurance_policies'] = [
        {
          'id': 1,
          'vehicle_id': 999,
          'provider': 'Acme',
          'start_date': '2026-01-01',
        },
      ];
      final result = validatePayload(payload);
      expect(
        result.errors.any(
          (e) =>
              e.code == 'dangling_reference' && e.table == 'insurance_policies',
        ),
        isTrue,
      );
    });

    test('merges without overwriting an existing policy or schedule', () async {
      final v = await seedVehicle(db);
      await seedInsuranceAndSchedule(v);
      final payload = roundTrip(await service.buildPayload());
      final policies = rowsOf(payload, 'insurance_policies');
      policies[0] = {...policies[0] as Map, 'premium': 999};
      final schedules = rowsOf(payload, 'maintenance_schedules');
      schedules.add({
        ...schedules[0] as Map,
        'id': 77,
        'name': 'Brake Pads',
        'category': 'Brakes',
        'distance_interval': 30000,
      });

      final outcome = await applyRestore(db, payload, RestoreMode.merge);

      expect(
        await first<double>(
          'SELECT premium FROM insurance_policies',
          'premium',
        ),
        450,
      );
      expect(await count('maintenance_schedules'), 2);
      expect(outcome.skipped['insurance_policies'], 1);
      expect(outcome.inserted['maintenance_schedules'], 1);
    });
  });
}
