// Ports legacy-rn/test/unit/components/backup-actions.test.tsx, plus the
// export paths, against the real engine and an in-memory backup folder.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/core/platform/purchases/provider.dart';
import 'package:mymovo/data/backup/backup.dart';
import 'package:mymovo/data/backup/store.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/db/open_database.dart';
import 'package:mymovo/data/sql.dart';
import 'package:mymovo/features/settings/backup_screen.dart';

import '../../support/fake_backup_store.dart';
import '../../support/fake_store.dart';
import '../../support/pump_app.dart';

late FakeBackupStore files;
const saved = 'saved.mymovo';
final savedUri = FakeBackupStore.uriOf(saved);

Finder text(String s) => find.text(s, findRichText: true);
Finder label(String s) =>
    find.byWidgetPredicate((w) => w is Semantics && w.properties.label == s);

/// A plain backup holding one vehicle, "From backup", from another install.
Future<String> otherInstallBackup(WidgetTester tester) async =>
    (await tester.runAsync(() async {
      final source = openMemoryDatabase();
      try {
        await source.customStatement(
          'INSERT INTO vehicles (name, make, model, fuel_type, odometer, '
          "odometer_unit) VALUES ('From backup', 'Ford', 'Ranger', 'Diesel', "
          "0, 'km')",
        );
        final service = BackupService(
          source,
          FakeBackupStore(),
          appVersion: '2.0.0',
        );
        return jsonEncode(
          await service.serializeBackup(
            await service.buildPayload(),
            encrypt: false,
          ),
        );
      } finally {
        await source.close();
      }
    }))!;

Future<AppDatabase> open(WidgetTester tester, {bool supported = false}) async {
  // Tall enough for the saved list: the round buttons sit below the fold.
  tester.view
    ..physicalSize = const Size(800, 2400)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final db = await pumpMyMovo(
    tester,
    overrides: [
      backupStoreProvider.overrideWithValue(files),
      purchasesSupportedProvider.overrideWithValue(supported),
      storeClientProvider.overrideWithValue(FakeStore()),
    ],
  );
  GoRouter.of(tester.element(find.byType(Scaffold).first)).push('/backup');
  await drainIo(tester);
  return db;
}

Future<int> vehicles(WidgetTester tester, AppDatabase db, String name) async =>
    (await tester.runAsync(
      () => db
          .customSelect(
            'SELECT COUNT(*) AS n FROM vehicles WHERE name = ?',
            variables: sqlArgs([name]),
          )
          .getSingle(),
    ))!.read<int>('n');

Future<void> tapLabel(WidgetTester tester, String s) async {
  await tester.ensureVisible(label(s));
  await tester.pumpAndSettle();
  await tester.tap(label(s));
}

Future<void> tapText(WidgetTester tester, String s) async {
  await tester.tap(text(s).last);
  await drainIo(tester);
}

