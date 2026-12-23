// Port of legacy-rn/src/db/drivers.ts.
import 'package:drift/drift.dart' show QueryRow, Variable;

import '../db/database.dart' show AppDatabase;
import '../sql.dart';

class Driver {
  const Driver({
    required this.id,
    required this.name,
    required this.phone,
    required this.email,
    required this.licenseNumber,
    required this.licenseClass,
    required this.licenseExpiry,
    required this.notes,
    required this.isActive,
    required this.createdAt,
  });

  factory Driver.fromRow(QueryRow r) {
    final d = r.data;
    return Driver(
      id: d['id'] as int,
      name: d['name'] as String,
      phone: d['phone'] as String?,
      email: d['email'] as String?,
      licenseNumber: d['license_number'] as String?,
      licenseClass: d['license_class'] as String?,
      licenseExpiry: d['license_expiry'] as String?,
      notes: d['notes'] as String?,
      isActive: d['is_active'] == 1,
      createdAt: d['created_at'] as String,
    );
  }

  final int id;
  final String name;
  final String? phone;
  final String? email;
  final String? licenseNumber;
  final String? licenseClass;
  final String? licenseExpiry;
  final String? notes;
  final bool isActive;
  final String createdAt;
}

class DriverInput {
  const DriverInput({
    required this.name,
    this.phone,
    this.email,
    this.licenseNumber,
    this.licenseClass,
    this.licenseExpiry,
    this.notes,
    this.isActive = true,
  });

  final String name;
  final String? phone;
  final String? email;
  final String? licenseNumber;
  final String? licenseClass;
  final String? licenseExpiry;
  final String? notes;
  final bool isActive;

  List<Object?> get _details => [
    _clean(phone),
    _clean(email),
    _clean(licenseNumber),
    _clean(licenseClass),
    _clean(licenseExpiry),
    _clean(notes),
    isActive ? 1 : 0,
  ];
}

typedef DriverUsage = ({
  int routes,
  int expenses,
  int services,
  int readings,
  int incomes,
  int vehicles,
});

class DriverRepository {
  DriverRepository(this._db);
  final AppDatabase _db;

  Future<List<Driver>> all() async {
    final rows = await _db
        .customSelect('SELECT * FROM drivers ORDER BY name COLLATE NOCASE ASC')
        .get();
    return rows.map(Driver.fromRow).toList();
  }

  Future<Driver?> byId(int id) async {
    final row = await _db
        .customSelect(
          'SELECT * FROM drivers WHERE id = ?',
          variables: [Variable.withInt(id)],
        )
        .getSingleOrNull();
    return row == null ? null : Driver.fromRow(row);
  }

  /// Null for a blank name; an existing driver with the same name
  /// (case-insensitive) is returned instead of creating a duplicate.
  Future<Driver?> create(DriverInput input) async {
    final name = _clean(input.name);
    if (name == null) return null;
    final existing = await _db
        .customSelect(
          'SELECT id FROM drivers WHERE name = ? COLLATE NOCASE',
          variables: sqlArgs([name]),
        )
        .getSingleOrNull();
    if (existing != null) return byId(existing.read<int>('id'));
    final id = await _db.customInsert(
      '''INSERT INTO drivers
           (name, phone, email, license_number, license_class, license_expiry, notes, is_active)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?)''',
      variables: sqlArgs([name, ...input._details]),
    );
    return byId(id);
  }

  /// A blank name keeps the current one (legacy).
  Future<Driver?> update(int id, DriverInput input) async {
    final current = await byId(id);
    if (current == null) return null;
    await _db.customUpdate(
      '''UPDATE drivers
         SET name = ?, phone = ?, email = ?, license_number = ?, license_class = ?,
             license_expiry = ?, notes = ?, is_active = ?, updated_at = datetime('now')
         WHERE id = ?''',
      variables: sqlArgs([
        _clean(input.name) ?? current.name,
        ...input._details,
        id,
      ]),
    );
    return byId(id);
  }

  /// Legacy `getDriverUsage`: records referencing the driver, per table.
  Future<DriverUsage> usage(int id) async {
    Future<int> count(String table) async =>
        (await _db
                .customSelect(
                  'SELECT COUNT(*) AS c FROM $table WHERE driver_id = ?',
                  variables: [Variable.withInt(id)],
                )
                .getSingle())
            .read<int>('c');
    return (
      routes: await count('routes'),
      expenses: await count('expenses'),
      services: await count('maintenance_records'),
      readings: await count('readings'),
      incomes: await count('incomes'),
      vehicles: await count('vehicle_drivers'),
    );
  }

  /// Legacy `getDriverUsageCounts`: total references per driver id.
  Future<Map<int, int>> usageCounts() async {
    final rows = await _db.customSelect(
      '''SELECT driver_id, COUNT(*) AS c FROM (
               SELECT driver_id FROM routes WHERE driver_id IS NOT NULL
               UNION ALL
               SELECT driver_id FROM expenses WHERE driver_id IS NOT NULL
               UNION ALL
               SELECT driver_id FROM maintenance_records WHERE driver_id IS NOT NULL
               UNION ALL
               SELECT driver_id FROM incomes WHERE driver_id IS NOT NULL
               UNION ALL
               SELECT driver_id FROM readings WHERE driver_id IS NOT NULL
               UNION ALL
               SELECT driver_id FROM vehicle_drivers
             ) GROUP BY driver_id''',
    ).get();
    return {
      for (final r in rows)
        if (r.data['driver_id'] case final int id) id: r.read<int>('c'),
    };
  }

