import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';

/// RN `Alert.alert(title, message)` with its single OK button.
Future<void> showAlert(BuildContext context, String title, [String? message]) =>
    showDialog<void>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(title),
        content: message == null ? null : Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(),
            child: Text(MaterialLocalizations.of(dialog).okButtonLabel),
          ),
        ],
      ),
    );

enum AlertButtonStyle { normal, cancel, destructive }

/// One button of [showAlertButtons]: RN's `AlertButton`.
class AlertButton<T> {
  const AlertButton(
    this.text,
    this.value, {
    this.style = AlertButtonStyle.normal,
  });
  final String text;
  final T value;
  final AlertButtonStyle style;
}

/// RN `Alert.alert(title, message, buttons)`. Resolves to the tapped
/// button's value, or null when dismissed.
Future<T?> showAlertButtons<T>(
  BuildContext context,
  String title,
  String? message,
  List<AlertButton<T>> buttons,
) => showDialog<T>(
  context: context,
  builder: (dialog) {
    final danger = dialog.palette.danger;
    return AlertDialog(
      title: Text(title),
      content: message == null ? null : Text(message),
      actions: [
        for (final b in buttons)
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(b.value),
            style: b.style == AlertButtonStyle.destructive
                ? TextButton.styleFrom(foregroundColor: danger)
                : null,
            child: Text(b.text),
          ),
      ],
    );
  },
);
