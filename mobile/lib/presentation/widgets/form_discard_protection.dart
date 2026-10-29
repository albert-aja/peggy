import 'package:flutter/material.dart';

/// Displays a standardized modal confirmation dialog when the user attempts
/// to exit a screen or modal sheet with uncommitted/unsaved changes.
///
/// Returns [true] if the user explicitly confirms discarding draft changes,
/// or [false] if the user chooses to keep editing.
Future<bool> showDiscardDraftDialog(
  BuildContext context, {
  String? title,
  String? message,
  String? discardLabel,
  String? keepEditingLabel,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) {
      final isDark = Theme.of(ctx).brightness == Brightness.dark;
      return AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: isDark ? const Color(0xFF1E222D) : Colors.white,
        titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
        contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        actionsPadding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.amber.withOpacity(0.18),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.warning_amber_rounded,
                color: Colors.amber,
                size: 26,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title ?? 'Discard Draft?',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          message ??
              'You have uncommitted changes. If you leave now, all your entered data will be discarded.',
          style: TextStyle(
            fontSize: 14,
            height: 1.4,
            color: isDark ? Colors.grey[300] : Colors.grey[700],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              keepEditingLabel ?? 'Keep Editing',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.grey[300] : Colors.grey[800],
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              discardLabel ?? 'Discard Changes',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      );
    },
  );

  return result ?? false;
}

/// A scope wrapper widget that intercepts physical back buttons, OS gesture navigations,
/// and app bar pops using Flutter's modern [PopScope] API when [isDirty] is true.
class FormDiscardScope extends StatelessWidget {
  final Widget child;
  final bool isDirty;
  final String? title;
  final String? message;
  final String? discardLabel;
  final String? keepEditingLabel;
  final VoidCallback? onDiscardConfirmed;

  const FormDiscardScope({
    super.key,
    required this.child,
    required this.isDirty,
    this.title,
    this.message,
    this.discardLabel,
    this.keepEditingLabel,
    this.onDiscardConfirmed,
  });

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !isDirty,
      onPopInvokedWithResult: (bool didPop, dynamic result) async {
        if (didPop) return;

        final shouldDiscard = await showDiscardDraftDialog(
          context,
          title: title,
          message: message,
          discardLabel: discardLabel,
          keepEditingLabel: keepEditingLabel,
        );

        if (shouldDiscard && context.mounted) {
          onDiscardConfirmed?.call();
          Navigator.of(context).pop(result);
        }
      },
      child: child,
    );
  }
}
