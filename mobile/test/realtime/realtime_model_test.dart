import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/data/models/realtime_models.dart';

void main() {
  group('RealtimeNotificationEvent Tests', () {
    test('JSON roundtrip serialization', () {
      final now = DateTime.now();
      final event = RealtimeNotificationEvent(
        id: 'evt-101',
        type: 'TOAST',
        title: 'New Transaction',
        content: 'Rp 50,000 paid at Starbucks',
        category: 'TRANSACTION',
        priority: 'HIGH',
        deepLink: 'peggy://tx/123',
        data: {'amount': 50000},
        timestamp: now,
      );

      final json = event.toJson();
      expect(json['id'], 'evt-101');
      expect(json['type'], 'TOAST');
      expect(json['category'], 'TRANSACTION');
      expect(json['priority'], 'HIGH');

      final reconstructed = RealtimeNotificationEvent.fromJson(json);
      expect(reconstructed.id, 'evt-101');
      expect(reconstructed.title, 'New Transaction');
      expect(reconstructed.content, 'Rp 50,000 paid at Starbucks');
      expect(reconstructed.category, 'TRANSACTION');
      expect(reconstructed.priority, 'HIGH');
      expect(reconstructed.deepLink, 'peggy://tx/123');
    });

    test('Fallback defaults on empty JSON', () {
      final event = RealtimeNotificationEvent.fromJson({});
      expect(event.type, 'TOAST');
      expect(event.title, 'Peggy Notification');
      expect(event.category, 'SYSTEM');
      expect(event.priority, 'NORMAL');
    });
  });

  group('CollaboratorPresence Tests', () {
    test('Status parsing and label', () {
      expect(CollaboratorStatus.fromString('ONLINE'), CollaboratorStatus.online);
      expect(CollaboratorStatus.fromString('TYPING'), CollaboratorStatus.typing);
      expect(CollaboratorStatus.fromString('IDLE'), CollaboratorStatus.idle);
      expect(CollaboratorStatus.fromString('OFFLINE'), CollaboratorStatus.offline);
      expect(CollaboratorStatus.fromString(null), CollaboratorStatus.online);

      expect(CollaboratorStatus.typing.label, 'Typing...');
      expect(CollaboratorStatus.online.label, 'Online');
    });

    test('JSON serialization & copyWith', () {
      final now = DateTime.now();
      final presence = CollaboratorPresence(
        userId: '42',
        userName: 'Alex',
        avatarUrl: 'https://avatar.url/alex.png',
        pocketId: 'pocket-99',
        status: CollaboratorStatus.online,
        action: 'Viewing pocket',
        lastActiveTime: now,
      );

      final json = presence.toJson();
      expect(json['userId'], '42');
      expect(json['userName'], 'Alex');
      expect(json['status'], 'ONLINE');

      final restored = CollaboratorPresence.fromJson(json);
      expect(restored.userId, '42');
      expect(restored.userName, 'Alex');
      expect(restored.status, CollaboratorStatus.online);

      final updated = restored.copyWith(
        status: CollaboratorStatus.typing,
        action: 'Allocating Rp 100,000',
      );
      expect(updated.status, CollaboratorStatus.typing);
      expect(updated.action, 'Allocating Rp 100,000');
      expect(updated.userName, 'Alex');
    });
  });
}
