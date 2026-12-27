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
        spacing: 12,
        children: [
          for (final MapEntry(key: code, value: name) in languageNames.entries)
            _row(p, ref, code, name, code == current),
        ],
      ),
    );
  }

  Widget _row(AppPalette p, WidgetRef ref, String code, String name, bool on) =>
      Semantics(
        inMutuallyExclusiveGroup: true,
        checked: on,
        label: name,
        child: Pressed(
          opacity: 0.7,
          onTap: () => ref.read(languageProvider.notifier).set(code),
          // App UI design: a card per language; the chosen one is outlined.
          child: Container(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 16, 18, 16),
            decoration: BoxDecoration(
              color: p.card,
              border: Border.all(
                color: on ? p.brand : const Color(0x00000000),
                width: 2,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: ExcludeSemantics(
              child: Row(
                spacing: sp(3),
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [
                        Text(
                          name,
                          style: tw(
                            TwSize.lg,
                            TwWeight.bold,
                            p.foreground,
                          ).copyWith(fontSize: 20),
                        ),
                        Text(
                          _sublabels[code]!,
                          style: tw(TwSize.sm, TwWeight.regular, p.foreground),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: on ? p.brand : null,
                      border: on
                          ? null
                          : Border.all(color: p.foregroundMuted, width: 2),
                    ),
                    child: on
                        ? Icon(Ionicons.checkmark, size: 18, color: p.onBrand)
                        : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}
