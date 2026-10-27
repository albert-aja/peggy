import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/core/utils/undo_snackbar.dart';

void main() {
  testWidgets(
    'Undo snackbar floats, lasts five seconds, and runs undo action',
    (tester) async {
      var undone = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showUndoSnackBar(
                  context: context,
                  message: 'Filters reset',
                  onUndo: () => undone = true,
                ),
                child: const Text('Reset'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Reset'));
      await tester.pumpAndSettle();

      final snackbar = tester.widget<SnackBar>(find.byType(SnackBar));
      expect(snackbar.behavior, SnackBarBehavior.floating);
      expect(snackbar.duration, undoSnackbarDuration);
      expect(find.text('Undo'), findsOneWidget);

      await tester.tap(find.text('Undo'));
      expect(undone, isTrue);
    },
  );
}
