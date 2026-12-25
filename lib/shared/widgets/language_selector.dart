// Port of legacy-rn/src/components/language-selector.tsx: every supported
// language under its own name, the active one checked. Selecting one saves
// it and mirrors it into the settings table (`LanguageController.set`).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/ionicons.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import 'tw.dart';

/// Legacy `LANGUAGE_NAMES`, in legacy `SUPPORTED_LANGUAGES` order: each
/// language in its own script.
const languageNames = {
  'en': 'English',
  'es': 'Español',
  'ar': 'العربية',
  'ru': 'Русский',
};

/// Legacy `LANGUAGE_SUBLABELS` (English, as legacy).
const _sublabels = {
  'en': 'English',
  'es': 'Spanish',
  'ar': 'Arabic · RTL',
  'ru': 'Russian',
};

class LanguageSelector extends ConsumerWidget {
  const LanguageSelector({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final current = ref.watch(languageProvider).languageCode;
    return Semantics(
      label: l.settingsLanguageSelect,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final MapEntry(key: code, value: name) in languageNames.entries)
            _row(p, ref, code, name, code == current),
        ],
      ),
    );
  }

  Widget _row(
    AppPalette p,
    WidgetRef ref,
    String code,
    String name,
    bool on,
  ) => Semantics(
    inMutuallyExclusiveGroup: true,
    checked: on,
    label: name,
    child: Pressed(
      opacity: 0.7,
      onTap: () => ref.read(languageProvider.notifier).set(code),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: sp(2), vertical: sp(3)),
        child: ExcludeSemantics(
          child: Row(
            spacing: sp(3),
            children: [
              Container(
                width: sp(9),
                height: sp(9),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: on
                      ? p.brand.withValues(alpha: 0.2)
                      : p.backgroundElevated,
                ),
                child: Icon(
                  on ? Ionicons.checkmark : Ionicons.globeOutline,
                  size: 18,
                  color: on ? p.brand : p.foregroundMuted,
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: tw(
                        TwSize.base,
                        on ? TwWeight.semibold : TwWeight.regular,
                        p.foreground,
                      ),
                    ),
                    Text(
                      _sublabels[code]!,
                      style: tw(TwSize.sm, TwWeight.regular, p.foregroundMuted),
                    ),
                  ],
                ),
              ),
              if (code == 'ar')
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: sp(2),
                    vertical: sp(0.5),
                  ),
                  decoration: BoxDecoration(
                    color: p.backgroundElevated,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'RTL',
                    style: tw(TwSize.xs, TwWeight.medium, p.foregroundMuted),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
