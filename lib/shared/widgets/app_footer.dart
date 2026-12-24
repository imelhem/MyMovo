// The footer several legacy screens repeat: a hairline, then the app name
// and version (`mt-10 px-4 pb-16`).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_version.dart';
import '../../app/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import 'tw.dart';

class AppFooter extends ConsumerWidget {
  const AppFooter({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final version = ref.watch(appVersionProvider).value ?? '0.0.0';
    final style = tw(TwSize.xs, TwWeight.regular, p.foregroundMuted);
    return Padding(
      padding: EdgeInsets.fromLTRB(sp(4), sp(10), sp(4), sp(16)),
      child: Column(
        children: [
          Container(height: 1, color: p.border),
          Padding(
            padding: EdgeInsets.only(top: sp(6), left: sp(4), right: sp(4)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: sp(4),
              children: [
                Text(l.commonAppName, style: style),
                Text(appVersionLabel(version), style: style),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
