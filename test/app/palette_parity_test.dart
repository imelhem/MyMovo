import 'dart:io';
import 'dart:math' show sqrt;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/app/theme.dart';
import 'package:mymovo/shared/widgets/brand_art.dart';

/// The palette is the "myMovo brand identity" colour board (owner decision
/// 2026-12-25, UX Phase 1; it replaced the legacy theme.ts colours).
void main() {
  test('light palette carries the brand roles', () {
    const p = AppPalette.light;
    expect(p.brand, BrandColors.teal);
    expect(p.teal, BrandColors.tealDeep);
    expect(p.foreground, BrandColors.ink);
    expect(p.background, const Color(0xFFE7F0EF));
    expect(p.card, const Color(0xFFFFFFFF));
    expect(p.danger, BrandColors.signal);
    expect(p.amber, BrandColors.amber);
    expect(p.onBrand, const Color(0xFFFFFFFF));
  });

  test('dark palette carries the brand roles', () {
    const p = AppPalette.dark;
    expect(p.background, const Color(0xFF0A1F1F));
    expect(p.card, const Color(0xFF14302F));
    expect(p.brand, const Color(0xFF5CC4BE));
    expect(p.amber, const Color(0xFFF7BC62));
    expect(p.danger, const Color(0xFFFF7D5C));
    expect(p.foreground, const Color(0xFFFFFFFF));
  });

  double luminance(Color c) => c.computeLuminance();
  double contrast(Color a, Color b) {
    final (x, y) = (luminance(a), luminance(b));
    return (_max(x, y) + 0.05) / (x + y - _max(x, y) + 0.05);
  }

  for (final (name, p) in [
    ('light', AppPalette.light),
    ('dark', AppPalette.dark),
  ]) {
    test('$name body text meets WCAG AA on background and card', () {
      for (final surface in [p.background, p.card]) {
        expect(contrast(p.foreground, surface), greaterThan(7));
        expect(contrast(p.foregroundMuted, surface), greaterThan(4.5));
        expect(contrast(p.onBrand, p.brand), greaterThan(4.5));
      }
    });

    test('$name chart colours are distinct and visible on cards', () {
      expect(p.chart.toSet(), hasLength(p.chart.length));
      // Every pair differs clearly in RGB (hue or lightness), and every
      // series stands off the card it is drawn on.
      for (var i = 0; i < p.chart.length; i++) {
        expect(contrast(p.chart[i], p.card), greaterThan(1.5));
        for (var j = i + 1; j < p.chart.length; j++) {
          expect(
            rgbDistance(p.chart[i], p.chart[j]),
            greaterThan(60),
            reason: 'series $i and $j',
          );
        }
      }
    });
  }

  test('the Tailwind amber class is the brand colour, as legacy', () {
    final tw = File('legacy-rn/tailwind.config.js').readAsStringSync();
    expect(tw, contains("amber: 'rgb(var(--color-brand) / <alpha-value>)'"));
    expect(AppPalette.dark.amberClass, AppPalette.dark.brand);
    expect(AppPalette.light.amberClass, AppPalette.light.brand);
  });
}

double _max(double a, double b) => a > b ? a : b;

double rgbDistance(Color a, Color b) {
  double d(double x, double y) => (x - y) * 255;
  final (r, g, bl) = (d(a.r, b.r), d(a.g, b.g), d(a.b, b.b));
  return sqrt(r * r + g * g + bl * bl);
}
