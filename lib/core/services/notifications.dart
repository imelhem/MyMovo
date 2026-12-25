// Ports of legacy-rn/src/services/notifications.ts and
// refueling-notifications.ts: local notifications only, nothing through a
// server.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show Color, Locale;

import 'package:drift/drift.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../app/format.dart';
import '../../data/db/database.dart' show AppDatabase;
import '../../data/reminders/reminders.dart';
import '../../data/settings/app_settings.dart';
import '../../data/vehicles/vehicles.dart';
import '../../l10n/gen/app_localizations.dart';

/// Android channel id from legacy (`app.json` defaultChannel). Keeping it
/// keeps the user's sound and importance choices across the update.
const reminderChannelId = 'reminders';

/// Notification ids. Expo used string ids; the plugin needs ints, so each
/// kind gets its own range. Date reminders use the reminder id itself.
const refuelingIdBase = 1000000000;
const dueNowIdBase = 1500000000;

int refuelingNotificationId(int vehicleId) => refuelingIdBase + vehicleId;

/// The OS side, as a seam: [PluginNotificationPort] in the app, a fake in
/// tests.
abstract class NotificationPort {
  bool get supported;
  Future<void> createChannel();
  Future<bool> granted();
  Future<bool> request();
  Future<Set<int>> pendingIds();
  Future<void> cancel(int id);
  Future<void> show(int id, String title, String body);
  Future<void> schedule(int id, DateTime at, String title, String body);
}

class PluginNotificationPort implements NotificationPort {
  PluginNotificationPort();

  static final _plugin = FlutterLocalNotificationsPlugin();
  static Future<void>? _ready;

  @override
  bool get supported =>
      !Platform.environment.containsKey('FLUTTER_TEST') &&
      (Platform.isAndroid || Platform.isIOS);

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation();
  IOSFlutterLocalNotificationsPlugin? get _ios =>
      _plugin.resolvePlatformSpecificImplementation();

  /// Legacy tapping a notification only opened the app, so no tap handler.
  Future<void> _init() => _ready ??= _plugin.initialize(
    settings: const InitializationSettings(
      android: AndroidInitializationSettings('notification_icon'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    ),
  );

  /// Legacy `setNotificationChannelAsync`, same id, name, importance,
  /// vibration and light.
  @override
  Future<void> createChannel() async {
    await _init();
    await _android?.createNotificationChannel(
      AndroidNotificationChannel(
        reminderChannelId,
        'Maintenance reminders',
        importance: Importance.high,
        enableVibration: true,
        vibrationPattern: Int64List.fromList([0, 250, 250, 250]),
        enableLights: true,
        ledColor: const Color(0xFFF2A93B),
      ),
    );
  }

  @override
  Future<bool> granted() async {
    await _init();
    if (Platform.isIOS) {
      final p = await _ios?.checkPermissions();
      return (p?.isEnabled ?? false) || (p?.isProvisionalEnabled ?? false);
    }
    return await _android?.areNotificationsEnabled() ?? false;
  }

  @override
  Future<bool> request() async {
    await _init();
    return Platform.isIOS
        ? await _ios?.requestPermissions(
                alert: true,
                badge: true,
                sound: true,
              ) ??
              false
        : await _android?.requestNotificationsPermission() ?? await granted();
  }

  @override
  Future<Set<int>> pendingIds() async {
    await _init();
    return {for (final p in await _plugin.pendingNotificationRequests()) p.id};
  }

  @override
  Future<void> cancel(int id) async {
    await _init();
    await _plugin.cancel(id: id);
  }

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      reminderChannelId,
      'Maintenance reminders',
      importance: Importance.high,
      priority: Priority.high,
      icon: 'notification_icon',
      // app.json expo-notifications `color`.
      color: Color(0xFF127774),
    ),
    iOS: DarwinNotificationDetails(presentSound: true),
  );

  @override
  Future<void> show(int id, String title, String body) async {
    await _init();
    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: _details,
    );
  }

  /// Exact when the OS allows it, else inexact, as expo's scheduler did
  /// (`canScheduleExactAlarms`); legacy never asked for the permission.
  @override
  Future<void> schedule(int id, DateTime at, String title, String body) async {
    await _init();
    final exact = await _android?.canScheduleExactNotifications() ?? true;
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(at, tz.UTC),
      notificationDetails: _details,
      androidScheduleMode: exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }
}

final notificationPortProvider = Provider<NotificationPort>(
  (ref) => PluginNotificationPort(),
);

/// Legacy `configureNotifications`: creates the channel, then asks for
/// permission unless it is already granted. Returns whether it is.
Future<bool> configureNotifications(NotificationPort port) async {
  if (!port.supported) return false;
  await port.createChannel();
  if (await port.granted()) return true;
  return port.request();
}

