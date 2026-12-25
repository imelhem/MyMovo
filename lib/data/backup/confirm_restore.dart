// Port of legacy-rn/src/backup/confirm-restore.ts: choose the restore mode,
// then confirm twice. Null means the user backed out at any step.
import 'package:material_ui/material_ui.dart';

import '../../l10n/gen/app_localizations.dart';
import '../../shared/alert.dart';
import 'types.dart';

Future<RestoreMode?> confirmBackupRestore(
  BuildContext context,
  String name,
) async {
  final l = AppLocalizations.of(context);
  final mode = await showAlertButtons<RestoreMode?>(
    context,
    l.backupImportTitle,
    l.backupImportChooseMode(name),
    [
      AlertButton(l.commonCancel, null, style: AlertButtonStyle.cancel),
      AlertButton(l.backupImportMerge, RestoreMode.merge),
      AlertButton(
        l.backupImportReplace,
        RestoreMode.replace,
        style: AlertButtonStyle.destructive,
      ),
    ],
  );
  if (mode == null) return null;
  final detail = mode == RestoreMode.merge
      ? l.backupImportMergeConfirm
      : l.backupImportReplaceConfirm;
  for (final last in [false, true]) {
    if (!context.mounted) return null;
    final accepted = await showAlertButtons<bool>(
      context,
      last ? l.backupImportFinalConfirm : l.backupImportConfirmMode,
      '$name\n\n$detail',
      [
        AlertButton(l.commonCancel, false, style: AlertButtonStyle.cancel),
        AlertButton(
          last ? l.backupImportConfirm : l.backupImportContinue,
          true,
          style: mode == RestoreMode.replace
              ? AlertButtonStyle.destructive
              : AlertButtonStyle.normal,
        ),
      ],
    );
    if (accepted != true) return null;
  }
  return mode;
}
