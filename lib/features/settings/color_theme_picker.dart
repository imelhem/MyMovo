// The colour theme picker (Pro): one swatch card per [AppColorTheme], each
// a small preview of that theme in the current brightness.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/ionicons.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/platform/app_icon.dart';
import '../../core/platform/purchases/provider.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/brand_text.dart';
import '../../shared/widgets/tw.dart';

String colorThemeName(AppLocalizations l, AppColorTheme theme) =>
    switch (theme) {
      AppColorTheme.classic => l.settingsColorThemeClassic,
      AppColorTheme.teal => l.settingsColorThemeTeal,
      AppColorTheme.roadBlue => l.settingsColorThemeRoadBlue,
      AppColorTheme.asphalt => l.settingsColorThemeAsphalt,
      AppColorTheme.racing => l.settingsColorThemeRacing,
      AppColorTheme.plum => l.settingsColorThemePlum,
    };

class ColorThemePicker extends ConsumerWidget {
  const ColorThemePicker({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final purchases = ref.watch(purchasesProvider);
    final locked = purchases.supported && !purchases.hasPro;
    final chosen = ref.watch(colorThemeProvider);
    final brightness = Theme.of(context).brightness;
    return Container(
      key: const Key('color-theme-picker'),
      padding: EdgeInsets.all(sp(5)),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: sp(3),
        children: [
          BrandText(
            l.settingsColorThemeTitle,
            style: tw(TwSize.lg, TwWeight.semibold, p.foreground),
          ),
          // A fixed tile height: an aspect ratio overflowed on narrow phones.
          GridView(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: sp(3),
              crossAxisSpacing: sp(3),
              mainAxisExtent: 140,
            ),
            children: [
              for (final theme in AppColorTheme.values)
                _Swatch(
                  label: colorThemeName(l, theme),
                  palette: theme.palette(brightness),
                  selected: theme == (locked ? AppColorTheme.classic : chosen),
                  enabled: !locked,
                  // Only a tap changes the icon, so nobody gets the
                  // system's "icon changed" notice unasked.
                  onTap: () async {
                    await ref.read(colorThemeProvider.notifier).set(theme);
                    await ref.read(appIconProvider).apply(theme);
                  },
                ),
            ],
          ),
          BrandText(
            locked ? l.settingsColorThemeLocked : l.settingsColorThemeHint,
            style: tw(TwSize.sm, TwWeight.regular, p.foregroundMuted),
          ),
        ],
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.label,
    required this.palette,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final AppPalette palette;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = palette;
    Widget dot(Color c) => Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(color: c, shape: BoxShape.circle),
    );
    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: Pressed(
        onTap: enabled ? onTap : null,
        child: Opacity(
          opacity: enabled ? 1 : 0.55,
          child: Container(
            padding: EdgeInsets.all(sp(2)),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius2xl),
              border: Border.all(
                color: selected ? p.brand : p.border,
                width: selected ? 2 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: sp(2),
              children: [
                // A tiny Garage: background, the odometer card, two tiles.
                Container(
                  height: 84,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: s.background,
                    borderRadius: BorderRadius.circular(radiusXl),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 6,
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          alignment: AlignmentDirectional.centerStart,
                          decoration: BoxDecoration(
                            color: s.hero,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Container(
                            width: 40,
                            height: 6,
                            decoration: BoxDecoration(
                              color: s.heroFigure,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Row(
                          spacing: 6,
                          children: [
                            Expanded(
                              child: Container(
                                decoration: BoxDecoration(
                                  color: s.amberFill,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                            Expanded(
                              child: Container(
                                decoration: BoxDecoration(
                                  color: s.card,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Row(
                  spacing: sp(1.5),
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tw(TwSize.sm, TwWeight.semibold, p.foreground),
                      ),
                    ),
                    dot(s.brand),
                    dot(s.amberFill),
                    dot(s.danger),
                    if (selected)
                      Icon(Ionicons.checkmarkCircle, size: 18, color: p.brand),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
