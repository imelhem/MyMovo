// Ports legacy-rn/test/unit/hooks/useFocusTask.test.tsx, plus the
// dynamic-type clamp (the legacy dynamic-type test guards a JS-only
// `window.matchMedia` crash that has no Dart counterpart).
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/shared/focus_task.dart';
import 'package:mymovo/shared/hooks/dynamic_type.dart';

class Harness extends StatefulWidget {
  const Harness({super.key, required this.loader});
  final Future<String> Function() loader;

  @override
  State<Harness> createState() => HarnessState();
}

class HarnessState extends State<Harness> with FocusTask<Harness> {
  var value = '';

  @override
  String get focusPath => '/';

  @override
  Future<void> load(bool Function() isCurrent) async {
    final next = await widget.loader();
    if (isCurrent()) setState(() => value = next);
  }

  @override
  Widget build(BuildContext context) =>
      Text('$value|$loading|$failed', textDirection: TextDirection.ltr);
}

/// Serves the queued loads in order, one per call. Each is a function, so
/// a failure is only created once a load awaits it.
class Loads {
  final queue = <Future<String> Function()>[];
  int calls = 0;
  Future<String> next() => queue[calls++]();
}

HarnessState state(WidgetTester tester) =>
    tester.state<HarnessState>(find.byType(Harness));

void main() {
  testWidgets('clears loading on failure, then a retry recovers', (
    tester,
  ) async {
    final loads = Loads()
      ..queue.addAll([
        () => Future.error(Exception('database locked')),
        () => Future.value('recovered'),
      ]);
    await tester.pumpWidget(Harness(loader: loads.next));
    await tester.pump();
    expect((state(tester).failed, state(tester).loading), (true, false));
    await state(tester).refresh();
    await tester.pump();
    expect(state(tester).value, 'recovered');
    expect(state(tester).failed, isFalse);
  });

  testWidgets('an older load never overwrites a newer one', (tester) async {
    final old = Completer<String>();
    final fresh = Completer<String>();
    final loads = Loads()..queue.addAll([() => old.future, () => fresh.future]);
    await tester.pumpWidget(Harness(loader: loads.next));
    unawaited(state(tester).refresh());
    expect(state(tester).loading, isTrue);
    fresh.complete('vehicle B');
    await tester.pump();
    expect(state(tester).value, 'vehicle B');
    old.complete('vehicle A');
    await tester.pump();
    expect(state(tester).value, 'vehicle B');
    expect(state(tester).loading, isFalse);
  });

  testWidgets('an obsolete failure after a successful retry is ignored', (
    tester,
  ) async {
    final first = Completer<String>();
    final loads = Loads()
      ..queue.addAll([() => first.future, () => Future.value('latest')]);
    await tester.pumpWidget(Harness(loader: loads.next));
    await state(tester).refresh();
    first.completeError(Exception('obsolete request'));
    await tester.pump();
    expect(state(tester).value, 'latest');
    expect(state(tester).failed, isFalse);
  });

  testWidgets('unmounting invalidates the pending load', (tester) async {
    final pending = Completer<String>();
    final loads = Loads()..queue.add(() => pending.future);
    await tester.pumpWidget(Harness(loader: loads.next));
    final s = state(tester);
    await tester.pumpWidget(const SizedBox());
    pending.complete('ignored');
    await tester.pump();
    expect(s.value, '');
  });

  testWidgets('a load past the 30 s deadline fails and its result is dropped', (
    tester,
  ) async {
    final pending = Completer<String>();
    final loads = Loads()..queue.add(() => pending.future);
    await tester.pumpWidget(Harness(loader: loads.next));
    await tester.pump(screenLoadTimeout);
    expect((state(tester).failed, state(tester).loading), (true, false));
    pending.complete('too late');
    await tester.pump();
    expect(state(tester).value, '');
    expect(state(tester).failed, isTrue);
  });

  testWidgets('scaled font sizes follow the system scale up to the cap', (
    tester,
  ) async {
    late double normal, large;
    Widget probe(double scale, void Function(double) out) => MediaQuery(
      data: MediaQueryData(textScaler: TextScaler.linear(scale)),
      child: Builder(
        builder: (context) {
          out(scaledFontSize(context, 24, max: 28));
          return const SizedBox();
        },
      ),
    );
    await tester.pumpWidget(probe(1, (v) => normal = v));
    expect(normal, 24);
    await tester.pumpWidget(probe(2, (v) => large = v));
    // Rendered size is capped at 28: 14 × 2.
    expect(large, 14);
  });
}
