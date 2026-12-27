// Port of legacy-rn/src/app/language.tsx.
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/language_selector.dart';
import '../../shared/widgets/screen_header.dart';
import '../../shared/widgets/tw.dart';

class LanguageScreen extends StatelessWidget {
  const LanguageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: p.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: sp(4)),
              child: ScreenHeader(
                title: l.settingsLanguageTitle,
                backTo: '/settings',
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(sp(4), sp(4), sp(4), sp(8)),
                children: [
                  Padding(
                    padding: EdgeInsets.only(bottom: sp(3)),
                    child: Text(
                      l.settingsLanguageDescription,
                      style: tw(TwSize.base, TwWeight.regular, p.foreground),
                    ),
                  ),
                  const LanguageSelector(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
