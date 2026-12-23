// Port of legacy-rn/src/db/expenses.ts.
import 'package:drift/drift.dart' show QueryRow, Variable;

import '../db/database.dart' show AppDatabase;
import '../sql.dart';
import '../vehicles/vehicles.dart';

typedef ExpenseItem = ({String category, num amount});

class Expense {
  const Expense({
    required this.id,
    required this.vehicleId,
    required this.date,
    required this.time,
    required this.title,
    required this.category,
    required this.items,
    required this.description,
    required this.amount,
    required this.discount,
    required this.odometer,
    required this.locationId,
    required this.driverId,
    required this.paymentMethod,
    required this.notes,
    required this.attachments,
    required this.createdAt,
  });

  /// Legacy `mapExpense`: the primary category's item comes first; if it has
  /// no item row, a zero item is put in front.
  factory Expense.fromRow(QueryRow r, List<ExpenseItem> items) {
    final d = r.data;
    final primary = d['category'] as String;
    final key = primary.toLowerCase();
    final match = items.where((i) => i.category.toLowerCase() == key);
    final rest = items.where((i) => i.category.toLowerCase() != key);
    return Expense(
      id: d['id'] as int,
      vehicleId: d['vehicle_id'] as int,
      date: d['date'] as String,
      time: d['time'] as String?,
      title: d['title'] as String?,
      category: primary,
      items: match.isNotEmpty
          ? [match.first, ...rest]
          : [(category: primary, amount: 0), ...items],
      description: d['description'] as String?,
      amount: d['amount'] as num,
      discount: d['discount'] as num? ?? 0,
      odometer: d['odometer'] as num?,
      locationId: d['location_id'] as int?,
      driverId: d['driver_id'] as int?,
      paymentMethod: d['payment_method'] as String?,
      notes: d['notes'] as String?,
      attachments: d['attachments'] as String?,
      createdAt: d['created_at'] as String,
    );
  }

  final int id;
  final int vehicleId;
  final String date;
  final String? time;
  final String? title;
  final String category;

  /// Primary first, then the others in name order.
  final List<ExpenseItem> items;
  final String? description;
  final num amount;
  final num discount;
  final num? odometer;
  final int? locationId;
  final int? driverId;
  final String? paymentMethod;
  final String? notes;
  final String? attachments;
  final String createdAt;

  List<String> get categories => [for (final i in items) i.category];
}

/// Legacy `ExpenseInput`: a full row, used for both create and update.
class ExpenseInput {
  const ExpenseInput({
    required this.vehicleId,
    required this.date,
    required this.category,
    required this.description,
    required this.amount,
    this.time,
    this.title,
    this.categories = const [],
    this.items = const [],
    this.discount,
    this.odometer,
    this.locationId,
    this.driverId,
    this.paymentMethod,
    this.notes,
    this.attachments,
  });

  final int vehicleId;
  final String date;
  final String? time;
  final String? title;
  final String category;
  final List<String> categories;
  final List<ExpenseItem> items;
  final String? description;
  final num amount;
  final num? discount;
  final num? odometer;
  final int? locationId;
  final int? driverId;

  /// On update, null keeps the stored method (legacy `COALESCE`).
  final String? paymentMethod;
  final String? notes;
  final String? attachments;
}

/// Legacy `cleanCategoryName`: trimmed, inner whitespace collapsed.
String cleanCategoryName(String name) =>
    name.trim().replaceAll(RegExp(r'\s+'), ' ');

/// Legacy `normalizeItems`: items, then extra categories, then the primary
/// category; blanks dropped; the first spelling of a name wins
/// (case-insensitive); amounts that aren't positive become 0.
List<ExpenseItem> normalizeExpenseItems(
  String category, {
  List<String> categories = const [],
  List<ExpenseItem> items = const [],
}) {
  final seen = <String>{};
  final out = <ExpenseItem>[];
  void push(String name, num amount) {
    final clean = cleanCategoryName(name);
    if (clean.isEmpty || !seen.add(clean.toLowerCase())) return;
    out.add((
      category: clean,
      amount: amount.isFinite && amount > 0 ? amount : 0,
    ));
  }

  for (final item in items) {
    push(item.category, item.amount);
  }
  for (final name in categories) {
    push(name, 0);
  }
  push(category, 0);
  return out;
}

class ExpenseRepository {
  ExpenseRepository(this._db) : _vehicles = VehicleRepository(_db);
  final AppDatabase _db;
  final VehicleRepository _vehicles;

  /// One vehicle's expenses, or all vehicles' when [vehicleId] is null.
  Future<List<Expense>> list(int? vehicleId, {DateBounds? bounds}) async {
    final rows = await _db.customSelect(
      '''SELECT * FROM expenses
             WHERE (? IS NULL OR vehicle_id = ?) AND (? IS NULL OR date BETWEEN ? AND ?)
             ORDER BY date DESC, id DESC''',
      variables: sqlArgs([
        vehicleId,
        vehicleId,
        bounds?.from,
        bounds?.from,
        bounds?.to,
      ]),
    ).get();
    return _withItems(rows);
  }

