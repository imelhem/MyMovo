// Port of legacy-rn/src/db/users.ts: the local role model.
import '../db/database.dart' show AppDatabase;
import '../sql.dart';

enum UserRole { owner, manager, driver, viewer }

enum UserAction { view, create, edit, delete, manageUsers, manageSettings }

/// Owner can do everything; manager runs day-to-day operations without
/// touching users/settings; driver records work; viewer is read-only.
const _permissions = <UserRole, Set<UserAction>>{
  UserRole.owner: {...UserAction.values},
  UserRole.manager: {
    UserAction.view,
    UserAction.create,
    UserAction.edit,
    UserAction.delete,
  },
  UserRole.driver: {UserAction.view, UserAction.create, UserAction.edit},
  UserRole.viewer: {UserAction.view},
};

/// Fails CLOSED: an absent or unrecognised role grants nothing. (Legacy once
/// returned true for a null role, which gave every locked, deactivated or
/// deleted session full owner rights.)
bool can(UserRole? role, UserAction action) =>
    role != null && (_permissions[role]?.contains(action) ?? false);

/// Unknown role values resolve to null (no privileges), never to owner.
UserRole? toUserRole(String? value) => switch (value) {
  'owner' => UserRole.owner,
  'manager' => UserRole.manager,
  'driver' => UserRole.driver,
  'viewer' => UserRole.viewer,
  _ => null,
};

/// Least-privilege role used when an incoming value cannot be parsed.
const _safeRole = UserRole.viewer;

class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.role,
    required this.pin,
    required this.isActive,
    required this.createdAt,
  });

  factory AppUser.fromRow(Map<String, Object?> d) => AppUser(
    id: d['id']! as int,
    name: d['name']! as String,
    role: toUserRole(d['role'] as String?),
    pin: d['pin'] as String?,
    isActive: d['is_active'] == 1,
    createdAt: d['created_at'] as String? ?? '',
  );

  final int id;
  final String name;

  /// Null when the stored role was unrecognised. Callers MUST NOT substitute
  /// a privileged default.
  final UserRole? role;
  final String? pin;
  final bool isActive;
  final String createdAt;
}

const _keep = Object();

class UserInput {
  const UserInput({
    required this.name,
    required this.role,
    this.pin = _keep,
    this.isActive,
  });

  final String name;

  /// A raw string, as legacy accepted any value from the caller.
  final String role;

  /// `String?`, or omitted to keep the current PIN on update (legacy
  /// `undefined`).
  final Object? pin;
  final bool? isActive;
}

String? _cleanPin(Object? pin) {
  final text = (pin as String?)?.trim();
  return text == null || text.isEmpty ? null : text;
}

class UserRepository {
  UserRepository(this._db);
  final AppDatabase _db;

  Future<List<AppUser>> list() async => [
    for (final r
        in await _db.customSelect('SELECT * FROM users ORDER BY id ASC').get())
      AppUser.fromRow(r.data),
  ];

  Future<AppUser?> byId(int id) async {
    final row = await _db
        .customSelect(
          'SELECT * FROM users WHERE id = ?',
          variables: sqlArgs([id]),
        )
        .getSingleOrNull();
    return row == null ? null : AppUser.fromRow(row.data);
  }

  Future<AppUser?> create(UserInput input) async {
    final name = input.name.trim();
    if (name.isEmpty) return null;
    final id = await _db.customInsert(
      'INSERT INTO users (name, role, pin, is_active) VALUES (?, ?, ?, ?)',
      variables: sqlArgs([
        name,
        // Normalise on write: an unrecognised role never reaches the column.
        (toUserRole(input.role) ?? _safeRole).name,
        identical(input.pin, _keep) ? null : _cleanPin(input.pin),
        input.isActive == false ? 0 : 1,
      ]),
    );
    return byId(id);
  }

  Future<int> _otherOwners(int id) async =>
      (await _db
              .customSelect(
                "SELECT COUNT(*) AS c FROM users WHERE role = 'owner' AND id != ?",
                variables: sqlArgs([id]),
              )
              .getSingle())
          .read<int>('c');

  Future<AppUser?> update(int id, UserInput input) async {
    final current = await byId(id);
    if (current == null) return null;
    final nextRole = toUserRole(input.role) ?? _safeRole;
    // Last-owner protection: demoting the only owner would leave none, and
    // ensureDefaultOwner only seeds an empty table.
    if (nextRole != UserRole.owner &&
        current.role == UserRole.owner &&
        await _otherOwners(id) == 0) {
      return current;
    }
    await _db.customUpdate(
      'UPDATE users SET name = ?, role = ?, pin = ?, is_active = ? WHERE id = ?',
      variables: sqlArgs([
        input.name.trim().isEmpty ? current.name : input.name.trim(),
        nextRole.name,
        identical(input.pin, _keep) ? current.pin : _cleanPin(input.pin),
        input.isActive == false ? 0 : 1,
        id,
      ]),
    );
    return byId(id);
  }

  Future<void> delete(int id) async {
    if (await _otherOwners(id) == 0) {
      if ((await byId(id))?.role == UserRole.owner) return;
    }
    await _db.customUpdate(
      'UPDATE vehicles SET driver_id = NULL WHERE driver_id = ?',
      variables: sqlArgs([id]),
    );
    await _db.customUpdate(
      'DELETE FROM users WHERE id = ?',
      variables: sqlArgs([id]),
    );
  }

  /// Legacy `ensureDefaultOwner`, run on every launch.
  Future<void> ensureDefaultOwner() async {
    final count =
        (await _db.customSelect('SELECT COUNT(*) AS c FROM users').getSingle())
            .read<int>('c');
    if (count > 0) return;
    await _db.customStatement(
      "INSERT INTO users (name, role, pin, is_active) VALUES ('Owner', 'owner', NULL, 1)",
    );
  }
}
