// Ports of legacy-rn/src/components/empty-screen.tsx and load-error.tsx.
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import 'brand_text.dart';
import 'tw.dart';

class EmptyScreen extends StatelessWidget {
  const EmptyScreen({
    super.key,
    required this.title,
    this.description,
    this.action,
  });

  final String title;
  final String? description;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ColoredBox(
      color: p.background,
      child: Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: sp(8)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              BrandText(
                title,
                textAlign: TextAlign.center,
                style: tw(TwSize.x2l, TwWeight.semibold, p.foreground),
              ),
              if (description != null) ...[
                SizedBox(height: sp(3)),
                BrandText(
                  description!,
                  textAlign: TextAlign.center,
                  style: tw(TwSize.sm, TwWeight.regular, p.foregroundMuted),
                ),
              ],
              if (action != null) ...[SizedBox(height: sp(7)), action!],
            ],
          ),
        ),
      ),
    );
  }
}

class LoadError extends StatelessWidget {
  const LoadError({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    return Center(
      child: Padding(
        padding: EdgeInsets.all(sp(8)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              liveRegion: true,
              child: Text(
                l.commonLoadFailed,
                textAlign: TextAlign.center,
                style: tw(TwSize.base, TwWeight.regular, p.foregroundMuted),
              ),
            ),
            SizedBox(height: sp(4)),
            Pressed(
              onTap: onRetry,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: p.brand,
                  borderRadius: BorderRadius.circular(radius2xl),
                ),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: sp(6),
                    vertical: sp(3),
                  ),
                  child: Text(
                    l.commonRetry,
                    style: tw(TwSize.base, TwWeight.semibold, p.onBrand),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