  Future<Expense?> byId(int id) async {
    final row = await _db
        .customSelect(
          'SELECT * FROM expenses WHERE id = ?',
          variables: [Variable.withInt(id)],
        )
        .getSingleOrNull();
    if (row == null) return null;
    return (await _withItems([row])).single;
  }

  /// Legacy `getExpensesByCategory`: primary or secondary category, across
  /// all vehicles, optionally from a date on.
  Future<List<Expense>> byCategory(String category, {String? fromDate}) async {
    final from = fromDate == null || fromDate.isEmpty ? null : fromDate;
    final rows = await _db.customSelect(
      '''SELECT DISTINCT e.* FROM expenses e
             LEFT JOIN expense_items ei ON ei.expense_id = e.id
             WHERE (e.category = ? OR ei.category = ?)${from != null ? ' AND e.date >= ?' : ''}
             ORDER BY e.date DESC, e.id DESC''',
      variables: sqlArgs([category, category, ?from]),
    ).get();
    return _withItems(rows);
  }

  Future<Expense> create(ExpenseInput input) =>
      withLogTransaction(_db, () async {
        final items = _items(input);
        final id = await _db.customInsert(
          '''INSERT INTO expenses
               (vehicle_id, date, time, title, category, description, amount, discount, odometer, location_id, driver_id, payment_method, notes, attachments)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)''',
          variables: sqlArgs(_columns(input, items)),
        );
        await _writeItems(id, items);
        await _vehicles.syncOdometer(input.vehicleId);
        return _readBack(id);
      });

  /// Throws [LogNotFoundException] if the expense was deleted meanwhile.
  Future<Expense> update(int id, ExpenseInput input) =>
      withLogTransaction(_db, () async {
        final items = _items(input);
        final changed = await _db.customUpdate(
          '''UPDATE expenses
             SET vehicle_id = ?, date = ?, time = ?, title = ?, category = ?, description = ?, amount = ?, discount = ?, odometer = ?,
                 location_id = ?, driver_id = ?, payment_method = COALESCE(?, payment_method), notes = ?, attachments = ?
             WHERE id = ?''',
          variables: sqlArgs([..._columns(input, items), id]),
        );
        if (changed != 1) throw LogNotFoundException();
        await _writeItems(id, items);
        await _vehicles.syncOdometer(input.vehicleId);
        return _readBack(id);
      });

  /// Legacy `deleteExpense` (items first, then the expense; not transactional
  /// in legacy either).
  Future<void> delete(int id) async {
    final expense = await byId(id);
    await _db.customStatement(
      'DELETE FROM expense_items WHERE expense_id = ?',
      [id],
    );
    await _db.customStatement('DELETE FROM expenses WHERE id = ?', [id]);
    if (expense != null) await _vehicles.syncOdometer(expense.vehicleId);
  }

  List<ExpenseItem> _items(ExpenseInput input) => normalizeExpenseItems(
    input.category,
    categories: input.categories,
    items: input.items,
  );

  List<Object?> _columns(ExpenseInput input, List<ExpenseItem> items) => [
    input.vehicleId,
    input.date,
    input.time,
    input.title,
    items.isNotEmpty ? items.first.category : cleanCategoryName(input.category),
    input.description,
    input.amount,
    input.discount ?? 0,
    input.odometer,
    input.locationId,
    input.driverId,
    input.paymentMethod,
    input.notes,
    input.attachments,
  ];

  Future<void> _writeItems(int expenseId, List<ExpenseItem> items) async {
    await _db.customStatement(
      'DELETE FROM expense_items WHERE expense_id = ?',
      [expenseId],
    );
    for (final item in items) {
      await _db.customStatement(
        'INSERT OR IGNORE INTO expense_items (expense_id, category, amount) VALUES (?, ?, ?)',
        [expenseId, item.category, item.amount],
      );
    }
  }

  /// Legacy `getItemsFor`, batched under the variable limit.
  Future<List<Expense>> _withItems(List<QueryRow> rows) async {
    final ids = [for (final r in rows) r.read<int>('id')];
    final byExpense = <int, List<ExpenseItem>>{};
    for (var offset = 0; offset < ids.length; offset += itemQueryBatchSize) {
      final batch = ids.skip(offset).take(itemQueryBatchSize).toList();
      final items = await _db.customSelect(
        '''SELECT expense_id, category, amount FROM expense_items
               WHERE expense_id IN (${List.filled(batch.length, '?').join(', ')})
               ORDER BY category COLLATE NOCASE ASC''',
        variables: sqlArgs(batch),
      ).get();
      for (final i in items) {
        byExpense.putIfAbsent(i.read<int>('expense_id'), () => []).add((
          category: i.read<String>('category'),
          amount: i.data['amount'] as num? ?? 0,
        ));
      }
    }
    return [
      for (final r in rows)
        Expense.fromRow(r, byExpense[r.read<int>('id')] ?? const []),
    ];
  }

  Future<Expense> _readBack(int id) async {
    final saved = await byId(id);
    if (saved == null) throw StateError('Log could not be read after saving');
    return saved;
  }
}