void main() {
  setUp(() => files = FakeBackupStore());

  for (final mode in ['Merge', 'Replace']) {
    testWidgets('restores a saved file only after both confirmations: $mode', (
      tester,
    ) async {
      await files.write(saved, await otherInstallBackup(tester));
      final db = await open(tester);
      expect(text(saved), findsOneWidget);

      await tester.tap(label('Restore $saved'));
      await drainIo(tester);
      expect(text('Choose how to restore $saved.'), findsOneWidget);
      await tapText(tester, mode);
      expect(text('Confirm restore mode'), findsOneWidget);
      await tapText(tester, 'Continue');
      expect(text('Final confirmation'), findsOneWidget);
      expect(await vehicles(tester, db, 'From backup'), 0);
      await tapText(tester, 'Restore this file');
      expect(
        find.textContaining(RegExp(r'Restore complete: \d+ added')),
        findsOneWidget,
      );
      expect(await vehicles(tester, db, 'From backup'), 1);
      expect(files.picks, 0);
      // The safety backup is listed after the refresh.
      await tapText(tester, 'OK');
      expect(find.textContaining('mymovo-safety-'), findsOneWidget);
    });
  }

  for (final step in ['Confirm restore mode', 'Final confirmation']) {
    testWidgets('cancelling "$step" leaves all data unchanged', (tester) async {
      await files.write(saved, await otherInstallBackup(tester));
      final db = await open(tester);
      await tester.tap(label('Restore $saved'));
      await drainIo(tester);
      await tapText(tester, 'Replace');
      if (step == 'Final confirmation') await tapText(tester, 'Continue');
      expect(text(step), findsOneWidget);
      await tapText(tester, 'Cancel');
      expect(await vehicles(tester, db, 'From backup'), 0);
      expect(files.files.keys, [savedUri]);
    });
  }

  testWidgets('deleting asks first and refreshes the list; cancel keeps it', (
    tester,
  ) async {
    await files.write(saved, await otherInstallBackup(tester));
    await open(tester);

    await tester.tap(label('Delete $saved'));
    await drainIo(tester);
    expect(text('Delete backup file?'), findsOneWidget);
    await tapText(tester, 'Cancel');
    expect(files.deleted, isEmpty);
    expect(text(saved), findsOneWidget);

    await tester.tap(label('Delete $saved'));
    await drainIo(tester);
    await tapText(tester, 'Delete');
    expect(files.deleted, [savedUri]);
    expect(text(saved), findsNothing);
  });

  testWidgets('an encrypted file asks for its password before any '
      'confirmation', (tester) async {
    await files.write(
      saved,
      jsonEncode({
        'formatVersion': 1,
        'appVersion': '1.0.16',
        'createdAt': '2026-01-01T00:00:00.000Z',
        'encrypted': true,
        'algorithm': 'AES-256-GCM',
        'kdf': 'PBKDF2-HMAC-SHA256',
        'iterations': 600000,
        'salt': 'AAAAAAAAAAAAAAAAAAAAAA==',
        'iv': 'AAAAAAAAAAAAAAAA',
        'ciphertext': 'AAAAAAAAAAAAAAAAAAAAAA==',
      }),
    );
    await open(tester);
    await tester.tap(label('Restore $saved'));
    await drainIo(tester);
    expect(text('Password required'), findsOneWidget);
    expect(text('Confirm restore mode'), findsNothing);
    expect(find.textContaining('Choose how to restore'), findsNothing);
  });

  testWidgets('a free user is sent to Pro before restoring or exporting', (
    tester,
  ) async {
    await files.write(saved, await otherInstallBackup(tester));
    await open(tester, supported: true);
    await tester.tap(label('Restore $saved'));
    await drainIo(tester);
    expect(find.byType(BackupScreen, skipOffstage: false), findsOneWidget);
    expect(text('Choose how to restore $saved.'), findsNothing);
    expect(text('Pro, for every vehicle you run.'), findsOneWidget);
  });

  testWidgets('exports a plain backup and lists it', (tester) async {
    await open(tester);
    expect(text('Backups on this device'), findsNWidgets(2));
    await tester.tap(label('Create backup'));
    await drainIo(tester);
    expect(
      find.textContaining(
        RegExp(r'Backup created \(.+\) and saved as mymovo-'),
      ),
      findsOneWidget,
    );
    await tapText(tester, 'OK');
    expect(files.files, hasLength(1));
    final raw = files.files.values.single;
    expect((jsonDecode(raw) as Map)['encrypted'], false);
    expect(find.textContaining(RegExp(r'^mymovo-.*\.mymovo$')), findsOneWidget);
  });

  testWidgets('an encrypted export needs a password first', (tester) async {
    await open(tester);
    await tester.tap(text('Encrypted'));
    await tester.pump();
    await tester.tap(label('Create backup'));
    await tester.pump();
    expect(text('Enter a password to encrypt the backup.'), findsOneWidget);
    expect(files.files, isEmpty);
  });

  testWidgets('share hands the file over, or says it cannot', (tester) async {
    await files.write(saved, await otherInstallBackup(tester));
    await open(tester);
    await tester.tap(label('Share backup'));
    await drainIo(tester);
    expect(files.shared, [savedUri]);

    files.shareable = false;
    await tester.tap(label('Share backup'));
    await drainIo(tester);
    expect(
      text(
        'Sharing is not available on this device. The backup is in the '
        "app's backup folder.",
      ),
      findsOneWidget,
    );
  });

  testWidgets('a cancelled pick does nothing', (tester) async {
    await open(tester);
    await tester.tap(label('Choose a file'));
    await drainIo(tester);
    expect(files.picks, 1);
    expect(find.byType(AlertDialog), findsNothing);
  });

  test('formatBackupBytes', () {
    expect(formatBackupBytes(100), '100 B');
    expect(formatBackupBytes(2048), '2.0 KB');
    expect(formatBackupBytes(5 * 1024 * 1024), '5.00 MB');
  });
}
