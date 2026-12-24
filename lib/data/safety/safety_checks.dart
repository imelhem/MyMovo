// Port of legacy-rn/src/db/safetyChecks.ts: recurring safety checks that
// come due after N new log records or D days, each backed by one reminder.
import 'dart:convert';

import 'package:drift/drift.dart' show Variable;

import '../../core/dates.dart';
import '../db/database.dart' show AppDatabase;
import '../patch.dart';
import '../reminders/reminders.dart';
import '../sql.dart';
import '../vehicles/vehicles.dart';

typedef SafetyRule = ({
  String kind,
  int logs,
  int days,
  String title,
  String category,
  String description,
});

/// Legacy `SAFETY_CHECKS`. Titles and descriptions are stored untranslated
/// in the reminder rows, as legacy.
const safetyChecks = <SafetyRule>[
  (
    kind: 'adblue',
    logs: 3,
    days: 30,
    title: 'AdBlue level check',
    category: 'AdBlue',
    description: 'Check the AdBlue/DEF level or remaining range on the dashboard. Follow the vehicle manual and refill when indicated. Respond promptly to low-level warnings.',
  ),
  (
    kind: 'tires',
    logs: 3,
    days: 30,
    title: 'Tire pressure check',
    category: 'Tires',
    description: 'Check cold tire pressure, including the spare, using the door-placard pressure. Inspect for visible damage. Check before long trips too.',
  ),
  (
    kind: 'washer',
    logs: 3,
    days: 30,
    title: 'Windshield washer fluid check',
    category: 'Fluids',
    description: 'Check the washer reservoir and spray operation. Refill with suitable windshield washer fluid for the climate.',
  ),
  (
    kind: 'brakes',
    logs: 10,
    days: 180,
    title: 'Brake pad inspection',
    category: 'Brakes',
    description: 'Suggested inspection prompt, not a replacement interval. Follow your vehicle maintenance manual. Arrange an earlier inspection if braking performance changes or a brake warning appears.',
  ),
];

const _logTables = [
  'fuel_logs',
  'expenses',
  'maintenance_records',
  'readings',
  'routes',
  'incomes',
  'checklist_runs',
];

typedef SafetyCursor = Map<String, int>;

class SafetyCheckPlan {
  const SafetyCheckPlan({
    required this.id,
    required this.vehicleId,
    required this.kind,
    required this.logInterval,
    required this.dayInterval,
    required this.lastCheckedAt,
    required this.cursor,
    required this.reminderId,
    required this.enabled,
    required this.logsSinceCheck,
    required this.due,
    required this.dueDate,
  });

  final int id;
  final int vehicleId;
  final String kind;
  final int logInterval;
  final int dayInterval;
  final String lastCheckedAt;
  final SafetyCursor cursor;
  final int? reminderId;
  final bool enabled;
  final int logsSinceCheck;
  final bool due;
  final String dueDate;
}

/// Legacy `safetyDueDate`: local noon plus whole days.
String safetyDueDate(String from, int days) {
  final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(from);
  if (m == null) return 'NaN-NaN-NaN';
  return isoDate(
    DateTime(
      int.parse(m.group(1)!),
      int.parse(m.group(2)!),
      int.parse(m.group(3)!) + days,
      12,
    ),
  );
}

/// JS `Number(v) || 0` for a JSON value.
int _jsNumberOr0(Object? v) {
  num? n = switch (v) {
    final num x => x,
    final bool b => b ? 1 : 0,
    final String s => s.trim().isEmpty ? 0 : num.tryParse(s.trim()),
    final List<Object?> l when l.isEmpty => 0,
    final List<Object?> l when l.length == 1 => _jsNumberOr0(
      l.single is List || l.single is Map ? null : '${l.single ?? ''}',
    ),
    _ => null,
  };
  if (n == null || n.isNaN) return 0;
  return n.toInt();
}

class SafetyCheckRepository {
  SafetyCheckRepository(this._db, {Now? now}) : _now = now ?? DateTime.now;
  final AppDatabase _db;
  final Now _now;

  /// One sync per database and vehicle at a time (legacy `pendingSyncs`).
  static final _pending = Expando<Map<int, Future<List<SafetyCheckPlan>>>>();

  ReminderRepository get _reminders => ReminderRepository(_db, now: _now);

  Future<Map<String, List<int>>> _logIds(int vehicleId) async => {
    for (final table in _logTables)
      table: [
        for (final r
            in await _db
                .customSelect(
                  'SELECT id FROM $table WHERE vehicle_id = ?',
                  variables: [Variable.withInt(vehicleId)],
                )
                .get())
          r.read<int>('id'),
      ],
  };

