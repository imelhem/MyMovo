import 'package:drift/drift.dart';

/// Brings an existing database up to the schema in `schema.drift` without
/// touching its rows.
///
/// This replaces the legacy app's boot-time `migrateTableColumns` calls
/// (legacy-rn/src/db/database.ts): every legacy install that skipped
/// releases may lack tables, columns or indexes. It:
/// - creates missing tables,
/// - adds missing columns that are nullable or have a default (SQLite can't
///   add any other kind; those would be a bug in a migration step),
/// - creates missing indexes.
///
/// It never drops or alters what exists. Legacy data backfills (expense and
/// maintenance item rows, list-based drivers) are separate and tracked in
/// docs/migration/TRACKER.md.
Future<void> repairSchema(GeneratedDatabase db, Migrator m) async {
  final existing = await _sqliteMaster(db);
  for (final entity in db.allSchemaEntities) {
    switch (entity) {
      case final TableInfo<Table, Object?> table:
        if (!existing.contains(table.actualTableName)) {
          await m.createTable(table);
          continue;
        }
        final columns = await _columnNames(db, table.actualTableName);
        for (final column in table.$columns) {
          if (columns.contains(column.name)) continue;
          if (!column.$nullable && !_hasDefault(column)) {
            throw StateError(
              'Cannot add NOT NULL column without default: '
              '${table.actualTableName}.${column.name}',
            );
          }
          await m.addColumn(table, column);
        }
      case final Index index:
        if (!existing.contains(index.entityName)) await m.createIndex(index);
      default:
        break;
    }
  }
}

/// Tables from `schema.drift` keep their constraints as raw SQL in
/// `$customConstraints` rather than in `defaultValue`.
bool _hasDefault(GeneratedColumn column) =>
    column.defaultValue != null ||
    (column.$customConstraints?.toUpperCase().contains('DEFAULT') ?? false);

Future<Set<String>> _sqliteMaster(GeneratedDatabase db) async {
  final rows = await db
      .customSelect(
        "SELECT name FROM sqlite_master WHERE type IN ('table', 'index')",
      )
      .get();
  return {for (final r in rows) r.read<String>('name')};
}

Future<Set<String>> _columnNames(GeneratedDatabase db, String table) async {
  final rows = await db.customSelect('PRAGMA table_info("$table")').get();
  return {for (final r in rows) r.read<String>('name')};
}
