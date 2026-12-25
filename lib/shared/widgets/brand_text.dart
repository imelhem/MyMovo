// Ports of legacy-rn/src/components/brand-text.tsx and app-brand-title.tsx.
import '../../core/platform/purchases/provider.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../l10n/gen/app_localizations.dart';

/// Text where every "myMovo" renders as the brand mark: "my" regular in the
/// brand teal, "Movo" bold in the foreground (ink), isolated LTR. Brand
/// palette (2026-12-25): legacy kept "my" #127774 in dark too, where it
/// was hard to read, and "Movo" pure black in light.
class BrandText extends StatelessWidget {
  const BrandText(this.text, {super.key, this.style, this.textAlign});

  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final parts = text.split('myMovo');
    final spans = <InlineSpan>[];
    for (var i = 0; i < parts.length; i++) {
      if (i > 0) {
        spans.addAll([
          const TextSpan(text: '\u2066'),
          TextSpan(
            text: 'my',
            style: TextStyle(color: p.brand, fontWeight: FontWeight.w400),
          ),
          TextSpan(
            text: 'Movo',
            style: TextStyle(color: p.foreground, fontWeight: FontWeight.w700),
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

/// "myMovo - Pro" / "myMovo - Free", kept together in RTL headers. The
/// tier is translated (UX Phase 1, 2026-12-25; legacy hard-coded English).
class AppBrandTitle extends ConsumerWidget {
  const AppBrandTitle({super.key, this.style, this.textAlign});

  final TextStyle? style;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final tier = ref.watch(hasProProvider) ? l.brandTierPro : l.brandTierFree;
    // The brand stays LTR; the tier keeps its own script direction.
    return BrandText(
      '\u2066myMovo - \u2068$tier\u2069\u2069',
      style: style,
      textAlign: textAlign,
    );
  }
}
