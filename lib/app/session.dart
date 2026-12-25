// Port of legacy-rn/src/context/session.tsx: who is using the app and what
// they may do.
import '../core/services/device_owner_auth.dart';
import '../data/users/app_lock.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/db/database.dart' show AppDatabase;
import '../data/sql.dart';
import '../data/users/users.dart';
import 'providers.dart';

const _lockKey = 'app_lock_enabled';
const _sessionKey = 'session_user_id';

class SessionState {
  const SessionState({
    required this.user,
    required this.lockEnabled,
    required this.personalMode,
    required this.ready,
  });

  /// Legacy `useSession` outside a provider: every capability fails closed.
  static const closed = SessionState(
    user: null,
    lockEnabled: false,
    personalMode: false,
    ready: true,
  );

  final AppUser? user;
  final bool lockEnabled;

  /// No app lock AND no session id at all: the legacy single-user mode, which
  /// must keep owner rights or every install that never used the lock is
  /// locked out. A session that exists but does not resolve (locked, deleted,
  /// deactivated, unknown role) is a failure and never personal mode.
  final bool personalMode;
  final bool ready;

  UserRole? get role => user?.role;
  bool get locked => lockEnabled && user == null;

  bool can(UserAction action) =>
      ready &&
      _canRole(user?.role ?? (personalMode ? UserRole.owner : null), action);

  SessionState copyWith({
    AppUser? Function()? user,
    bool? lockEnabled,
    bool? personalMode,
  }) => SessionState(
    user: user == null ? this.user : user(),
    lockEnabled: lockEnabled ?? this.lockEnabled,
    personalMode: personalMode ?? this.personalMode,
    ready: ready,
  );
}

bool _canRole(UserRole? role, UserAction action) => can(role, action);

Future<String?> _setting(AppDatabase db, String key) async =>
    (await db
            .customSelect(
              'SELECT value FROM app_settings WHERE key = ?',
              variables: sqlArgs([key]),
            )
            .getSingleOrNull())
        ?.read<String?>('value');

Future<void> _putSetting(AppDatabase db, String key, String value) =>
    db.customInsert(
      "INSERT OR REPLACE INTO app_settings (key, value, updated_at) VALUES (?, ?, datetime('now'))",
      variables: sqlArgs([key, value]),
    );

/// `Number(value)` as a positive session id, or null.
int? _sessionId(String? value) {
  final id = num.tryParse((value ?? '').trim());
  return id != null && id.isFinite && id > 0 && id == id.truncate()
      ? id.toInt()
      : null;
}

/// Legacy SessionProvider `load`.
Future<SessionState> loadSession(AppDatabase db) async {
  final enabled = await _setting(db, _lockKey) == '1';
  final id = _sessionId(await _setting(db, _sessionKey));
  final found = !enabled && id != null
      ? await UserRepository(db).byId(id)
      : null;
  return SessionState(
    user: found != null && found.isActive ? found : null,
    lockEnabled: enabled,
    personalMode: !enabled && id == null,
    ready: true,
  );
}

/// The session loaded before the first frame; fails closed if not provided.
final initialSessionProvider = Provider<SessionState>(
  (ref) => SessionState.closed,
);

class SessionController extends Notifier<SessionState> {
  @override
  SessionState build() => ref.watch(initialSessionProvider);

  AppDatabase get _db => ref.read(databaseProvider);

  Future<void> reload() async => state = await loadSession(_db);

  Future<bool> signIn(int userId, String pin) async {
    final found = await UserRepository(_db).byId(userId);
    if (found == null || !found.isActive) return false;
    if (found.pin != null && found.pin != pin) return false;
    await _putSetting(_db, _sessionKey, '$userId');
    state = state.copyWith(user: () => found);
    return true;
  }

  /// Legacy `resetPin`: refreshes the signed-in user when it was theirs.
  Future<PinResetResult> resetPin(
    int userId,
    String pin,
    String confirmation,
    String prompt,
  ) async {
    final result = await resetOwnerPin(
      _db,
      userId,
      pin,
      confirmation,
      prompt,
      ref.read(deviceOwnerAuthProvider).verify,
    );
    if (result == PinResetResult.reset && state.user?.id == userId) {
      final fresh = await UserRepository(_db).byId(userId);
      state = state.copyWith(user: () => fresh);
    }
    return result;
  }

  /// An explicit security action: never falls back to personal mode.
  Future<void> signOut() async {
    await _db.customUpdate(
      'DELETE FROM app_settings WHERE key = ?',
      variables: sqlArgs([_sessionKey]),
    );
    state = state.copyWith(user: () => null, personalMode: false);
  }

  Future<void> setLockEnabled(bool enabled) async {
    await _putSetting(_db, _lockKey, enabled ? '1' : '0');
    state = state.copyWith(lockEnabled: enabled);
    if (!enabled) {
      final id = _sessionId(await _setting(_db, _sessionKey));
      if (id != null) {
        final found = await UserRepository(_db).byId(id);
        // Honour isActive: restoring a disabled account was a second bypass.
        state = state.copyWith(
          user: () => found != null && found.isActive ? found : null,
          personalMode: false,
        );
      } else {
        state = state.copyWith(personalMode: true);
      }
    } else {
      state = state.copyWith(user: () => null, personalMode: false);
    }
  }
}

final sessionProvider = NotifierProvider<SessionController, SessionState>(
  SessionController.new,
);
