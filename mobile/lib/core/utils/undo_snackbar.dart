import 'package:flutter/material.dart';

const undoSnackbarDuration = Duration(seconds: 5);

void showUndoSnackBar({
  required BuildContext context,
  required String message,
  required VoidCallback onUndo,
}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      behavior: SnackBarBehavior.floating,
      duration: undoSnackbarDuration,
      action: SnackBarAction(label: 'Undo', onPressed: onUndo),
    ),
  );
}
