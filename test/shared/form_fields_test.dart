// Ports legacy-rn/test/unit/components/search-add-picker.test.tsx (against
// the real seeded lists instead of mocks), plus the date and time fields.
import 'package:drift/drift.dart' show Variable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/app/providers.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/lists/lists.dart';
import 'package:mymovo/shared/widgets/form_fields.dart';
import 'package:mymovo/shared/widgets/list_select_field.dart';
import 'package:mymovo/shared/widgets/multi_type_picker.dart';

import '../support/pump_app.dart';

class _SingleHarness extends StatefulWidget {
  const _SingleHarness();
  @override
  State<_SingleHarness> createState() => _SingleHarnessState();
}

class _SingleHarnessState extends State<_SingleHarness> {
  int? _id;
  var _name = '';
  @override
  Widget build(BuildContext context) => Column(
    children: [
      ListSelectField(
        label: 'Payment method',
        category: ListCategory.paymentMethod,
        valueId: _id,
        onChanged: (id, item) => setState(() {
          _id = id;
          _name = item?.name ?? '';
        }),
      ),
      Text(_name, key: const Key('saved-name')),
    ],
  );
}

const inputLabel = 'Search or add Payment method';

String savedName(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('saved-name'))).data!;

Future<int> rows(WidgetTester tester, AppDatabase db, String name) async =>
    (await tester.runAsync(
      () => db
          .customSelect(
            "SELECT COUNT(*) AS c FROM data_lists WHERE category = 'payment_method' AND name = ?",
            variables: [Variable(name)],
          )
          .getSingle(),
    ))!.read<int>('c');

Future<AppDatabase> openSingle(WidgetTester tester) async {
  final db = await pumpInApp(tester, const _SingleHarness());
  await tester.tap(find.bySemanticsLabel('Payment method').last);
  await settle(tester);
  expect(find.text('Cash'), findsOneWidget);
  return db;
}

Finder get input => find.descendant(
  of: find.bySemanticsLabel(inputLabel),
  matching: find.byType(TextField),
);

Future<void> submit(WidgetTester tester) async {
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await settle(tester);
}

void main() {
  group('one field searches, selects and adds', () {
    testWidgets('filters the available items using the only input', (
      tester,
    ) async {
      await openSingle(tester);
      expect(find.byType(TextField), findsOneWidget);
      await tester.enterText(input, 'cred');
      await tester.pump();
      expect(find.text('Credit card'), findsOneWidget);
      expect(find.text('Cash'), findsNothing);
      await tester.tap(find.text('Credit card'));
      await settle(tester);
      expect(savedName(tester), 'Credit card');
    });

    testWidgets(
      'Enter selects an existing match regardless of case or whitespace',
      (tester) async {
        final db = await openSingle(tester);
        await tester.enterText(input, '  cAsH  ');
        await submit(tester);
        expect(savedName(tester), 'Cash');
        expect(await rows(tester, db, 'cAsH'), 0);
      },
    );

    for (final method in ['enter', 'plus']) {
      testWidgets(
        '$method creates and selects a new item, delivering its name to the parent',
        (tester) async {
          final db = await openSingle(tester);
          await tester.enterText(input, '  Fleet   account  ');
          await tester.pump();
          if (method == 'enter') {
            await submit(tester);
          } else {
            await tester.tap(find.bySemanticsLabel('Add new Payment method'));
            await settle(tester);
          }
          expect(savedName(tester), 'Fleet account');
          expect(await rows(tester, db, 'Fleet account'), 1);
        },
      );
    }

    testWidgets('reuses a matching item added since the modal loaded', (
      tester,
    ) async {
      final db = await openSingle(tester);
      await tester.runAsync(
        () => ListRepository(db).add(ListCategory.paymentMethod, 'Voucher'),
      );
      await tester.enterText(input, 'voucher');
      await submit(tester);
      expect(savedName(tester), 'Voucher');
      expect(await rows(tester, db, 'Voucher'), 1);
      expect(await rows(tester, db, 'voucher'), 0);
    });

    testWidgets('ignores repeated submissions while creation is in progress', (
      tester,
    ) async {
      final db = await openSingle(tester);
      await tester.enterText(input, 'Voucher');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await settle(tester);
      expect(savedName(tester), 'Voucher');
      expect(await rows(tester, db, 'Voucher'), 1);
    });
  });

  testWidgets(
    'multi-select filters with the same input and Enter does not remove a selected match',
    (tester) async {
      final toggled = <String>[];
      final added = <String>[];
      await pumpInApp(
        tester,
        Consumer(
          builder: (context, ref, _) => TextButton(
            onPressed: () => showMultiTypePicker(
              context,
              db: ref.read(databaseProvider),
              title: 'Service type',
              category: ListCategory.serviceType,
              selected: const ['Oil Change'],
              onToggle: toggled.add,
              onAdded: added.add,
            ),
            child: const Text('open'),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await settle(tester);
      expect(find.text('Tires'), findsOneWidget);
      final multiInput = find.descendant(
        of: find.bySemanticsLabel('Search or add Service type'),
        matching: find.byType(TextField),
      );
      await tester.enterText(multiInput, 'OIL CHANGE');
      await tester.pump();
      expect(find.text('Tires'), findsNothing);
      await submit(tester);
      expect(tester.widget<TextField>(multiInput).controller!.text, '');
      expect(toggled, isEmpty);
      expect(added, isEmpty);
      await tester.enterText(multiInput, 'Wheel alignment');
      await submit(tester);
      expect(added, ['Wheel alignment']);
    },
  );

  testWidgets('date field picks a day from the month grid', (tester) async {
    var value = '2026-03-15';
    await pumpInApp(
      tester,
      StatefulBuilder(
        builder: (context, setState) => DateField(
          label: 'Date',
          value: value,
          onChanged: (v) => setState(() => value = v),
        ),
      ),
    );
    await tester.tap(find.text('2026-03-15'));
    await tester.pumpAndSettle();
    expect(find.text('March 2026'), findsOneWidget);
    expect(find.text('Sun'), findsOneWidget);
    await tester.tap(find.text('Prev'));
    await tester.pumpAndSettle();
    expect(find.text('February 2026'), findsOneWidget);
    await tester.tap(find.text('28'));
    await tester.pumpAndSettle();
    expect(value, '2026-02-28');
    expect(find.text('2026-02-28'), findsOneWidget);
  });

  testWidgets('time field steppers wrap and Done writes HH:MM', (tester) async {
    var value = '23:59';
    await pumpInApp(
      tester,
      StatefulBuilder(
        builder: (context, setState) => TimeField(
          label: 'Time',
          value: value,
          onChanged: (v) => setState(() => value = v),
        ),
      ),
    );
    await tester.tap(find.text('23:59'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Increase Hours'));
    await tester.tap(find.bySemanticsLabel('Increase Minutes'));
    await tester.pump();
    expect(find.text('00'), findsNWidgets(2));
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(value, '00:00');
  });
}
