// Port of legacy-rn/test/unit/components/dashboard-checklist.test.tsx.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/data/checklists/checklists.dart';
import 'package:mymovo/shared/widgets/record_timeline.dart';

import '../../support/pump_app.dart';

ChecklistRun run(bool checked) => ChecklistRun(
  id: 1,
  vehicleId: 1,
  templateId: null,
  templateName: null,
  date: '2026-10-26',
  time: null,
  notes: null,
  attachments: null,
  items: [(id: 2, label: 'Check tires', checked: checked, position: 1)],
  createdAt: '',
);

/// Holds the run like the Garage does: the item flips only after a save.
class Harness extends StatefulWidget {
  const Harness({super.key, required this.persist});
  final Future<void> Function(int id, bool checked) persist;
  @override
  State<Harness> createState() => _HarnessState();
}

class _HarnessState extends State<Harness> {
  var checked = false;
  @override
  Widget build(BuildContext context) => ChecklistDetails(
    run: run(checked),
    onToggle: (id, value) async {
      await widget.persist(id, value);
      setState(() => checked = value);
    },
  );
}

bool isChecked(WidgetTester tester) => tester
    .widget<Semantics>(
      find.byWidgetPredicate(
        (w) => w is Semantics && w.properties.label == 'Check tires',
      ),
    )
    .properties
    .checked!;

void main() {
  testWidgets('checks and unchecks after each successful save', (tester) async {
    final calls = <(int, bool)>[];
    await pumpInApp(
      tester,
      Harness(persist: (id, checked) async => calls.add((id, checked))),
    );
    await tester.tap(find.text('Check tires'));
    await tester.pumpAndSettle();
    expect(isChecked(tester), isTrue);
    expect(calls.last, (2, true));
    await tester.tap(find.text('Check tires'));
    await tester.pumpAndSettle();
    expect(isChecked(tester), isFalse);
    expect(calls.last, (2, false));
  });

  testWidgets('a failed save keeps the state and shows an error', (
    tester,
  ) async {
    await pumpInApp(
      tester,
      Harness(persist: (_, _) async => throw Exception('Save failed')),
    );
    await tester.tap(find.text('Check tires'));
    await tester.pumpAndSettle();
    expect(
      find.text('Could not save this item. Please try again.'),
      findsOneWidget,
    );
    expect(isChecked(tester), isFalse);
  });
}
