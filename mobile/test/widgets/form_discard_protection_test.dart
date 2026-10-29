import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/presentation/widgets/form_discard_protection.dart';

void main() {
  group('FormDiscardProtection Tests', () {
    testWidgets('allows immediate pop when isDirty is false', (tester) async {
      bool popped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (ctx) => Scaffold(
                        appBar: AppBar(
                          leading: IconButton(
                            icon: const Icon(Icons.arrow_back),
                            onPressed: () => Navigator.maybePop(ctx),
                          ),
                        ),
                        body: const FormDiscardScope(
                          isDirty: false,
                          child: Text('Clean Form'),
                        ),
                      ),
                    ),
                  );
                  popped = true;
                },
                child: const Text('Open Page'),
              ),
            ),
          ),
        ),
      );

      // Open page
      await tester.tap(find.text('Open Page'));
      await tester.pumpAndSettle();

      expect(find.text('Clean Form'), findsOneWidget);

      // Tap back button
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();

      // No discard dialog should appear
      expect(find.text('Discard Draft?'), findsNothing);
      expect(find.text('Clean Form'), findsNothing);
      expect(popped, isTrue);
    });

    testWidgets('intercepts pop and prompts confirmation dialog when isDirty is true', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (ctx) => Scaffold(
                        appBar: AppBar(
                          leading: IconButton(
                            icon: const Icon(Icons.arrow_back),
                            onPressed: () => Navigator.maybePop(ctx),
                          ),
                        ),
                        body: const FormDiscardScope(
                          isDirty: true,
                          child: Text('Dirty Draft Form'),
                        ),
                      ),
                    ),
                  );
                },
                child: const Text('Open Dirty Page'),
              ),
            ),
          ),
        ),
      );

      // Open page
      await tester.tap(find.text('Open Dirty Page'));
      await tester.pumpAndSettle();

      expect(find.text('Dirty Draft Form'), findsOneWidget);

      // Tap back button
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();

      // Discard confirmation dialog should be displayed
      expect(find.text('Discard Draft?'), findsOneWidget);
      expect(find.text('Keep Editing'), findsOneWidget);
      expect(find.text('Discard Changes'), findsOneWidget);

      // Tap "Keep Editing" -> dialog dismisses, page remains open
      await tester.tap(find.text('Keep Editing'));
      await tester.pumpAndSettle();

      expect(find.text('Discard Draft?'), findsNothing);
      expect(find.text('Dirty Draft Form'), findsOneWidget);

      // Tap back button again
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();

      expect(find.text('Discard Draft?'), findsOneWidget);

      // Tap "Discard Changes" -> route pops
      await tester.tap(find.text('Discard Changes'));
      await tester.pumpAndSettle();

      expect(find.text('Dirty Draft Form'), findsNothing);
      expect(find.text('Open Dirty Page'), findsOneWidget);
    });

    testWidgets('respects custom title, message, and discardLabel', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (ctx) => Scaffold(
                        appBar: AppBar(
                          leading: IconButton(
                            icon: const Icon(Icons.arrow_back),
                            onPressed: () => Navigator.maybePop(ctx),
                          ),
                        ),
                        body: const FormDiscardScope(
                          isDirty: true,
                          title: 'Discard Custom Split?',
                          message: 'Custom message about bill data loss.',
                          discardLabel: 'Drop Bill',
                          keepEditingLabel: 'Stay Here',
                          child: Text('Custom Dirty Page'),
                        ),
                      ),
                    ),
                  );
                },
                child: const Text('Open Custom Page'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Custom Page'));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();

      expect(find.text('Discard Custom Split?'), findsOneWidget);
      expect(find.text('Custom message about bill data loss.'), findsOneWidget);
      expect(find.text('Drop Bill'), findsOneWidget);
      expect(find.text('Stay Here'), findsOneWidget);

      await tester.tap(find.text('Drop Bill'));
      await tester.pumpAndSettle();

      expect(find.text('Custom Dirty Page'), findsNothing);
    });
  });
}
