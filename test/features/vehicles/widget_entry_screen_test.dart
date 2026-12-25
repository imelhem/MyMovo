// Ports legacy-rn/test/unit/components/widget-entry.test.tsx.
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/app/session.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/users/users.dart';
import 'package:mymovo/data/vehicles/vehicles.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../support/pump_app.dart';

late int second;

Future<void> twoCars(AppDatabase db) async {
  final repo = VehicleRepository(db);
  await repo.create(
    const NewVehicle(make: 'Toyota', model: 'Corolla', name: 'First'),
  );
  second = (await repo.create(
    const NewVehicle(make: 'Honda', model: 'Civic', name: 'Second'),
  ))!.id;
}

Future<AppDatabase> open(
  WidgetTester tester,
  String action, {
  String? vehicleId,
  Future<void> Function(AppDatabase)? extra,
}) => pumpMyMovo(
  tester,
  seed: (db) async {
    await twoCars(db);
    await extra?.call(db);
  },
  initialLocation: '/widget?vehicleId=${vehicleId ?? 2}&action=$action',
);

/// Every page on the root navigator, bottom first.
List<String> stack(WidgetTester tester) {
  final config = GoRouter.of(tester.element(find.byType(Navigator).first))
      .routerDelegate
      .currentConfiguration;
  return [
    config.uri.path,
    for (final m in config.matches)
      if (m is ImperativeRouteMatch) m.matches.uri.toString(),
  ];
}

Future<String?> lastVehicle(AppDatabase db) async =>
    (await db
            .customSelect(
              "SELECT value FROM app_settings WHERE key = 'lastVehicleId'",
            )
            .getSingleOrNull())
        ?.read<String>('value');

void main() {
  testWidgets('opens fill-up with the widget car selected, not the first car, '
      'over the Garage', (tester) async {
    final db = await open(tester, 'fuel');
    expect(second, 2);
    expect(stack(tester), ['/', '/fuel-log-form?vehicleId=2']);
    expect(await lastVehicle(db), '2');
  });

  testWidgets('opens the selected car details', (tester) async {
    await open(tester, 'open');
    expect(stack(tester), ['/', '/vehicle/2?source=widget']);
  });

  for (final state in ['deleted', 'inactive']) {
    testWidgets('does not silently switch cars when the widget car is $state', (
      tester,
    ) async {
      await open(
        tester,
        'fuel',
        extra: (db) => db.customStatement(
          state == 'deleted'
              ? 'DELETE FROM vehicles WHERE id = 2'
              : 'UPDATE vehicles SET is_active = 0 WHERE id = 2',
        ),
      );
      expect(
        find.text(
          'This vehicle is no longer available. Choose another car in the widget settings.',
          findRichText: true,
        ),
        findsOneWidget,
      );
      expect(stack(tester), ['/widget']);
    });
  }

  testWidgets('rejects malformed widget links, and Close goes to the Garage', (
    tester,
  ) async {
    await open(tester, 'fuel', vehicleId: 'oops');
    expect(stack(tester), ['/widget']);
    await tester.tap(find.text('Close', findRichText: true));
    await drainIo(tester);
    expect(stack(tester), ['/garage']);
  });

  testWidgets('keeps read-only profiles out of the fill-up form', (
    tester,
  ) async {
    await open(
      tester,
      'fuel',
      extra: (db) async {
        await UserRepository(db).ensureDefaultOwner();
        final id = await db.customInsert(
          "INSERT INTO users (name, role) VALUES ('Vic', 'viewer')",
        );
        await db.customStatement(
          'INSERT OR REPLACE INTO app_settings (key, value) '
          "VALUES ('session_user_id', '$id')",
        );
      },
    );
    final session = ProviderScope.containerOf(
      tester.element(find.byType(Navigator).first),
    ).read(sessionProvider);
    expect(session.can(UserAction.create), isFalse);
    expect(stack(tester), ['/', '/vehicle/2?source=widget']);
    expect(
      find.text(
        'Your role is read-only — records cannot be added.',
        findRichText: true,
      ),
      findsOneWidget,
    );
  });

  for (final (action, path) in [
    ('expense', '/expense-form'),
    ('service', '/maintenance-form'),
    ('route', '/route-form'),
    ('income', '/income-form'),
    ('checklist', '/checklist-form'),
    ('reminder', '/reminder-form'),
    ('reminders', '/maintenance/reminders'),
  ]) {
    testWidgets('routes $action using the configured vehicle', (tester) async {
      await open(tester, action);
      // Reminders is a tab: it switches tabs instead of stacking.
      expect(
        stack(tester),
        action == 'reminders' ? [path] : ['/', '$path?vehicleId=2'],
      );
    });
  }
}
