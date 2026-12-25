// Port of legacy-rn/src/hooks/useRefuelingNotifications.native.ts, plus the
// reminder-notification refresh the Garage and Reminders screens ran after
// each load.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/services/notifications.dart';
import '../shared/focus_task.dart';
import 'providers.dart';

/// Set once the first Flutter launch has dropped the refueling states whose
/// expo alarms the update removed.
const refuelingSchedulesRebuiltKey = 'migration.refueling_schedules_rebuilt';

/// Reconciles refueling reminders after navigation, preference changes and a
/// return to the foreground, as legacy's root-layout hook. Notification
/// permission is asked once per app session, on the first sync.
class RefuelingNotificationSync {
  RefuelingNotificationSync(this._ref, this._router);

  final WidgetRef _ref;
  final GoRouter _router;
  Future<bool>? _configured;
  String? _path;
  AppLifecycleListener? _lifecycle;
  var _active = true;

  NotificationPort get _port => _ref.read(notificationPortProvider);

  void start() {
    if (!_port.supported) return;
    _router.routerDelegate.addListener(_onRoute);
    _lifecycle = AppLifecycleListener(onResume: sync);
    sync();
  }

  void dispose() {
    _active = false;
    _router.routerDelegate.removeListener(_onRoute);
    _lifecycle?.dispose();
  }

  void _onRoute() {
    final path = visibleRoutePath(_router.routerDelegate);
    if (path == _path) return;
    final first = _path == null;
    _path = path;
    // The router resolving its first location is not a navigation: start()
    // already synced.
    if (!first) sync();
  }

  void sync() {
    if (!_active || !_port.supported) return;
    _configured ??= configureNotifications(_port).catchError((Object e) {
      _configured = null;
      throw e;
    });
    unawaited(
      _configured!
          .then((_) async {
            if (!_active) return;
            final db = _ref.read(databaseProvider);
            final prefs = _ref.read(preferencesProvider);
            final refueling = RefuelingNotifications(db, _port);
            if (prefs.getBool(refuelingSchedulesRebuiltKey) != true) {
              await refueling.forgetUndeliveredLegacySchedules();
              await prefs.setBool(refuelingSchedulesRebuiltKey, true);
            }
            await refueling.sync(
              language: _ref.read(languageProvider).languageCode,
            );
          })
          .catchError((_) {}),
    );
  }
}

/// Legacy Garage/Reminders: after a load, show reminders that just became
/// due and rebuild the date schedules. Fire and forget.
void refreshReminderNotifications(WidgetRef ref) {
  final port = ref.read(notificationPortProvider);
  if (!port.supported) return;
  final service = ReminderNotifications(ref.read(databaseProvider), port);
  final format = ref.read(appFormatProvider);
  unawaited(service.notifyNewlyDueReminders(format).catchError((_) {}));
  unawaited(service.syncReminderNotifications().catchError((_) {}));
}
