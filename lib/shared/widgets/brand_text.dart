// Ports of legacy-rn/src/components/brand-text.tsx and app-brand-title.tsx.
import '../../core/platform/purchases/provider.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// The "my" of myMovo is always this teal, in both themes (legacy).
const _myColor = Color(0xFF127774);

/// Text where every "myMovo" renders as the brand mark: "my" regular teal,
/// "Movo" bold (foreground in dark, black in light), isolated LTR.
class BrandText extends StatelessWidget {
  const BrandText(
    this.text, {
    super.key,
    this.style,
    this.textAlign,
    this.onFill = false,
  });

  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;

  /// On a brand fill: the mark keeps its weights but takes [style]'s colour.
  final bool onFill;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final parts = text.split('myMovo');
    final spans = <InlineSpan>[];
    for (var i = 0; i < parts.length; i++) {
      if (i > 0) {
        spans.addAll([
          const TextSpan(text: '\u2066'),
          TextSpan(
            text: 'my',
            style: TextStyle(
              color: onFill ? null : _myColor,
              fontWeight: FontWeight.w400,
            ),
          ),
          TextSpan(
            text: 'Movo',
            style: TextStyle(
              color: onFill
                  ? null
                  : dark
                  ? p.foreground
                  : const Color(0xFF000000),
              fontWeight: FontWeight.w700,
            ),
          ),
          const TextSpan(text: '\u2069'),
        ]);
      }
      if (parts[i].isNotEmpty) spans.add(TextSpan(text: parts[i]));
    }
    return Text.rich(
      TextSpan(style: style, children: spans),
      textAlign: textAlign,
    );
  }
}

/// Whether the user has Pro: false until RevenueCat answers, as legacy.
final hasProProvider = Provider<bool>(
  (ref) => ref.watch(purchasesProvider).hasPro,
);

/// "myMovo - Pro" / "myMovo - Free", kept together in RTL headers.
class AppBrandTitle extends ConsumerWidget {
  const AppBrandTitle({
    super.key,
    this.style,
    this.textAlign,
    this.onFill = false,
  });

  final TextStyle? style;
  final TextAlign? textAlign;
  final bool onFill;

  @override
  Widget build(BuildContext context, WidgetRef ref) => BrandText(
    '\u2066myMovo - ${ref.watch(hasProProvider) ? 'Pro' : 'Free'}\u2069',
    style: style,
    textAlign: textAlign,
    onFill: onFill,
  );
}
