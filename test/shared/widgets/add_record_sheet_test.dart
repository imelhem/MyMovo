// Ports legacy-rn/test/unit/components/add-record-sheet.test.tsx.
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/app/session.dart';
import 'package:mymovo/app/theme.dart';
import 'package:mymovo/data/users/users.dart';
import 'package:mymovo/shared/widgets/add_record_sheet.dart';

import '../../support/pump_app.dart';

class _Role extends SessionController {
  _Role(this.role);
  final UserRole role;
  @override
  SessionState build() => SessionState(
    user: AppUser(
      id: 1,
      name: 'Rana',
      role: role,
      pin: null,
      isActive: true,
      createdAt: '',
    ),
    lockEnabled: true,
    personalMode: false,
    ready: true,
  );
}

const routes = {
  'Fuel / Charging': '/fuel-log-form',
  'Expense Log': '/expense-form',
  'Service / Maintenance': '/maintenance-form',
  'Reminder': '/reminder-form',
  'Meter Reading': '/reading-form',
  'Route / Trip': '/route-form',
  'Checklist Run': '/checklist-form',
  'Income Record': '/income-form',
};

Finder labelled(String s) =>
    find.byWidgetPredicate((w) => w is Semantics && w.properties.label == s);

Future<List<String>> pumpSheet(
  WidgetTester tester, {
  List<Override> overrides = const [],
  String language = 'en',
}) async {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  final opened = <String>[];
  await pumpInApp(
    tester,
    Builder(
      builder: (context) => TextButton(
        onPressed: () => showAddRecordSheet(context, open: opened.add),
        child: const Text('open'),
      ),
    ),
    overrides: overrides,
    language: language,
  );
  return opened;
}

Future<void> open(WidgetTester tester) async {
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'eight sized cards, each closing the sheet and opening its form',
    (tester) async {
      final opened = await pumpSheet(tester);
      final p = AppPalette.light;
      for (final MapEntry(key: label, value: route) in routes.entries) {
        await open(tester);
        final card = labelled(label);
        expect(card, findsOneWidget);
        await tester.ensureVisible(card);
        await tester.pumpAndSettle();
        expect(tester.getSize(card).width, greaterThan(0));
        // App UI design: fill-up and expense are filled cards; the rest
        // sit on the background.
        final material = tester.widget<Material>(
          find.descendant(of: card, matching: find.byType(Material)).first,
        );
        expect(material.color, switch (label) {
          'Fuel / Charging' => p.hero,
          'Expense Log' => p.amberFill,
          _ => p.background,
        });
        await tester.tap(card);
        await tester.pumpAndSettle();
        expect(opened.last, route);
        expect(find.text('Add Operational Record'), findsNothing);
      }
      expect(opened, routes.values.toList());
    },
  );

  testWidgets('a read-only session sees the hint and cannot create', (
    tester,
  ) async {
    final opened = await pumpSheet(
      tester,
      overrides: [sessionProvider.overrideWith(() => _Role(UserRole.viewer))],
    );
    await open(tester);
    expect(
      find.text('Your role is read-only — records cannot be added.'),
      findsOneWidget,
    );
    await tester.tap(labelled('Fuel / Charging'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(opened, isEmpty);
  });

  testWidgets('the close button, Dismiss and the overlay all close it', (
    tester,
  ) async {
    await pumpSheet(tester);
    for (final close in <Future<void> Function()>[
      () => tester.tap(labelled('Close menu')),
      () async {
        // The sheet scrolls on a short screen; Dismiss closes the list.
        await tester.ensureVisible(find.text('Dismiss'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Dismiss'));
      },
      // The overlay, above the sheet.
      () => tester.tapAt(const Offset(10, 10)),
    ]) {
      await open(tester);
      expect(find.text('Add Operational Record'), findsOneWidget);
      await close();
      await tester.pumpAndSettle();
      expect(find.text('Add Operational Record'), findsNothing);
    }
  });

  testWidgets('tile colours follow the palette', (tester) async {
    await pumpSheet(tester);
    await open(tester);
    final p = AppPalette.light;
    Color iconColor(String label) => tester
        .widget<Icon>(
          find.descendant(of: labelled(label), matching: find.byType(Icon)),
        )
        .color!;
    expect(iconColor('Service / Maintenance'), p.danger);
    expect(iconColor('Reminder'), p.amber);
    // The expense card is filled: its icon takes the ink on the fill.
    expect(iconColor('Expense Log'), p.onAmberFill);
    expect(iconColor('Income Record'), p.live);
    expect(iconColor('Route / Trip'), p.brand);
  });

  testWidgets('Arabic lays out right to left without overflow', (tester) async {
    await pumpSheet(tester, language: 'ar');
    await open(tester);
    expect(tester.takeException(), isNull);
    final tile = find.byType(InkWell).first;
    expect(Directionality.of(tester.element(tile)), TextDirection.rtl);
  });
}
