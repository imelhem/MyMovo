// Every main tab's list can scroll its last row fully clear of the
// floating tab bar (UX Phase 1, 2026-12-25).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/app/shell.dart';

import 'surfaces.dart';

Rect barRect(WidgetTester tester) =>
    tester.getRect(find.byKey(const Key('tab-bar')));

/// The main (tallest) vertical scrollable, scrolled to its end.
Future<Rect> scrollToEnd(WidgetTester tester) async {
  final main = find
      .byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
      )
      .evaluate()
      .reduce((a, b) => a.size!.height >= b.size!.height ? a : b);
  final state = (main as StatefulElement).state as ScrollableState;
  state.position.jumpTo(state.position.maxScrollExtent);
  await tester.pumpAndSettle();
  return tester.getRect(find.byElementPredicate((e) => e == main));
}

void main() {
  for (final scale in [1.0, 1.5]) {
    testWidgets('tabBarHeight covers the bar at text scale $scale', (
      tester,
    ) async {
      usePhoneView(tester);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpSurface(tester, Surface.settings);
      expect(
        tabBarHeight(TextScaler.linear(scale)),
        greaterThanOrEqualTo(barRect(tester).height - 0.5),
      );
    });
  }

  for (final surface in [
    Surface.garage,
    Surface.reports,
    Surface.reminders,
    Surface.settings,
  ]) {
    testWidgets('${surface.name}: the last row scrolls clear of the bar', (
      tester,
    ) async {
      usePhoneView(tester);
      await pumpSurface(tester, surface);
      final list = await scrollToEnd(tester);
      final bar = barRect(tester);
      // The lowest text inside the list.
      final inBar = find
          .descendant(
            of: find.byKey(const Key('tab-bar')),
            matching: find.byType(RichText),
          )
          .evaluate()
          .toSet();
      final bottoms = [
        for (final e in find.byType(RichText).evaluate())
          if (!inBar.contains(e))
            if (tester.getRect(find.byElementPredicate((x) => x == e))
                case final r when list.contains(r.center))
              r.bottom,
      ];
      expect(bottoms, isNotEmpty);
      final lowest = bottoms.reduce((a, b) => a > b ? a : b);
      expect(lowest, lessThanOrEqualTo(bar.top), reason: surface.name);
    });
  }
}