  SafetyCursor _cursorFrom(Map<String, List<int>> ids) => {
    for (final t in _logTables) t: ids[t]!.fold(0, (m, id) => id > m ? id : m),
  };

  Future<List<SafetyCheckPlan>> sync(int vehicleId, {String? today}) {
    final pending = _pending[_db] ??= {};
    final running = pending[vehicleId];
    if (running != null) return running;
    final task = _sync(vehicleId, today ?? todayIso(_now())).whenComplete(() {
      // A block body: an arrow would return the removed task, and
      // whenComplete would then wait on the task it belongs to.
      pending.remove(vehicleId);
    });
    pending[vehicleId] = task;
    return task;
  }

  Future<List<SafetyCheckPlan>> _sync(int vehicleId, String today) async {
    final vehicle = await VehicleRepository(_db).byId(vehicleId);
    final adblue =
        vehicle != null && vehicle.hasAdblue && isDieselFuel(vehicle.fuelType);
    if (!adblue) {
      final old = await _db
          .customSelect(
            "SELECT * FROM safety_check_plans WHERE vehicle_id = ? AND kind = 'adblue'",
            variables: [Variable.withInt(vehicleId)],
          )
          .getSingleOrNull();
      if (old?.data['reminder_id'] case final int rid) {
        await _reminders.delete(rid);
      }
      await _db.customStatement(
        "DELETE FROM safety_check_plans WHERE vehicle_id = ? AND kind = 'adblue'",
        [vehicleId],
      );
    }
    final ids = await _logIds(vehicleId);
    final initialCursor = jsonEncode(_cursorFrom(ids));
    for (final rule in safetyChecks) {
      if (rule.kind == 'adblue' && !adblue) continue;
      await _db.customStatement(
        'INSERT OR IGNORE INTO safety_check_plans (vehicle_id, kind, log_interval, day_interval, last_checked_at, log_cursor) VALUES (?, ?, ?, ?, ?, ?)',
        [vehicleId, rule.kind, rule.logs, rule.days, today, initialCursor],
      );
    }
    final rows = await _db
        .customSelect(
          'SELECT * FROM safety_check_plans WHERE vehicle_id = ? ORDER BY id',
          variables: [Variable.withInt(vehicleId)],
        )
        .get();
    final plans = <SafetyCheckPlan>[];
    for (final row in rows) {
      final d = row.data;
      final kind = d['kind'] as String;
      final rule = safetyChecks.where((r) => r.kind == kind).firstOrNull;
      if (rule == null) continue;
      SafetyCursor cursor;
      try {
        final parsed = jsonDecode(d['log_cursor'] as String);
        cursor = parsed is Map
            ? {for (final t in _logTables) t: _jsNumberOr0(parsed[t])}
            : _cursorFrom(ids);
      } on FormatException {
        cursor = _cursorFrom(ids);
      }
      final count = _logTables.fold<int>(
        0,
        (sum, t) => sum + ids[t]!.where((id) => id > (cursor[t] ?? 0)).length,
      );
      final logInterval = (d['log_interval'] as num).toInt();
      final dayInterval = (d['day_interval'] as num).toInt();
      final lastChecked = d['last_checked_at'] as String;
      final dueDate = safetyDueDate(lastChecked, dayInterval);
      final due = count >= logInterval || today.compareTo(dueDate) >= 0;
      var reminderId = d['reminder_id'] as int?;
      final enabled = d['enabled'] != 0 && d['enabled'] != null;
      if (enabled) {
        final reminder = reminderId == null
            ? null
            : await _reminders.byId(reminderId);
        if (reminder == null) {
          final created = await _reminders.create(
            ReminderInput(
              vehicleId: vehicleId,
              title: rule.title,
              kind: ReminderKind.maintenance,
              category: rule.category,
              description: rule.description,
              dueDate: due ? today : dueDate,
            ),
          );
          reminderId = created?.id;
          await _db.customStatement(
            'UPDATE safety_check_plans SET reminder_id = ? WHERE id = ?',
            [reminderId, d['id']],
          );
        } else if (due &&
            (reminder.dueDate == null ||
                reminder.dueDate!.compareTo(today) > 0)) {
          await _reminders.update(
            reminder.id,
            ReminderPatch(
              dueDate: Patch(today),
              status: ReminderStatus.pending,
            ),
          );
        }
      }
      plans.add(
        SafetyCheckPlan(
          id: d['id'] as int,
          vehicleId: vehicleId,
          kind: kind,
          logInterval: logInterval,
          dayInterval: dayInterval,
          lastCheckedAt: lastChecked,
          cursor: cursor,
          reminderId: reminderId,
          enabled: enabled,
          logsSinceCheck: count,
          due: due,
          dueDate: dueDate,
        ),
      );
    }
    return plans;
  }

