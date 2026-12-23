// Port of legacy-rn/src/db/checklists.ts.
import 'package:drift/drift.dart' show QueryRow, Variable;

import '../db/database.dart' show AppDatabase;
import '../logs/line_items.dart';
import '../sql.dart';

typedef ChecklistTemplate = ({
  int id,
  String name,
  int itemCount,
  String createdAt,
});
typedef ChecklistTemplateItem = ({
  int id,
  int templateId,
  String label,
  int position,
});
typedef ChecklistRunItem = ({int id, String label, bool checked, int position});

class ChecklistRun {
  const ChecklistRun({
    required this.id,
    required this.vehicleId,
    required this.templateId,
    required this.templateName,
    required this.date,
    required this.time,
    required this.notes,
    required this.attachments,
    required this.items,
    required this.createdAt,
  });

  factory ChecklistRun.fromRow(QueryRow r, List<ChecklistRunItem> items) {
    final d = r.data;
    return ChecklistRun(
      id: d['id'] as int,
      vehicleId: d['vehicle_id'] as int,
      templateId: d['template_id'] as int?,
      templateName: d['template_name'] as String?,
      date: d['date'] as String,
      time: d['time'] as String?,
      notes: d['notes'] as String?,
      attachments: d['attachments'] as String?,
      items: items,
      createdAt: d['created_at'] as String,
    );
  }

  final int id;
  final int vehicleId;
  final int? templateId;
  final String? templateName;
  final String date;
  final String? time;
  final String? notes;
  final String? attachments;
  final List<ChecklistRunItem> items;
  final String createdAt;

  /// Legacy `isChecklistComplete`: at least one item, all checked.
  bool get isComplete => items.isNotEmpty && items.every((i) => i.checked);

  /// The run with one item toggled (the dashboard's optimistic update).
  ChecklistRun withItemChecked(int itemId, bool checked) => ChecklistRun(
    id: id,
    vehicleId: vehicleId,
    templateId: templateId,
    templateName: templateName,
    date: date,
    time: time,
    notes: notes,
    attachments: attachments,
    items: [
      for (final i in items)
        i.id == itemId
            ? (id: i.id, label: i.label, checked: checked, position: i.position)
            : i,
    ],
    createdAt: createdAt,
  );
}

class ChecklistRunInput {
  const ChecklistRunInput({
    required this.vehicleId,
    required this.date,
    required this.items,
    this.templateId,
    this.time,
    this.notes,
    this.attachments,
  });

  final int vehicleId;
  final int? templateId;
  final String date;
  final String? time;
  final String? notes;
  final String? attachments;
  final List<({String label, bool checked})> items;
}

class ChecklistRepository {
  ChecklistRepository(this._db);
  final AppDatabase _db;

  Future<List<ChecklistTemplate>> templates() async {
    final rows = await _db.customSelect(
      '''SELECT t.id, t.name, COUNT(i.id) AS item_count, t.created_at
             FROM checklist_templates t
             LEFT JOIN checklist_template_items i ON i.template_id = t.id
             GROUP BY t.id
             ORDER BY t.name COLLATE NOCASE ASC''',
    ).get();
    return [
      for (final r in rows)
        (
          id: r.read<int>('id'),
          name: r.read<String>('name'),
          itemCount: r.read<int>('item_count'),
          createdAt: r.read<String>('created_at'),
        ),
    ];
  }

  Future<List<ChecklistTemplateItem>> templateItems(int templateId) async {
    final rows = await _db
        .customSelect(
          '''SELECT * FROM checklist_template_items
             WHERE template_id = ?
             ORDER BY position ASC, id ASC''',
          variables: [Variable.withInt(templateId)],
        )
        .get();
    return [
      for (final r in rows)
        (
          id: r.read<int>('id'),
          templateId: r.read<int>('template_id'),
          label: r.read<String>('label'),
          position: r.read<int>('position'),
        ),
    ];
  }

  /// Null for a blank name (legacy).
  Future<int?> createTemplate(String name) async {
    final clean = cleanItemName(name);
    if (clean.isEmpty) return null;
    return _db.customInsert(
      'INSERT INTO checklist_templates (name) VALUES (?)',
      variables: sqlArgs([clean]),
    );
  }

  Future<void> renameTemplate(int id, String name) async {
    final clean = cleanItemName(name);
    if (clean.isEmpty) return;
    await _db.customStatement(
      'UPDATE checklist_templates SET name = ? WHERE id = ?',
      [clean, id],
    );
  }

