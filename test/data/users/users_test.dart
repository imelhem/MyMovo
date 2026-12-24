// Ports legacy-rn/test/unit/db/users-authz.test.ts.
import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/db/open_database.dart';
import 'package:mymovo/data/users/users.dart';

const expected = {
  UserRole.owner: [...UserAction.values],
  UserRole.manager: [
    UserAction.view,
    UserAction.create,
    UserAction.edit,
    UserAction.delete,
  ],
  UserRole.driver: [UserAction.view, UserAction.create, UserAction.edit],
  UserRole.viewer: [UserAction.view],
};

List<UserAction> granted(UserRole? role) => [
  for (final a in UserAction.values)
    if (can(role, a)) a,
];

void main() {
  group('can() matches the documented matrix', () {
    for (final role in UserRole.values) {
      test(role.name, () => expect(granted(role), expected[role]));
    }
    test('driver cannot delete or manage anything administrative', () {
      expect(can(UserRole.driver, UserAction.delete), isFalse);
      expect(can(UserRole.driver, UserAction.manageUsers), isFalse);
      expect(can(UserRole.driver, UserAction.manageSettings), isFalse);
    });
  });

  test('can() denies every action for a null role', () {
    expect(granted(null), isEmpty);
  });

  group('toUserRole() never promotes an unknown value to owner', () {
    for (final role in UserRole.values) {
      test('passes through ${role.name}', () {
        expect(toUserRole(role.name), role);
      });
    }
    for (final value in [
      'admin',
      'superuser',
      '',
      'OWNER',
      ' owner',
      '0',
      null,
    ]) {
      test('maps "$value" to null', () => expect(toUserRole(value), isNull));
    }
    test('an unknown role yields no privileges at all', () {
      expect(granted(toUserRole('admin')), isEmpty);
    });
  });

  group('escalation inversion', () {
    // Parameters, so neither case folds to a constant.
    UserRole? effective(String stored, {required bool isActive}) =>
        isActive ? toUserRole(stored) : null;
    List<UserAction> grantedFor(AppUser? found) => granted(found?.role);

    test('a deactivated user resolves to no privileges', () {
      expect(granted(effective('driver', isActive: false)), isEmpty);
    });
    test('a missing user resolves to no privileges', () {
      expect(grantedFor(null), isEmpty);
    });
    test('a present user is granted exactly their role', () {
      const viewer = AppUser(
        id: 2,
        name: 'V',
        role: UserRole.viewer,
        pin: null,
        isActive: true,
        createdAt: '',
      );
      expect(grantedFor(viewer), [UserAction.view]);
    });
  });

  group('repository', () {
    late AppDatabase db;
    late UserRepository users;
    setUp(() {
      db = openMemoryDatabase();
      users = UserRepository(db);
    });
    tearDown(() => db.close());

    Future<String> roleOf(String name) async =>
        (await db
                .customSelect("SELECT role FROM users WHERE name = '$name'")
                .getSingle())
            .read<String>('role');

    test('createUser does not persist an unvalidated role as owner', () async {
      await users.create(
        const UserInput(name: 'Mallory', role: 'admin', pin: null),
      );
      expect(await roleOf('Mallory'), 'viewer');
    });

    test('the default owner row is created once and is active', () async {
      await users.ensureDefaultOwner();
      await users.ensureDefaultOwner();
      final all = await users.list();
      expect(all, hasLength(1));
      expect(all.single.role, UserRole.owner);
      expect(all.single.isActive, isTrue);
    });

    test('deleteUser refuses to remove the last owner', () async {
      await users.ensureDefaultOwner();
      await users.delete(1);
      expect(await users.list(), hasLength(1));
    });

    test('updateUser refuses to demote the last owner', () async {
      await users.ensureDefaultOwner();
      await users.update(1, const UserInput(name: 'Owner', role: 'viewer'));
      expect(await roleOf('Owner'), 'owner');
    });

    test(
      'updateUser keeps the PIN when it is omitted and clears a blank one',
      () async {
        final u = (await users.create(
          const UserInput(name: 'D', role: 'driver', pin: ' 1234 '),
        ))!;
        expect(u.pin, '1234');
        expect(
          (await users.update(
            u.id,
            const UserInput(name: '', role: 'driver'),
          ))!.pin,
          '1234',
        );
        final cleared = await users.update(
          u.id,
          const UserInput(name: 'D', role: 'driver', pin: '  '),
        );
        expect(cleared!.pin, isNull);
        expect(cleared.name, 'D');
      },
    );
  });
}
