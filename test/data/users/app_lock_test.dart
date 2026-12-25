// Ports legacy-rn/test/integration/authz/pin-reset.test.ts.
import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/core/services/device_owner_auth.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/db/open_database.dart';
import 'package:mymovo/data/users/app_lock.dart';
import 'package:mymovo/data/users/users.dart';

void main() {
  late AppDatabase db;
  late int owner;
  late List<String> prompts;
  late Future<DeviceOwnerAuthResult> Function() verify;

  Future<PinResetResult> reset(int id, String pin, String confirmation) =>
      resetOwnerPin(db, id, pin, confirmation, 'Verify', (prompt) {
        prompts.add(prompt);
        return verify();
      });

  Future<String?> pin() async =>
      (await db
              .customSelect('SELECT pin FROM users WHERE id = $owner')
              .getSingle())
          .read<String?>('pin');

  setUp(() async {
    db = openMemoryDatabase();
    await UserRepository(db).ensureDefaultOwner();
    owner =
        (await db
                .customSelect("SELECT id FROM users WHERE role = 'owner'")
                .getSingle())
            .read<int>('id');
    await db.customStatement("UPDATE users SET pin = '1234' WHERE id = $owner");
    await db.customStatement(
      'INSERT OR REPLACE INTO app_settings (key, value) '
      "VALUES ('app_lock_enabled', '1')",
    );
    await db.customStatement(
      "INSERT INTO vehicles (make, model) VALUES ('Toyota', 'Corolla')",
    );
    prompts = [];
    verify = () async => DeviceOwnerAuthResult.verified;
  });
  tearDown(() => db.close());

  test('requires OS verification and preserves lock state and data', () async {
    await db.customStatement(
      'INSERT INTO expenses (vehicle_id, date, category, amount) '
      "VALUES (1, '2026-10-31', 'Tax', 42)",
    );
    expect(await reset(owner, '5678', '5678'), PinResetResult.reset);
    expect(prompts, ['Verify']);
    expect(await pin(), '5678');
    final lock = await db
        .customSelect(
          "SELECT value FROM app_settings WHERE key = 'app_lock_enabled'",
        )
        .getSingle();
    expect(lock.read<String>('value'), '1');
    final amount = await db
        .customSelect('SELECT amount FROM expenses')
        .getSingle();
    expect(amount.read<double>('amount'), 42);
    final vehicles = await db
        .customSelect('SELECT COUNT(*) AS c FROM vehicles')
        .getSingle();
    expect(vehicles.read<int>('c'), 1);
    await UserRepository(db).ensureDefaultOwner();
    expect(await pin(), '5678');
  });

  for (final (result, expected) in [
    (DeviceOwnerAuthResult.cancelled, PinResetResult.cancelled),
    (DeviceOwnerAuthResult.unavailable, PinResetResult.unavailable),
  ]) {
    test(
      'does not change the PIN when verification is ${result.name}',
      () async {
        verify = () async => result;
        expect(await reset(owner, '5678', '5678'), expected);
        expect(await pin(), '1234');
      },
    );
  }

  for (final value in ['', '12', 'abcd', '1234567890123']) {
    test('rejects invalid PIN "$value" before authentication', () async {
      expect(await reset(owner, value, value), PinResetResult.invalidPin);
      expect(prompts, isEmpty);
      expect(await pin(), '1234');
    });
  }

  test('requires matching confirmation', () async {
    expect(await reset(owner, '5678', '5679'), PinResetResult.pinMismatch);
    expect(prompts, isEmpty);
  });

  for (final role in ['driver', 'manager', 'viewer']) {
    test('does not recover a $role profile', () async {
      final id = await db.customInsert(
        "INSERT INTO users (name, role, pin) VALUES ('Other', '$role', '1234')",
      );
      expect(await reset(id, '5678', '5678'), PinResetResult.notOwner);
      expect(prompts, isEmpty);
    });
  }

  test('rejects inactive and missing owners', () async {
    await db.customStatement(
      'UPDATE users SET is_active = 0 WHERE id = $owner',
    );
    expect(await reset(owner, '5678', '5678'), PinResetResult.notOwner);
    expect(await reset(9999, '5678', '5678'), PinResetResult.notOwner);
    expect(prompts, isEmpty);
  });

  test('rechecks authorization after the OS prompt', () async {
    verify = () async {
      await db.customStatement(
        'UPDATE users SET is_active = 0 WHERE id = $owner',
      );
      return DeviceOwnerAuthResult.verified;
    };
    expect(await reset(owner, '5678', '5678'), PinResetResult.notOwner);
    expect(await pin(), '1234');
  });

  test('propagates write failure without changing the PIN', () async {
    await db.customStatement(
      'CREATE TRIGGER reject_pin BEFORE UPDATE OF pin ON users '
      "BEGIN SELECT RAISE(ABORT, 'write failed'); END",
    );
    await expectLater(
      reset(owner, '5678', '5678'),
      throwsA(predicate((e) => '$e'.contains('write failed'))),
    );
    expect(await pin(), '1234');
  });
}
