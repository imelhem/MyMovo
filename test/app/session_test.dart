// Ports legacy-rn/test/integration/authz/session.test.tsx.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/app/providers.dart';
import 'package:mymovo/app/session.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/db/open_database.dart';
import 'package:mymovo/data/sql.dart';
import 'package:mymovo/data/users/users.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = openMemoryDatabase());
  tearDown(() => db.close());

  Future<int> seedUser(String role, {String? pin, bool active = true}) =>
      db.customInsert(
        'INSERT INTO users (name, role, pin, is_active) VALUES (?, ?, ?, ?)',
        variables: sqlArgs(['User-$role', role, pin, active ? 1 : 0]),
      );
  Future<void> setSetting(String key, String value) => db.customInsert(
    "INSERT OR REPLACE INTO app_settings (key, value, updated_at) VALUES (?, ?, datetime('now'))",
    variables: sqlArgs([key, value]),
  );
  Future<ProviderContainer> session() async {
    final c = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        initialSessionProvider.overrideWithValue(await loadSession(db)),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  List<UserAction> granted(SessionState s) => [
    for (final a in UserAction.values)
      if (s.can(a)) a,
  ];

  test(
    'a fresh install with no lock and no session keeps full access',
    () async {
      await UserRepository(db).ensureDefaultOwner();
      final s = (await session()).read(sessionProvider);
      expect(s.ready, isTrue);
      expect(s.locked, isFalse);
      expect(granted(s), UserAction.values);
    },
  );

  test('lock enabled with nobody signed in grants nothing', () async {
    await setSetting('app_lock_enabled', '1');
    final s = (await session()).read(sessionProvider);
    expect(s.locked, isTrue);
    expect(granted(s), isEmpty);
  });

  test('a session pointing at a DELETED user grants nothing', () async {
    await setSetting('session_user_id', '99');
    final s = (await session()).read(sessionProvider);
    expect(s.user, isNull);
    expect(granted(s), isEmpty);
  });

  test('a session pointing at a DEACTIVATED user grants nothing', () async {
    final id = await seedUser('driver', pin: '1234', active: false);
    await setSetting('session_user_id', '$id');
    final s = (await session()).read(sessionProvider);
    expect(s.user, isNull);
    expect(granted(s), isEmpty);
  });

  test('a session whose stored role is unknown grants nothing', () async {
    final id = await seedUser('admin');
    await setSetting('session_user_id', '$id');
    expect(granted((await session()).read(sessionProvider)), isEmpty);
  });

  const matrix = {
    'owner': UserAction.values,
    'manager': [
      UserAction.view,
      UserAction.create,
      UserAction.edit,
      UserAction.delete,
    ],
    'driver': [UserAction.view, UserAction.create, UserAction.edit],
    'viewer': [UserAction.view],
  };
  for (final MapEntry(key: role, value: allowed) in matrix.entries) {
    test('authenticated $role uses the real role', () async {
      final id = await seedUser(role, pin: '1234');
      await setSetting('session_user_id', '$id');
      final s = (await session()).read(sessionProvider);
      expect(s.role?.name, role);
      expect(granted(s), allowed);
    });
  }

  test('signing out revokes every permission', () async {
    final id = await seedUser('owner', pin: '1234');
    await setSetting('session_user_id', '$id');
    final c = await session();
    expect(c.read(sessionProvider).can(UserAction.manageUsers), isTrue);
    await c.read(sessionProvider.notifier).signOut();
    final s = c.read(sessionProvider);
    expect(s.user, isNull);
    expect(granted(s), isEmpty);
  });

  test('sign-in checks the PIN and refuses inactive users', () async {
    final id = await seedUser('driver', pin: '1234');
    final off = await seedUser('manager', active: false);
    await setSetting('app_lock_enabled', '1');
    final c = await session();
    final ctl = c.read(sessionProvider.notifier);
    expect(await ctl.signIn(id, '0000'), isFalse);
    expect(await ctl.signIn(off, ''), isFalse);
    expect(await ctl.signIn(id, '1234'), isTrue);
    expect(c.read(sessionProvider).role, UserRole.driver);
  });

  test('outside a loaded session every capability fails closed', () {
    expect(granted(SessionState.closed), isEmpty);
  });
}