  /// Legacy `isSafetyCheckReminder`: an enabled check is backed by it.
  Future<bool> backsReminder(int reminderId) async =>
      await _db
          .customSelect(
            'SELECT id FROM safety_check_plans WHERE reminder_id = ? AND enabled = 1',
            variables: [Variable.withInt(reminderId)],
          )
          .getSingleOrNull() !=
      null;

  /// Legacy `completeSafetyCheck` (runs inside the log transaction).
  Future<void> complete(int reminderId, {String? today}) async {
    final row = await _db
        .customSelect(
          'SELECT * FROM safety_check_plans WHERE reminder_id = ? AND enabled = 1',
          variables: [Variable.withInt(reminderId)],
        )
        .getSingleOrNull();
    if (row == null) return;
    final day = today ?? todayIso(_now());
    final cursor = _cursorFrom(await _logIds(row.read<int>('vehicle_id')));
    await _db.customStatement(
      "UPDATE safety_check_plans SET log_cursor = ?, last_checked_at = ?, updated_at = datetime('now') WHERE id = ?",
      [jsonEncode(cursor), day, row.read<int>('id')],
    );
    await _reminders.update(
      reminderId,
      ReminderPatch(
        dueDate: Patch(
          safetyDueDate(day, (row.data['day_interval'] as num).toInt()),
        ),
        status: ReminderStatus.pending,
      ),
    );
  }

  /// Throws [ArgumentError] outside 1–100 logs or 1–365 days (legacy).
  Future<void> configure(int id, int logs, int days) async {
    if (logs < 1 || logs > 100 || days < 1 || days > 365) {
      throw ArgumentError('Invalid check interval');
    }
    final row = await _db
        .customSelect(
          'SELECT * FROM safety_check_plans WHERE id = ?',
          variables: [Variable.withInt(id)],
        )
        .getSingleOrNull();
    if (row == null) return;
    await _db.customStatement(
      'UPDATE safety_check_plans SET log_interval = ?, day_interval = ?, enabled = 1 WHERE id = ?',
      [logs, days, id],
    );
    if (row.data['reminder_id'] case final int rid) {
      await _reminders.update(
        rid,
        ReminderPatch(
          dueDate: Patch(
            safetyDueDate(row.read<String>('last_checked_at'), days),
          ),
          status: ReminderStatus.pending,
        ),
      );
    }
  }

  Future<bool> isSafetyReminder(int reminderId) async =>
      await _db
          .customSelect(
            'SELECT id FROM safety_check_plans WHERE reminder_id = ? AND enabled = 1',
            variables: [Variable.withInt(reminderId)],
          )
          .getSingleOrNull() !=
      null;

  /// Deleting the reminder also disables the plan (see reminders `delete`).
  Future<void> pause(int id) async {
    final row = await _db
        .customSelect(
          'SELECT * FROM safety_check_plans WHERE id = ?',
          variables: [Variable.withInt(id)],
        )
        .getSingleOrNull();
    if (row == null) return;
    if (row.data['reminder_id'] case final int rid) {
      await _reminders.delete(rid);
    } else {
      await _db.customStatement(
        'UPDATE safety_check_plans SET enabled = 0 WHERE id = ?',
        [id],
      );
    }
  }

  /// Snoozes the prompt for a day, stored in app_settings as epoch ms.
  Future<void> snoozePrompt(int planId, {int? nowMs}) => _db.customStatement(
    '''INSERT INTO app_settings (key, value) VALUES (?, ?)
       ON CONFLICT(key) DO UPDATE SET value = excluded.value''',
    [
      'safety_snooze_$planId',
      '${(nowMs ?? _now().millisecondsSinceEpoch) + 86400000}',
    ],
  );

  /// The first enabled, due, unsnoozed plan, or null.
  Future<SafetyCheckPlan?> duePrompt(int vehicleId, {int? nowMs}) async {
    final now = nowMs ?? _now().millisecondsSinceEpoch;
    for (final plan in (await sync(
      vehicleId,
    )).where((p) => p.enabled && p.due)) {
      final snooze = await _db
          .customSelect(
            'SELECT value FROM app_settings WHERE key = ?',
            variables: sqlArgs(['safety_snooze_${plan.id}']),
          )
          .getSingleOrNull();
      // JS Number(''): 0; unparseable: NaN, and NaN <= now is false.
      final raw = snooze?.read<String>('value').trim();
      final until = raw == null ? null : (raw.isEmpty ? 0 : num.tryParse(raw));
      if (snooze == null || (until != null && until <= now)) return plan;
    }
    return null;
  }
}