class ReminderNotifications {
  ReminderNotifications(this._db, this._port, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final AppDatabase _db;
  final NotificationPort _port;
  final DateTime Function() _now;

  /// Legacy `scheduleDateReminder`: on the due date at the reminder's own
  /// time, else the Settings time (default 09:00). Past or invalid dates
  /// schedule nothing. Returns whether one was scheduled.
  Future<bool> scheduleDateReminder(
    Reminder reminder,
    String settingsTime,
  ) async {
    final dueDate = reminder.dueDate;
    if (dueDate == null || dueDate.isEmpty) return false;
    final own = reminder.time?.trim();
    final time = own != null && RegExp(r'^\d{2}:\d{2}$').hasMatch(own)
        ? own
        : settingsTime;
    final at = DateTime.tryParse('${dueDate}T$time:00');
    if (at == null || !at.isAfter(_now())) return false;
    try {
      await _port.schedule(
        reminder.id,
        at,
        'Maintenance reminder',
        reminder.title,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Legacy `cancelAllReminderNotifications`: every pending one except the
  /// refueling reminders.
  Future<void> cancelAllReminderNotifications() async {
    try {
      for (final id in await _port.pendingIds()) {
        if (id < refuelingIdBase || id >= dueNowIdBase) await _port.cancel(id);
      }
    } catch (_) {}
  }

  /// Legacy `notifyNewlyDueReminders`: shows each reminder that became due
  /// (by odometer, or while the app was closed) once, then marks it
  /// notified.
  Future<void> notifyNewlyDueReminders(AppFormat format) async {
    try {
      final reminders = ReminderRepository(_db, now: _now);
      for (final vehicle in await VehicleRepository(_db).all()) {
        for (final r in await reminders.active(vehicle.id)) {
          if (r.notified || !isReminderDue(r, vehicle.odometer, now: _now())) {
            continue;
          }
          try {
            await _port.show(
              dueNowIdBase + r.id,
              r.title,
              dueBody(r, (v) => format.km(v, vehicle.odometerUnit.name)),
            );
          } catch (_) {}
          await reminders.setNotified(r.id, true);
        }
      }
    } catch (_) {
      // Never break the UI over notifications.
    }
  }

  /// Legacy `syncReminderNotifications`: rebuilds the schedule for every
  /// future date-based reminder.
  Future<void> syncReminderNotifications() async {
    try {
      await cancelAllReminderNotifications();
      final time = (await SettingsRepository(_db).load()).reminderTime;
      final reminders = ReminderRepository(_db, now: _now);
      for (final vehicle in await VehicleRepository(_db).all()) {
        for (final r in await reminders.active(vehicle.id)) {
          await scheduleDateReminder(r, time);
        }
      }
    } catch (_) {
      // Never break the UI over notifications.
    }
  }
}

/// Legacy `dueBody` (English in legacy, kept verbatim).
String dueBody(Reminder r, String Function(num) km) {
  final parts = <String>[
    if (r.category?.isNotEmpty ?? false) r.category!,
    if (r.dueDate?.isNotEmpty ?? false)
      r.dueDate! + ((r.time?.isNotEmpty ?? false) ? ' at ${r.time}' : ''),
    if (r.dueOdometer != null) 'odometer ${km(r.dueOdometer!)}',
    if (r.description?.isNotEmpty ?? false) r.description!,
  ];
  return parts.isEmpty ? 'Reminder is due' : parts.join(' · ');
}

const refuelingInactivityDays = 7;
const refuelingStatePrefix = 'refueling_notification:';

/// Legacy `refuelingReminderDate`: seven calendar days after [anchor] at
/// [time] (local, so daylight saving shifts are absorbed); if that has
/// passed, today at [time], else tomorrow. Null when [anchor] is invalid.
DateTime? refuelingReminderDate(String anchor, String time, DateTime now) {
  final due = _refuelingDue(anchor, time);
  if (due == null) return null;
  if (due.isAfter(now)) return due;
  final today = DateTime(now.year, now.month, now.day, due.hour, due.minute);
  return today.isAfter(now)
      ? today
      : DateTime(now.year, now.month, now.day + 1, due.hour, due.minute);
}

DateTime? _refuelingDue(String anchor, String time) {
  final parts = (anchor.length >= 10 ? anchor.substring(0, 10) : anchor).split(
    '-',
  );
  if (parts.length != 3) return null;
  final ymd = parts.map(int.tryParse).toList();
  if (ymd.contains(null)) return null;
  final valid = RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(time);
  final hour = valid ? int.parse(time.substring(0, 2)) : 9;
  final minute = valid ? int.parse(time.substring(3)) : 0;
  return DateTime(
    ymd[0]!,
    ymd[1]!,
    ymd[2]! + refuelingInactivityDays,
    hour,
    minute,
  );
}

class RefuelingNotifications {
  RefuelingNotifications(this._db, this._port, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final AppDatabase _db;
  final NotificationPort _port;
  final DateTime Function() _now;

  // Route changes and foreground events overlap; reconcile one at a time.
  static Future<void> _pending = Future.value();

  /// Legacy `syncRefuelingNotifications`.
  Future<void> sync({required String language}) {
    final next = _pending.catchError((_) {}).then((_) => _reconcile(language));
    _pending = next;
    return next;
  }

  Future<void> _reconcile(String language) async {
    if (!_port.supported) return;
    final settings = await SettingsRepository(_db).load();
    final vehicles = settings.reminderRefueling
        ? await _db.customSelect(
            '''
            SELECT v.id, v.name, v.make, v.model,
              COALESCE((SELECT MAX(f.date) FROM fuel_logs f WHERE f.vehicle_id = v.id
                AND LOWER(COALESCE(f.fuel_type, '')) NOT IN ('electric', 'def')), v.created_at) AS anchor
            FROM vehicles v WHERE v.is_active = 1
              AND LOWER(COALESCE(v.fuel_type, '')) NOT IN ('electric', 'def')''',
          ).get()
        : const <QueryRow>[];
    final desired = {
      for (final v in vehicles) refuelingNotificationId(v.read<int>('id')),
    };
    for (final id in await _port.pendingIds()) {
      if (id >= refuelingIdBase && id < dueNowIdBase && !desired.contains(id)) {
        await _port.cancel(id);
      }
    }
    final states = await _db
        .customSelect(
          'SELECT key, value FROM app_settings WHERE key LIKE ?',
          variables: [Variable.withString('$refuelingStatePrefix%')],
        )
        .get();
    for (final state in states) {
      final key = state.read<String>('key');
      final vehicleId = int.tryParse(
        key.substring(refuelingStatePrefix.length),
      );
      if (vehicleId == null ||
          !desired.contains(refuelingNotificationId(vehicleId))) {
        await _db.customStatement('DELETE FROM app_settings WHERE key = ?', [
          key,
        ]);
      }
    }
    if (vehicles.isEmpty) return;
    if (!await _port.granted()) return;
    final l = lookupAppLocalizations(Locale(language));
    final now = _now();
    for (final v in vehicles) {
      final id = v.read<int>('id');
      final key = '$refuelingStatePrefix$id';
      final make = v.read<String>('make');
      final model = v.read<String>('model');
      final stored = v.readNullable<String>('name')?.trim() ?? '';
      final name = stored.isNotEmpty ? stored : '$make $model'.trim();
      final anchor = '${v.data['anchor']}';
      final signature = jsonEncode([
        anchor,
        settings.reminderTime,
        language,
        name,
      ]);
      // A delivered reminder stays acknowledged until the anchor changes,
      // or every screen visit would schedule it again.
      if (states.any(
        (s) =>
            s.read<String>('key') == key &&
            s.read<String>('value') == signature,
      )) {
        continue;
      }
      final at = refuelingReminderDate(anchor, settings.reminderTime, now);
      if (at == null) continue;
      final nid = refuelingNotificationId(id);
      await _port.cancel(nid);
      await _port.schedule(
        nid,
        at,
        l.settingsRemindersSectionRefuelingTitle,
        l.settingsRemindersSectionRefuelingBody(name, refuelingInactivityDays),
      );
      await _db.customStatement(
        'INSERT OR REPLACE INTO app_settings (key, value) VALUES (?, ?)',
        [key, signature],
      );
    }
  }

  /// First Flutter launch only. The update drops every alarm expo set, but
  /// the per-vehicle states still say "scheduled", so [sync] would skip
  /// them. A state whose reminder was still in the future is forgotten, so
  /// it is scheduled again; one already delivered stays acknowledged.
  Future<void> forgetUndeliveredLegacySchedules() async {
    final now = _now();
    final states = await _db
        .customSelect(
          'SELECT key, value FROM app_settings WHERE key LIKE ?',
          variables: [Variable.withString('$refuelingStatePrefix%')],
        )
        .get();
    for (final state in states) {
      final key = state.read<String>('key');
      DateTime? due;
      try {
        final parts = jsonDecode(state.read<String>('value')) as List;
        due = _refuelingDue('${parts[0]}', '${parts[1]}');
      } catch (_) {
        due = null;
      }
      if (due == null || due.isAfter(now)) {
        await _db.customStatement('DELETE FROM app_settings WHERE key = ?', [
          key,
        ]);
      }
    }
  }
}