  /// Legacy `deleteDriver`: detaches the driver from every record, keeping
  /// `Driver: <name>` in each log's notes, then deletes it. Incomes are
  /// detached too (legacy does include them here).
  Future<void> delete(int id) => _db.transaction(() async {
    final driver = await byId(id);
    if (driver == null) return;
    final note = 'Driver: ${driver.name}';
    for (final table in const [
      'routes',
      'expenses',
      'maintenance_records',
      'readings',
      'incomes',
    ]) {
      await _db.customStatement(
        '''UPDATE $table SET notes = CASE WHEN notes IS NULL OR TRIM(notes) = ''
             THEN ? ELSE notes || char(10) || ? END, driver_id = NULL WHERE driver_id = ?''',
        [note, note, id],
      );
    }
    await _db.customStatement(
      'UPDATE vehicles SET driver_id = NULL WHERE driver_id = ?',
      [id],
    );
    await _db.customStatement(
      'DELETE FROM vehicle_drivers WHERE driver_id = ?',
      [id],
    );
    await _db.customStatement('DELETE FROM drivers WHERE id = ?', [id]);
  });

  /// Legacy `ensureDriversSeededFromLists`: moves drivers stored as
  /// `data_lists` rows into `drivers`, keeping their ids when free so stored
  /// `driver_id`s still resolve.
  Future<void> seedFromLists() async {
    final legacy = await _db
        .customSelect(
          "SELECT id, name FROM data_lists WHERE category = 'driver' ORDER BY id ASC",
        )
        .get();
    for (final row in legacy) {
      final name = row.read<String>('name').trim();
      if (name.isEmpty) continue;
      final existing = await _db
          .customSelect(
            'SELECT id FROM drivers WHERE name = ? COLLATE NOCASE',
            variables: sqlArgs([name]),
          )
          .getSingleOrNull();
      if (existing != null) continue;
      final oldId = row.read<int>('id');
      if (await byId(oldId) != null) {
        await _db.customStatement('INSERT INTO drivers (name) VALUES (?)', [
          name,
        ]);
        continue;
      }
      await _db.customStatement(
        'INSERT INTO drivers (id, name) VALUES (?, ?)',
        [oldId, name],
      );
    }
    await _db.customStatement(
      "DELETE FROM data_lists WHERE category = 'driver'",
    );
  }
}

/// Days before expiry at which a licence starts counting as a reminder.
const licenseReminderDays = 60;

enum LicenseStatus { none, expired, soon, valid }

/// Legacy `licenseStatus` (dates are local YYYY-MM-DD).
LicenseStatus licenseStatus(
  String? expiry,
  String today, {
  int soonWithinDays = 30,
}) {
  if (expiry == null || expiry.trim().isEmpty) return LicenseStatus.none;
  if (expiry.compareTo(today) < 0) return LicenseStatus.expired;
  final due = _localDate(expiry);
  final t = _localDate(today);
  final limit = t == null
      ? null
      : DateTime(t.year, t.month, t.day + soonWithinDays);
  // Legacy compares Date objects; an unparseable date makes both sides NaN
  // and the comparison false, so it reads as valid.
  if (due == null || limit == null) return LicenseStatus.valid;
  return !due.isAfter(limit) ? LicenseStatus.soon : LicenseStatus.valid;
}

typedef LicenseReminder = ({Driver driver, LicenseStatus status, int daysLeft});

/// Legacy `licenseReminders`: expired or due-soon licences, soonest first.
List<LicenseReminder> licenseReminders(
  List<Driver> drivers,
  String today, {
  int withinDays = licenseReminderDays,
}) {
  final todayDate = _localDate(today);
  final out = <LicenseReminder>[];
  for (final driver in drivers) {
    final expiry = driver.licenseExpiry?.trim();
    if (expiry == null || expiry.isEmpty) continue;
    final status = licenseStatus(expiry, today, soonWithinDays: withinDays);
    if (status != LicenseStatus.expired && status != LicenseStatus.soon) {
      continue;
    }
    final due = _localDate(expiry);
    final days = due == null || todayDate == null
        ? 0
        : (due.difference(todayDate).inMilliseconds / 86400000).round();
    out.add((driver: driver, status: status, daysLeft: days));
  }
  // Stable, as JS sort.
  final indexed = out.indexed.toList()
    ..sort((a, b) {
      final c = a.$2.daysLeft.compareTo(b.$2.daysLeft);
      return c != 0 ? c : a.$1.compareTo(b.$1);
    });
  return [for (final e in indexed) e.$2];
}

/// `new Date('YYYY-MM-DDT00:00:00')`: local midnight.
DateTime? _localDate(String iso) {
  final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(iso);
  if (m == null) return null;
  return DateTime(
    int.parse(m.group(1)!),
    int.parse(m.group(2)!),
    int.parse(m.group(3)!),
  );
}

String? _clean(String? value) {
  final t = value?.trim() ?? '';
  return t.isEmpty ? null : t;
}
