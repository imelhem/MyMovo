import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/app/theme.dart';

/// The palette must stay identical to the shipped app's colours
/// (legacy-rn/src/lib/theme.ts and tailwind.config.js).
void main() {
  final ts = File('legacy-rn/src/lib/theme.ts').readAsStringSync();

  Map<String, Color> block(String name) {
    final body = RegExp('export const $name: Palette = \\{([^}]*)\\}')
        .firstMatch(ts)!
        .group(1)!;
    return {
      for (final m in RegExp(r"(\w+): '#([0-9A-Fa-f]{6})'").allMatches(body))
        m.group(1)!: Color(int.parse('FF${m.group(2)}', radix: 16)),
    };
  }

  List<Color> chart(String name) {
    final body = RegExp('const $name = \\[([^\\]]*)\\]')
        .firstMatch(ts)!
        .group(1)!;
    return [
      for (final m in RegExp(r"'#([0-9A-Fa-f]{6})'").allMatches(body))
        Color(int.parse('FF${m.group(1)}', radix: 16)),
    ];
  }

  Map<String, Color> fields(AppPalette p) => {
    'background': p.background,
    'backgroundElevated': p.backgroundElevated,
    'card': p.card,
    'border': p.border,
    'foreground': p.foreground,
    'foregroundMuted': p.foregroundMuted,
    'brand': p.brand,
    'teal': p.teal,
    'danger': p.danger,
    'live': p.live,
    'amber': p.amber,
    'slate': p.slate,
    'onBrand': p.onBrand,
  };

  test('dark palette matches legacy DARK', () {
    expect(fields(AppPalette.dark), block('DARK'));
    expect(AppPalette.dark.chart, chart('DARK_CHART_COLORS'));
  });

  test('light palette matches legacy LIGHT', () {
    expect(fields(AppPalette.light), block('LIGHT'));
    expect(AppPalette.light.chart, chart('LIGHT_CHART_COLORS'));
  });

  test('the Tailwind amber class is the brand colour, as legacy', () {
    final tw = File('legacy-rn/tailwind.config.js').readAsStringSync();
    expect(tw, contains("amber: 'rgb(var(--color-brand) / <alpha-value>)'"));
    expect(AppPalette.dark.amberClass, AppPalette.dark.brand);
    expect(AppPalette.light.amberClass, AppPalette.light.brand);
  });
}
