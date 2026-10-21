import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/data/datasources/local/local_support_ticket_repository.dart';
import 'package:peggy/data/models/support_ticket.dart';
import 'package:peggy/domain/services/support_service.dart';

class MockSupportTicketRepository implements ISupportTicketRepository {
  final Map<String, SupportTicket> _storage = {};

  @override
  Future<List<SupportTicket>> getTickets(String userId, {TicketStatus? status}) async {
    var list = _storage.values.where((t) => t.userId == userId).toList();
    if (status != null) {
      list = list.where((t) => t.status == status).toList();
    }
    return list;
  }

  @override
  Future<SupportTicket?> getTicketById(String id, String userId) async {
    final ticket = _storage[id];
    if (ticket != null && ticket.userId == userId) return ticket;
    return null;
  }

  @override
  Future<void> saveTicket(SupportTicket ticket, String userId) async {
    _storage[ticket.id] = ticket;
  }

  @override
  Future<void> saveAllTickets(List<SupportTicket> tickets, String userId) async {
    for (var t in tickets) {
      _storage[t.id] = t;
    }
  }

  @override
  Future<void> deleteTicket(String id, String userId) async {
    _storage.remove(id);
  }
}

void main() {
  group('SupportTicket Models Unit Tests', () {
    test('SupportTicket JSON serialization and roundtrip', () {
      final now = DateTime.now();
      final ticket = SupportTicket(
        id: 'ticket-1',
        ticketNumber: 'TICK-1001',
        userId: 'user-1',
        title: 'App crashed during transfer',
        description: 'Encountered error code 500 when sending to BCA',
        category: TicketCategory.pocket,
        priority: TicketPriority.urgent,
        status: TicketStatus.submitted,
        messages: [
          TicketMessage(
            id: 'msg-1',
            ticketId: 'ticket-1',
            senderId: 'user-1',
            senderName: 'Test User',
            isStaff: false,
            message: 'Please help investigate',
            timestamp: now,
          ),
        ],
        createdAt: now,
        updatedAt: now,
      );

      final json = ticket.toJson();
      expect(json['id'], 'ticket-1');
      expect(json['category'], 'pocket');
      expect(json['priority'], 'urgent');
      expect(json['status'], 'submitted');

      final reconstructed = SupportTicket.fromJson(json);
      expect(reconstructed.id, ticket.id);
      expect(reconstructed.title, ticket.title);
      expect(reconstructed.messages.length, 1);
      expect(reconstructed.messages.first.senderName, 'Test User');
    });

    test('TicketCategory and TicketPriority fallback resilience', () {
      expect(TicketCategory.fromString('unknown_category'), TicketCategory.other);
      expect(TicketPriority.fromString('invalid_priority'), TicketPriority.medium);
      expect(TicketStatus.fromString('under_review'), TicketStatus.underReview);
    });
  });

  group('SupportService Multi-Channel Support Engine Tests', () {
    late MockSupportTicketRepository mockRepo;
    late SupportService service;

    setUp(() {
      mockRepo = MockSupportTicketRepository();
      service = SupportService(ticketRepo: mockRepo);
    });

    tearDown(() {
      service.dispose();
    });

    test('Support ticket creation and retrieval', () async {
      await service.init('test-user-123');

      final ticket = await service.createTicket(
        title: 'QRIS payment deducted twice',
        description: 'Payment to Indomaret charged twice on pocket',
        category: TicketCategory.qris,
        priority: TicketPriority.high,
      );

      expect(ticket.id.isNotEmpty, isTrue);
      expect(ticket.ticketNumber.startsWith('TCK-'), isTrue);
      expect(service.tickets.length, 1);
      expect(service.tickets.first.title, 'QRIS payment deducted twice');

      // Add user reply
      await service.addReply(
        ticket.id,
        'Here is the invoice number: #INV-9892',
      );

      final updated = service.tickets.first;
      expect(updated.messages.length, 2);
      expect(updated.messages.last.message, contains('INV-9892'));
    });

    test('FAQ Knowledge Base search and helpful voting', () {
      expect(service.allFaqs.isNotEmpty, isTrue);

      final results = service.searchFaqs('safe-to-spend');
      expect(results.isNotEmpty, isTrue);
      expect(results.first.question.toLowerCase(), contains('safe-to-spend'));

      final initialVotes = results.first.helpfulVotes;
      service.voteFaq(results.first.id, true);
      final updated = service.allFaqs.firstWhere((f) => f.id == results.first.id);
      expect(updated.helpfulVotes, initialVotes + 1);
    });

    test('FAQ Bot message exchange and quick response', () async {
      expect(service.botMessages.isNotEmpty, isTrue); // greeting

      await service.sendBotMessage('What is safe to spend?');
      expect(service.botMessages.length, greaterThanOrEqualTo(3)); // greeting + user + bot response
      expect(service.botMessages.last.isUser, isFalse);
    });

    test('Voice Call Center simulator life-cycle', () {
      expect(service.callStatus, VoiceCallStatus.idle);

      service.startVoiceCall();
      expect(service.callStatus, VoiceCallStatus.dialing);

      service.toggleMute();
      expect(service.isMuted, isTrue);

      service.toggleSpeaker();
      expect(service.isSpeakerOn, isFalse);

      service.endVoiceCall();
      expect(service.callStatus, VoiceCallStatus.ended);
    });
  });
}
