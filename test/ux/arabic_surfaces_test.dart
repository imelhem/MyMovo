// In Arabic, the five main surfaces show no English (UX Phase 1,
// 2026-12-25). Latin is allowed only for the brand, the Pro product name,
// units, and text the user typed.
import 'package:flutter_test/flutter_test.dart';

import 'surfaces.dart';

/// Latin words allowed in Arabic UI.
final allowed = <String>{
  'myMovo', 'MyMovo', 'Pro', 'PRO', // brand and product name
  'km', 'mi', 'L', 'l', 'gal', 'kWh', 'h', 'mpg', 'kg', // units
  for (final s in userData) ...s.split(RegExp('[^A-Za-z]+')),
};

final latinWord = RegExp(r'[A-Za-z]+');

/// The Latin words in [text] that are not [allowed].
List<String> english(String text) => [
  for (final m in latinWord.allMatches(text))
    if (!allowed.contains(m.group(0))) m.group(0)!,
];

void main() {
  test('the checker flags English and passes allowed tokens', () {
    expect(english('myMovo - Free'), ['Free']);
    expect(english('1,000 km · \$5.00 · 4.2 L/100km'), isEmpty);
    expect(english('Work truck · مرة واحدة'), isEmpty);
    expect(english('OTHER'), ['OTHER']);
  });

  for (final surface in Surface.values) {
    testWidgets('${surface.name} has no English in Arabic', (tester) async {
      usePhoneView(tester);
      await pumpSurface(tester, surface, language: 'ar');
      final texts = surface == Surface.addSheet
          ? visibleTexts(tester)
          : await allTexts(tester);
      final offenders = {
        for (final t in texts)
          if (english(t).isNotEmpty) t,
      };
      expect(offenders, isEmpty, reason: 'English on ${surface.name}');
      // The surface really rendered: a string each one must show.
      final marker = switch (surface) {
        Surface.garage => 'مواقف', // the seeded "Parking" category
        Surface.reports => 'التقارير',
        Surface.reminders => 'Insurance',
        Surface.settings => 'اشتراك Pro'.toUpperCase(),
        Surface.addSheet => 'إضافة سجل تشغيلي',
      };
      expect(texts.any((t) => t.contains(marker)), isTrue, reason: marker);
    });
  }
}