  Future<void> deleteTemplate(int id) async {
    await _db.customStatement(
      'DELETE FROM checklist_template_items WHERE template_id = ?',
      [id],
    );
    await _db.customStatement('DELETE FROM checklist_templates WHERE id = ?', [
      id,
    ]);
  }

  /// Appended after the current last position.
  Future<void> addTemplateItem(int templateId, String label) async {
    final clean = cleanItemName(label);
    if (clean.isEmpty) return;
    final row = await _db
        .customSelect(
          'SELECT MAX(position) AS m FROM checklist_template_items WHERE template_id = ?',
          variables: [Variable.withInt(templateId)],
        )
        .getSingle();
    await _db.customStatement(
      'INSERT INTO checklist_template_items (template_id, label, position) VALUES (?, ?, ?)',
      [templateId, clean, (row.data['m'] as int? ?? 0) + 1],
    );
  }

  Future<void> deleteTemplateItem(int id) => _db.customStatement(
    'DELETE FROM checklist_template_items WHERE id = ?',
    [id],
  );

  static const _runSelect =
      '''SELECT r.*, t.name AS template_name FROM checklist_runs r
         LEFT JOIN checklist_templates t ON t.id = r.template_id''';

  Future<List<ChecklistRun>> runs(int vehicleId) async {
    final rows = await _db
        .customSelect(
          '$_runSelect WHERE r.vehicle_id = ? ORDER BY r.date DESC, r.id DESC',
          variables: [Variable.withInt(vehicleId)],
        )
        .get();
    return _withItems(rows);
  }

  Future<ChecklistRun?> runById(int id) async {
    final row = await _db
        .customSelect(
          '$_runSelect WHERE r.id = ?',
          variables: [Variable.withInt(id)],
        )
        .getSingleOrNull();
    if (row == null) return null;
    return (await _withItems([row])).single;
  }

  /// Blank labels are skipped; positions count only the kept items.
  Future<ChecklistRun?> createRun(ChecklistRunInput input) async {
    final id = await _db.customInsert(
      '''INSERT INTO checklist_runs (vehicle_id, template_id, date, time, notes, attachments)
         VALUES (?, ?, ?, ?, ?, ?)''',
      variables: sqlArgs([
        input.vehicleId,
        input.templateId,
        input.date,
        input.time,
        input.notes,
        input.attachments,
      ]),
    );
    var position = 0;
    for (final item in input.items) {
      final label = cleanItemName(item.label);
      if (label.isEmpty) continue;
      position += 1;
      await _db.customStatement(
        'INSERT INTO checklist_run_items (run_id, label, checked, position) VALUES (?, ?, ?, ?)',
        [id, label, item.checked ? 1 : 0, position],
      );
    }
    return runById(id);
  }

  Future<void> deleteRun(int id) async {
    await _db.customStatement(
      'DELETE FROM checklist_run_items WHERE run_id = ?',
      [id],
    );
    await _db.customStatement('DELETE FROM checklist_runs WHERE id = ?', [id]);
  }

  Future<void> setRunItemChecked(int itemId, bool checked) =>
      _db.customStatement(
        'UPDATE checklist_run_items SET checked = ? WHERE id = ?',
        [checked ? 1 : 0, itemId],
      );

  Future<List<ChecklistRun>> _withItems(List<QueryRow> rows) async {
    final ids = [for (final r in rows) r.read<int>('id')];
    final byRun = <int, List<ChecklistRunItem>>{};
    // Batched, unlike legacy, which put every id in one IN list.
    for (var offset = 0; offset < ids.length; offset += itemQueryBatchSize) {
      final batch = ids.skip(offset).take(itemQueryBatchSize).toList();
      final items = await _db.customSelect(
        '''SELECT id, run_id, label, checked, position FROM checklist_run_items
               WHERE run_id IN (${List.filled(batch.length, '?').join(', ')})
               ORDER BY position ASC, id ASC''',
        variables: sqlArgs(batch),
      ).get();
      for (final i in items) {
        byRun.putIfAbsent(i.read<int>('run_id'), () => []).add((
          id: i.read<int>('id'),
          label: i.read<String>('label'),
          checked: i.data['checked'] == 1,
          position: i.read<int>('position'),
        ));
      }
    }
    return [
      for (final r in rows)
        ChecklistRun.fromRow(r, byRun[r.read<int>('id')] ?? const []),
    ];
  }
}
