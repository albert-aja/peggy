import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/datasources/local/local_support_ticket_repository.dart';
import 'package:peggy/data/models/support_ticket.dart';
import 'package:peggy/domain/services/support_service.dart';
import 'package:peggy/presentation/screens/faq_bot_screen.dart';
import 'package:peggy/presentation/screens/live_support_chat_screen.dart';
import 'package:peggy/presentation/screens/support_center_screen.dart';
import 'package:peggy/presentation/screens/support_ticket_screen.dart';
import 'package:peggy/presentation/screens/ticket_detail_screen.dart';
import 'package:peggy/presentation/widgets/voice_support_call_sheet.dart';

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
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    dotenv.loadFromString(
      envString:
          'SUPABASE_URL=https://mock.supabase.co\nSUPABASE_ANON_KEY=mock-anon-key\nAPI_BASE_URL=http://localhost:8080\n',
    );
  });

  group('Support Presentation Layer Widget Tests', () {
    late MockSupportTicketRepository repo;
    late SupportService service;

    setUp(() async {
      repo = MockSupportTicketRepository();
      service = SupportService(ticketRepo: repo);
      service.enableSimulatedDelays = false;
      await service.init('widget-test-user');
    });

    tearDown(() {
      service.cancelAllTimers();
    });

    testWidgets('SupportCenterScreen renders search, 4 support channels, and FAQs', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: SupportCenterScreen(supportService: service),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Verify Screen Header
      expect(find.text('Call Center & Support'), findsOneWidget);
      expect(find.text('How can we help you today?'), findsOneWidget);

      // Verify 4 Direct Channels
      expect(find.text('AI FAQ Bot'), findsOneWidget);
      expect(find.text('Live Chat'), findsOneWidget);
      expect(find.text('Voice Hotline'), findsOneWidget);
      expect(find.text('Support Tickets'), findsOneWidget);

      // Verify FAQ Section
      expect(find.text('Frequently Asked Questions'), findsOneWidget);
      expect(find.textContaining('Why is my QRIS payment showing as pending'), findsOneWidget);

      // Verify Hotline Callout
      expect(find.text('24/7 Priority Hotline'), findsOneWidget);
      expect(find.text('Call Now'), findsOneWidget);
    });

    testWidgets('SupportTicketScreen displays filters and New Ticket button', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: SupportTicketScreen(supportService: service),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Support Tickets'), findsOneWidget);
      expect(find.text('All'), findsOneWidget);
      expect(find.text('Submitted'), findsOneWidget);
      expect(find.text('In Progress'), findsOneWidget);
      expect(find.text('Resolved'), findsOneWidget);
      expect(find.text('New Ticket'), findsOneWidget);
      expect(find.text('No Support Tickets Found'), findsOneWidget);
    });

    testWidgets('TicketDetailScreen renders messages, ticket details, and reply input', (tester) async {
      final ticket = await service.createTicket(
        title: 'E-statement Mismatch',
        description: 'Maybank statement did not match pocket balance',
        category: TicketCategory.transaction,
        priority: TicketPriority.high,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: TicketDetailScreen(
            ticketId: ticket.id,
            supportService: service,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text(ticket.ticketNumber), findsOneWidget);
      expect(find.text('E-statement Mismatch'), findsOneWidget);
      expect(find.text('Maybank statement did not match pocket balance'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
    });

    testWidgets('LiveSupportChatScreen renders specialist profile and messages', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: LiveSupportChatScreen(supportService: service),
        ),
      );
      await tester.pump(); // Start connection
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Clara S.'), findsOneWidget);
      expect(find.text('End Chat'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);

      service.endLiveChat();
      await tester.pump();
    });

    testWidgets('FaqBotScreen renders AI bot greeting and suggestion chips', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: FaqBotScreen(supportService: service),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Peggy AI Assistant'), findsOneWidget);
      expect(find.textContaining('How can I assist you with your finances'), findsOneWidget);
      expect(find.text('QRIS Payment Pending'), findsOneWidget);
      expect(find.text('Safe-To-Spend Calculation'), findsOneWidget);
    });

    testWidgets('VoiceSupportCallSheet renders hotline interface and call controls', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () => VoiceSupportCallSheet.show(ctx, service),
                child: const Text('Open Hotline'),
              ),
            ),
          ),
        ),
      );

      // Open Sheet
      await tester.tap(find.text('Open Hotline'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Peggy 24/7 Hotline'), findsOneWidget);
      expect(find.text('1500-73449 (Toll-Free Priority)'), findsOneWidget);
      expect(find.byIcon(Icons.call_end), findsOneWidget);
      expect(find.byIcon(Icons.dialpad), findsOneWidget);

      service.endVoiceCall();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    });
  });
}
