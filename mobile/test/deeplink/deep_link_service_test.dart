import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/domain/models/deep_link_action.dart';
import 'package:peggy/domain/services/deep_link_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('DeepLinkService Unit Tests', () {
    late DeepLinkService service;

    setUp(() {
      service = DeepLinkService();
      service.history.clear();
    });

    test('Singleton identity check', () {
      final s1 = DeepLinkService();
      final s2 = DeepLinkService();
      expect(identical(s1, s2), isTrue);
    });

    test('Buffers pending action when navigator/context not ready', () {
      final action = DeepLinkAction.parse('peggy://pay?amount=75000');
      service.registerPendingAction(action);

      expect(service.pendingAction, isNotNull);
      expect(service.pendingAction?.amount, 75000.0);
      expect(service.history.isNotEmpty, isTrue);
      expect(service.history.first.status, DeepLinkDispatchStatus.pending);
    });

    test('Stream broadcast fires on incoming link', () async {
      DeepLinkAction? received;
      final sub = service.onLinkReceived.listen((act) {
        received = act;
      });

      await service.handleUriString('peggy://referral?code=PEGGY-STREAM');
      expect(received, isNotNull);
      expect(received?.referralCode, 'PEGGY-STREAM');

      await sub.cancel();
    });

    test('Preset samples return comprehensive core routes', () {
      final samples = service.getPresetSamples();
      expect(samples.length, greaterThanOrEqualTo(8));

      final hasQris = samples.any((s) => s.type == DeepLinkType.qrisPay);
      final hasReferral = samples.any((s) => s.type == DeepLinkType.referral);
      final hasTx = samples.any((s) => s.type == DeepLinkType.createTransaction);
      final hasGoals = samples.any((s) => s.type == DeepLinkType.viewGoal);

      expect(hasQris, isTrue);
      expect(hasReferral, isTrue);
      expect(hasTx, isTrue);
      expect(hasGoals, isTrue);
    });

    test('Records history items with bounded capacity', () {
      for (int i = 0; i < 60; i++) {
        service.registerPendingAction(
          DeepLinkAction.parse('peggy://search?q=item_$i'),
        );
      }

      expect(service.history.length, lessThanOrEqualTo(50));
      expect(service.history.first.action.searchQuery, 'item_59');
    });
  });
}
