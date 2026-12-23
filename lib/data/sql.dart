import 'package:drift/drift.dart' show Variable;

import 'db/database.dart' show AppDatabase;

/// Positional SQL arguments, as the legacy `runAsync(sql, ...args)` calls.
List<Variable> sqlArgs(List<Object?> values) => [
  for (final v in values) Variable(v),
];

/// Legacy `QueryDateBounds`: inclusive local calendar dates (YYYY-MM-DD).
typedef DateBounds = ({String from, String to});

/// Legacy `ITEM_QUERY_BATCH_SIZE`: below SQLite's old 999-variable limit.
const itemQueryBatchSize = 500;

/// Legacy `LogNotFoundError`: the log was deleted while being edited.
class LogNotFoundException implements Exception {
  @override
  String toString() => 'Log no longer exists';
}

/// Legacy `withLogTransaction`. Drift already gives what it hand-built:
/// writes are serialized on one connection with foreign keys on, and a
/// nested call joins the outer transaction (as a savepoint) instead of
/// starting a second BEGIN.
Future<T> withLogTransaction<T>(AppDatabase db, Future<T> Function() work) =>
    db.transaction(work);
