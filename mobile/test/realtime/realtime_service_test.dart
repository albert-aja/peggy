import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/data/models/realtime_models.dart';
import 'package:peggy/domain/services/realtime_service.dart';

void main() {
  late RealtimeService service;

  setUp(() {
    service = RealtimeService.custom();
  });

  tearDown(() {
    service.dispose();
  });

  group('RealtimeService Tests', () {
    test('Simulate toast emits to ValueNotifier and Stream', () async {
      expect(service.latestToastEvent.value, isNull);

      RealtimeNotificationEvent? streamedEvent;
      final sub = service.onEventReceived.listen((evt) {
        streamedEvent = evt;
      });

      service.simulateIncomingToast(
        title: 'New Transaction',
        content: 'Rp 25,000 paid at Lawson',
        category: 'TRANSACTION',
        priority: 'HIGH',
      );

      expect(service.latestToastEvent.value, isNotNull);
      expect(service.latestToastEvent.value!.title, 'New Transaction');
      expect(service.latestToastEvent.value!.category, 'TRANSACTION');

      // Wait a tick for stream
      await Future.delayed(const Duration(milliseconds: 10));
      expect(streamedEvent, isNotNull);
      expect(streamedEvent!.title, 'New Transaction');

      // Test dismiss
      service.dismissToast();
      expect(service.latestToastEvent.value, isNull);

      await sub.cancel();
    });

    test('Collaborator Join, Typing, and Leave transitions', () {
      service.joinPocketRoom('10', userId: '1', userName: 'Alice');

      expect(service.activeCollaborators.value.length, 1);
      expect(service.activeCollaborators.value.first.userName, 'Alice');

      // Second user joins
      service.simulateCollaboratorJoin(
        userId: '2',
        userName: 'Bob',
        pocketId: '10',
      );

      expect(service.activeCollaborators.value.length, 2);
      expect(service.activeCollaborators.value.any((c) => c.userName == 'Bob'), isTrue);

      // Bob starts typing
      service.simulateCollaboratorTyping(
        userId: '2',
        isTyping: true,
        action: 'Allocating funds...',
      );

      final bob = service.activeCollaborators.value.firstWhere((c) => c.userId == '2');
      expect(bob.status, CollaboratorStatus.typing);
      expect(bob.action, 'Allocating funds...');

      // Bob leaves
      service.simulateCollaboratorLeave('2');
      expect(service.activeCollaborators.value.length, 1);
      expect(service.activeCollaborators.value.any((c) => c.userId == '2'), isFalse);
    });

    test('Leave pocket resets state', () {
      service.joinPocketRoom('99', userId: '1', userName: 'Alice');
      expect(service.activeCollaborators.value.isNotEmpty, isTrue);

      service.leavePocketRoom('99', userId: '1');
      expect(service.activeCollaborators.value.isEmpty, isTrue);
    });
  });
}
