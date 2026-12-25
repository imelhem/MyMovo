// Ports legacy-rn/test/unit/hooks/refueling-notifications.test.tsx.
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/app/bootstrap.dart';
import 'package:mymovo/app/notification_sync.dart';
import 'package:mymovo/core/services/notifications.dart';
import 'package:mymovo/data/db/open_database.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Counts channel setups (one per configure) and reconciles (each lists the
/// pending notifications once).
class CountingPort implements NotificationPort {
  var configures = 0;
  var syncs = 0;
  @override
  bool get supported => true;
  @override
  Future<void> createChannel() async => configures++;
  @override
  Future<bool> granted() async => true;
  @override
  Future<bool> request() async => true;
  @override
  Future<Set<int>> pendingIds() async {
    syncs++;
    return {};
  }

  @override
  Future<void> cancel(int id) async {}
  @override
  Future<void> show(int id, String title, String body) async {}
  @override
  Future<void> schedule(int id, DateTime at, String title, String body) async {}
}

class Host extends ConsumerStatefulWidget {
  const Host({super.key, required this.router});
  final GoRouter router;
  @override
  ConsumerState<Host> createState() => HostState();
}

class HostState extends ConsumerState<Host> {
  late final sync = RefuelingNotificationSync(ref, widget.router);

  @override
  void initState() {
    super.initState();
    sync.start();
  }

  @override
  void dispose() {
    sync.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      MaterialApp.router(routerConfig: widget.router);
}

void main() {
  testWidgets(
    'reconciles after navigation and on resume, asking for permission once',
    (tester) async {
      SharedPreferences.setMockInitialValues({PrefKeys.language: 'en'});
      final prefs = await SharedPreferences.getInstance();
      final db = openMemoryDatabase(
        seedJson: File('assets/seed/legacy_seed.json').readAsStringSync(),
      );
      addTearDown(db.close);
      final ready = await tester.runAsync(
        () => prepareSession(db, prefs, deviceLocales: const [Locale('en')]),
      );
      final router = GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => const Text('home')),
          GoRoute(
            path: '/fuel-log-form',
            builder: (_, _) => const Text('form'),
          ),
        ],
      );
      addTearDown(router.dispose);
      final port = CountingPort();
      Future<void> settle() async {
        for (var i = 0; i < 3; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await tester.pumpAndSettle();
        }
      }

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...ready!.overrides,
            notificationPortProvider.overrideWithValue(port),
          ],
          child: Host(router: router),
        ),
      );
      await settle();
      expect(port.syncs, 1);
      expect(prefs.getBool(refuelingSchedulesRebuiltKey), isTrue);

      router.push('/fuel-log-form');
      await settle();
      expect(port.syncs, 2);
      router.pop();
      await settle();
      expect(port.syncs, 3);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle();
      expect(port.syncs, 4);
      expect(port.configures, 1);

      await tester.pumpWidget(const SizedBox());
      router.go('/fuel-log-form');
      await settle();
      expect(port.syncs, 4);
    },
  );
}
