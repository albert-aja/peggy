import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:peggy/data/models/bill_split.dart';
import 'package:peggy/domain/services/bill_splitter_service.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('BillSplitterService Calculation & Debt Minimization Tests', () {
    late BillSplitterService service;

    setUp(() {
      service = BillSplitterService();
    });

    test('Itemized dining split distributes 11% PPN and 5% service charge proportionally', () {
      final session = BillSplitSession(
        id: 'session_dining',
        userId: 'test_user',
        title: 'Sushi Tei Grand Indonesia',
        date: DateTime.now(),
        hostName: 'Alex',
        splitMethod: SplitMethod.itemized,
        taxConfig: const TaxAndServiceConfig(
          taxPercent: 11.0,
          servicePercent: 5.0,
          distributionMethod: TaxDistributionMethod.proportional,
          roundingRule: BillRoundingRule.none,
        ),
        participants: const [
          BillParticipant(id: 'p_alex', name: 'Alex', paidUpfront: 300000.0),
          BillParticipant(id: 'p_sarah', name: 'Sarah', paidUpfront: 0.0),
        ],
        items: const [
          BillItem(
            id: 'item_1',
            name: 'Salmon Set',
            price: 100000.0,
            assignedParticipantIds: ['p_alex'],
          ),
          BillItem(
            id: 'item_2',
            name: 'Wagyu Don',
            price: 200000.0,
            assignedParticipantIds: ['p_sarah'],
          ),
        ],
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final calculated = service.calculateSplit(session);

      // Subtotal = 300,000
      expect(calculated.subtotal, 300000.0);

      // Service 5% = 15,000
      expect(calculated.serviceTotal, 15000.0);

      // Tax 11% on (Subtotal + Service: 315,000) = 34,650
      expect(calculated.taxTotal, 34650.0);

      // Grand total = 300,000 + 15,000 + 34,650 = 349,650
      expect(calculated.grandTotal, 349650.0);

      // Alex weight: 100k / 300k = 1/3
      // Sarah weight: 200k / 300k = 2/3
      final alexShare = calculated.shares.firstWhere((s) => s.participantId == 'p_alex');
      final sarahShare = calculated.shares.firstWhere((s) => s.participantId == 'p_sarah');

      expect(alexShare.itemsSubtotal, 100000.0);
      expect(alexShare.serviceShare, 5000.0);
      expect(alexShare.taxShare, 11550.0);
      expect(alexShare.finalShare, 116550.0);

      expect(sarahShare.itemsSubtotal, 200000.0);
      expect(sarahShare.serviceShare, 10000.0);
      expect(sarahShare.taxShare, 23100.0);
      expect(sarahShare.finalShare, 233100.0);

      // Sum of shares equals grand total
      expect((alexShare.finalShare + sarahShare.finalShare), calculated.grandTotal);
    });

    test('Multi-payer support handles multiple people paying upfront and minimises transfers', () {
      final session = BillSplitSession(
        id: 'session_villa',
        userId: 'test_user',
        title: 'Villa Stay',
        date: DateTime.now(),
        hostName: 'Alex',
        splitMethod: SplitMethod.equal,
        taxConfig: const TaxAndServiceConfig(
          taxPercent: 0.0,
          servicePercent: 0.0,
        ),
        participants: const [
          BillParticipant(id: 'p_alex', name: 'Alex', paidUpfront: 1500000.0),
          BillParticipant(id: 'p_sarah', name: 'Sarah', paidUpfront: 500000.0),
          BillParticipant(id: 'p_budi', name: 'Budi', paidUpfront: 0.0),
          BillParticipant(id: 'p_dewi', name: 'Dewi', paidUpfront: 0.0),
        ],
        items: const [
          BillItem(id: 'i1', name: 'Villa Booking', price: 2000000.0),
        ],
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final calculated = service.calculateSplit(session);

      expect(calculated.grandTotal, 2000000.0);
      expect(calculated.totalPaidUpfront, 2000000.0);

      // Minimized debts:
      // Budi owes Alex 500,000
      // Dewi owes Alex 500,000
      // Sarah owes 0, so no transfers involving Sarah
      expect(calculated.settlementDebts.length, 2);

      final budiDebt = calculated.settlementDebts.firstWhere((d) => d.fromParticipantId == 'p_budi');
      expect(budiDebt.toParticipantId, 'p_alex');
      expect(budiDebt.amount, 500000.0);
      expect(budiDebt.qrisPayload?.isNotEmpty, true);

      final dewiDebt = calculated.settlementDebts.firstWhere((d) => d.fromParticipantId == 'p_dewi');
      expect(dewiDebt.toParticipantId, 'p_alex');
      expect(dewiDebt.amount, 500000.0);
    });

    test('Nearest 1000 rounding rounds shares to clean nominal notes', () {
      final session = BillSplitSession(
        id: 'session_rounding',
        userId: 'test_user',
        title: 'Street Food',
        date: DateTime.now(),
        hostName: 'Alex',
        splitMethod: SplitMethod.equal,
        taxConfig: const TaxAndServiceConfig(
          taxPercent: 0.0,
          servicePercent: 0.0,
          roundingRule: BillRoundingRule.nearest1000,
        ),
        participants: const [
          BillParticipant(id: 'p1', name: 'User 1'),
          BillParticipant(id: 'p2', name: 'User 2'),
          BillParticipant(id: 'p3', name: 'User 3'),
        ],
        items: const [
          BillItem(id: 'i1', name: 'Food', price: 100000.0), // 33,333.33 each
        ],
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final calculated = service.calculateSplit(session);
      for (final share in calculated.shares) {
        // 33,333.33 rounded to nearest 1000 is 33,000.0
        expect(share.finalShare, 33000.0);
      }
    });
  });
}
