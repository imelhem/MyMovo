// Port of legacy-rn/test/unit/components/rtl-layout.test.tsx.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/shared/widgets/brand_text.dart';
import 'package:mymovo/shared/widgets/form_fields.dart';
import 'package:mymovo/shared/widgets/main_tabs_header.dart';

import '../../support/pump_app.dart';

final direction = ValueNotifier(TextDirection.ltr);
var mounts = 0;

class Counted extends StatefulWidget {
  const Counted({super.key});
  @override
  State<Counted> createState() => _CountedState();
}

class _CountedState extends State<Counted> {
  @override
  void initState() {
    super.initState();
    mounts++;
  }

  @override
  Widget build(BuildContext context) => const AppFormField(label: 'Amount');
}

Widget harness(Widget child) => ValueListenableBuilder(
  valueListenable: direction,
  builder: (_, dir, _) => Directionality(textDirection: dir, child: child),
);

void main() {
  setUp(() {
    direction.value = TextDirection.ltr;
    mounts = 0;
  });

  testWidgets('content and inputs follow the direction both ways without '
      'remounting', (tester) async {
    await pumpInApp(tester, harness(const Counted()));
    for (final rtl in [true, false, true, false]) {
      direction.value = rtl ? TextDirection.rtl : TextDirection.ltr;
      await tester.pump();
      final input = tester.widget<EditableText>(find.byType(EditableText));
      // No explicit direction: it follows the ambient one.
      expect(input.textDirection, isNull);
      expect(
        Directionality.of(tester.element(find.byType(EditableText))),
        direction.value,
      );
      // start: right in Arabic, left otherwise.
      expect(input.textAlign, TextAlign.start);
      final x = tester.getTopLeft(find.byType(EditableText)).dx;
      final label = tester.getTopLeft(find.textContaining('AMOUNT')).dx;
      final labelRight = tester.getTopRight(find.textContaining('AMOUNT')).dx;
      final inputRight = tester.getTopRight(find.byType(EditableText)).dx;
      if (rtl) {
        expect(labelRight, closeTo(inputRight, 24));
      } else {
        expect(label, closeTo(x, 24));
      }
    }
    expect(mounts, 1);
  });

  testWidgets('the header keeps the brand and puts actions at the end', (
    tester,
  ) async {
    await pumpInApp(
      tester,
      harness(
        const MainTabsHeader(
          title: 'Garage',
          actions: [SizedBox(key: Key('header-action'), width: 40, height: 40)],
        ),
      ),
    );
    for (final rtl in [true, false]) {
      direction.value = rtl ? TextDirection.rtl : TextDirection.ltr;
      await tester.pump();
      final title = tester.getCenter(find.text('Garage')).dx;
      final action = tester
          .getCenter(find.byKey(const Key('header-action')))
          .dx;
      expect(rtl ? action < title : action > title, isTrue, reason: '$rtl');
      expect(find.byType(BrandText), findsWidgets);
    }
  });
}
