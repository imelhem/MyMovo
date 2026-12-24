import 'package:material_ui/material_ui.dart';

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
