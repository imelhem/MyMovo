// Port of legacy-rn/src/db/logSave.ts.
import 'db/database.dart' show AppDatabase;
import 'sql.dart';

class LogPermissionDenied implements Exception {
  @override
  String toString() => 'Log permission denied';
}

/// Rechecks the session's permission before, inside and after the write, as
/// another save may have run (and the role changed) in between.
Future<T> saveAuthorizedLog<T>(
  AppDatabase db,
  bool Function() authorize,
  Future<T> Function() work,
) async {
  if (!authorize()) throw LogPermissionDenied();
  return withLogTransaction(db, () async {
    if (!authorize()) throw LogPermissionDenied();
    final result = await work();
    if (!authorize()) throw LogPermissionDenied();
    return result;
  });
}
