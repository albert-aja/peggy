import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/domain/services/realtime_service.dart';
import 'package:peggy/presentation/screens/realtime_playground_screen.dart';
import 'package:peggy/presentation/widgets/collaborator_presence_bar.dart';
import 'package:peggy/presentation/widgets/realtime_toast_overlay.dart';

void main() {
  group('Realtime Widgets Tests', () {
    testWidgets('RealtimeToastOverlay displays incoming toast and dismisses',
        (tester) async {
      final service = RealtimeService.custom();

      await tester.pumpWidget(
        MaterialApp(
          home: RealtimeToastOverlay(
            service: service,
            child: const Scaffold(
              body: Center(child: Text('Main Content')),
            ),
          ),
        ),
      );

      expect(find.text('Main Content'), findsOneWidget);
      expect(find.text('Live Alert Title'), findsNothing);

      // Trigger toast
      service.simulateIncomingToast(
        title: 'Live Alert Title',
        content: 'Transaction Rp 150,000 processed',
        category: 'TRANSACTION',
      );

      await tester.pumpAndSettle();

      expect(find.text('Live Alert Title'), findsOneWidget);
      expect(find.text('Transaction Rp 150,000 processed'), findsOneWidget);
      expect(find.text('TRANSACTION'), findsOneWidget);

      // Dismiss via close button
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Live Alert Title'), findsNothing);
      service.dispose();
    });

    testWidgets('CollaboratorPresenceBar displays count, avatars, and typing indicator',
        (tester) async {
      final service = RealtimeService.custom();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CollaboratorPresenceBar(
              pocketId: 'pocket-1',
              service: service,
            ),
          ),
        ),
      );

      expect(find.text('Live Presence Ready'), findsOneWidget);

      // Add 2 collaborators
      service.simulateCollaboratorJoin(
        userId: '101',
        userName: 'Alice',
        pocketId: 'pocket-1',
      );
      service.simulateCollaboratorJoin(
        userId: '102',
        userName: 'Bob',
        pocketId: 'pocket-1',
      );

      await tester.pumpAndSettle();

      expect(find.text('2 collaborators in pocket'), findsOneWidget);
      expect(find.text('A'), findsOneWidget);
      expect(find.text('B'), findsOneWidget);
      expect(find.textContaining('is typing'), findsNothing);

      // Bob starts typing
      service.simulateCollaboratorTyping(
        userId: '102',
        isTyping: true,
        action: 'is editing envelope',
      );

      await tester.pump();

      expect(find.textContaining('Bob is editing envelope'), findsOneWidget);

      service.dispose();
    });

    testWidgets('RealtimePlaygroundScreen mounts and triggers test actions',
        (tester) async {
      final service = RealtimeService.custom();

      await tester.pumpWidget(
        MaterialApp(
          home: RealtimePlaygroundScreen(service: service),
        ),
      );

      expect(find.text('WebSocket Real-Time'), findsOneWidget);
      expect(find.text('Peggy Real-Time Gateway'), findsOneWidget);
      expect(find.text('Transaction Recorded Alert'), findsOneWidget);

      // Tap Send Toast button on first tile
      await tester.tap(find.text('Send Toast').first);
      await tester.pumpAndSettle();

      expect(find.text('New Expense Recorded'), findsOneWidget);

      // Scroll and tap Join Sarah button
      final joinButton = find.text('Join Sarah');
      await tester.scrollUntilVisible(joinButton, 200.0);
      await tester.tap(joinButton);
      await tester.pumpAndSettle();

      expect(service.activeCollaborators.value.length, 2);
      expect(service.activeCollaborators.value.any((c) => c.userName == 'Sarah'), isTrue);

      service.dispose();
    });
  });
}
