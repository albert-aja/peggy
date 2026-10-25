import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/presentation/widgets/step_up_auth_modal.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Widget buildTestableModal({
    double amount = 15000000.0,
    String actionDescription = 'Apple Store Purchase',
    String? pocketName = 'Main Checking',
    double thresholdAmount = 5000000.0,
    bool allowPinFallback = true,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: StepUpAuthModal(
          amount: amount,
          actionDescription: actionDescription,
          pocketName: pocketName,
          thresholdAmount: thresholdAmount,
          allowPinFallback: allowPinFallback,
        ),
      ),
    );
  }

  group('StepUpAuthModal Widget Tests', () {
    testWidgets('Renders high-value details and action description', (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestableModal());
      await tester.pumpAndSettle();

      expect(find.text('High-Value Authorization'), findsOneWidget);
      expect(find.text('Apple Store Purchase'), findsOneWidget);
      expect(find.text('Main Checking'), findsOneWidget);
      expect(find.text('Authorize with Biometrics'), findsOneWidget);
      expect(find.text('Cancel Transaction'), findsOneWidget);
    });

    testWidgets('Toggles between Biometric and PIN keypad modes', (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestableModal());
      await tester.pumpAndSettle();

      // Tap PIN toggle button
      final pinToggleBtn = find.text('Use Security Passcode / PIN instead');
      expect(pinToggleBtn, findsOneWidget);
      await tester.tap(pinToggleBtn);
      await tester.pumpAndSettle();

      // Keypad and PIN dots should now be visible
      expect(find.text('Enter 6-Digit Passcode'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
      expect(find.text('9'), findsOneWidget);

      // Tap digits 1, 2, 3
      await tester.tap(find.text('1'));
      await tester.pump();
      await tester.tap(find.text('2'));
      await tester.pump();
      await tester.tap(find.text('3'));
      await tester.pump();

      // Backspace button works
      final backspace = find.byIcon(Icons.backspace_outlined);
      expect(backspace, findsOneWidget);
      await tester.tap(backspace);
      await tester.pump();
    });

    testWidgets('Cancel button dismisses modal with false', (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      bool? dialogResult;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  dialogResult = await showModalBottomSheet<bool>(
                    context: context,
                    builder: (ctx) => const StepUpAuthModal(
                      amount: 8000000.0,
                      actionDescription: 'Test Transfer',
                      thresholdAmount: 5000000.0,
                    ),
                  );
                },
                child: const Text('Open Modal'),
              ),
            ),
          ),
        ),
      );

      // Open the modal
      await tester.tap(find.text('Open Modal'));
      await tester.pumpAndSettle();

      expect(find.text('High-Value Authorization'), findsOneWidget);

      // Tap Cancel Transaction
      await tester.ensureVisible(find.text('Cancel Transaction'));
      await tester.tap(find.text('Cancel Transaction'));
      await tester.pumpAndSettle();

      expect(find.text('High-Value Authorization'), findsNothing);
      expect(dialogResult, isFalse);
    });
  });
}
