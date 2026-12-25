// Port of legacy-rn/test/unit/db/log-transaction-native.test.ts. Legacy
// opened a second expo-sqlite connection and ran PRAGMA / BEGIN IMMEDIATE /
// COMMIT by hand; drift gives the same guarantees on its one connection.
// What the legacy test pinned, as behaviour: foreign keys are on inside the
// transaction, a nested call joins the outer scope, and a failed writer
// rolls back.
import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/db/open_database.dart';
import 'package:mymovo/data/sql.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = openMemoryDatabase());
  tearDown(() => db.close());

  Future<int> vehicles() async =>
      (await db.customSelect('SELECT COUNT(*) AS n FROM vehicles').getSingle())
          .read<int>('n');

  test('foreign keys are on, and a nested call reuses the scope', () async {
    final value = await withLogTransaction(db, () async {
      final fk = await db.customSelect('PRAGMA foreign_keys').getSingle();
      expect(fk.data.values.single, 1);
      return withLogTransaction(db, () async {
        await db.customStatement(
          "INSERT INTO vehicles (make, model) VALUES ('A', 'B')",
        );
        return 42;
      });
    });
    expect(value, 42);
    expect(await vehicles(), 1);
  });

  test('a writer failure rolls everything back', () async {
    await expectLater(
      withLogTransaction(db, () async {
        await db.customStatement(
          "INSERT INTO vehicles (make, model) VALUES ('A', 'B')",
        );
        throw StateError('disk full');
      }),
      throwsA(isA<StateError>()),
    );
    expect(await vehicles(), 0);
  });

  test('a failed nested write undoes the outer one too', () async {
    await expectLater(
      withLogTransaction(db, () async {
        await db.customStatement(
          "INSERT INTO vehicles (make, model) VALUES ('A', 'B')",
        );
        await withLogTransaction(db, () async {
          await db.customStatement(
            'INSERT INTO fuel_logs (vehicle_id, date, liters, cost) VALUES (999, ?, 1, 1)',
            ['2026-01-01'],
          );
        });
      }),
      throwsA(anything),
    );
    expect(await vehicles(), 0);
  });
}
