import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/data/models/bill_split.dart';
import 'package:peggy/domain/services/dynamic_qris_generator_service.dart';
import 'package:peggy/domain/services/qris_parser.dart';

void main() {
  group('DynamicQrisGeneratorService Tests', () {
    late DynamicQrisGeneratorService service;

    setUp(() {
      service = DynamicQrisGeneratorService();
    });

    test('generateDynamicQris produces valid ASPI QRIS 2.0 dynamic payload', () {
      final res = service.generateDynamicQris(
        amount: 156600.0,
        merchantName: 'Sushi Tei Plaza Indonesia',
        merchantCity: 'JAKARTA',
        postalCode: '10310',
        acquirerCode: 'BCA',
        billNumber: 'BILL-98214',
      );

      expect(res.amount, 156600.0);
      expect(res.rawQris.isNotEmpty, true);
      expect(res.crc16.length, 4);
      expect(res.isValid, true);

      // Verify EMVCo tags
      expect(res.tlvTags['00'], '01'); // Version
      expect(res.tlvTags['01'], '12'); // Dynamic QRIS
      expect(res.tlvTags['52'], '5812'); // Restaurants / Dining
      expect(res.tlvTags['53'], '360'); // IDR currency
      expect(res.tlvTags['54'], '156600.00'); // Amount with 2 decimal places
      expect(res.tlvTags['58'], 'ID'); // Country code
      expect(res.tlvTags['60'], 'JAKARTA'); // City
      expect(res.tlvTags['61'], '10310'); // Postal code
    });

    test('CRC16-CCITT algorithm computes correct checksum matching verification', () {
      const payload = '00020101021226590013COM.PEGGY.PAY0115ID10200392019400203UMI5204581253033605409156600.005802ID5925SUSHI TEI PLAZA INDONESIA6007JAKARTA61051031062250110BILL-982140511PEGGY-SPLIT0705PEG016304';
      final crc = DynamicQrisGeneratorService.calculateCrc16(payload);
      expect(crc.length, 4);

      final fullQris = '$payload$crc';
      expect(DynamicQrisGeneratorService.verifyCrc16(fullQris), true);

      // Mutated checksum fails verification
      final corruptQris = '${payload}0000';
      expect(DynamicQrisGeneratorService.verifyCrc16(corruptQris), false);
    });

    test('QrisParser interop: parseQris extracts dynamic tags and amount accurately', () {
      final res = service.generateDynamicQris(
        amount: 87500.0,
        merchantName: 'Kopi Kenangan Senopati',
        merchantCity: 'JAKARTA',
        acquirerCode: 'GOPAY',
        billNumber: 'KENANGAN-01',
      );

      final parsed = QrisParser.parseQris(res.rawQris);

      expect(parsed.isValid, true);
      expect(parsed.isDynamic, true);
      expect(parsed.isStatic, false);
      expect(parsed.amount, 87500.0);
      expect(parsed.countryCode, 'ID');
      expect(parsed.currency, 'IDR');
      expect(parsed.merchantCity, 'JAKARTA');
    });

    test('inspectTlvTags returns detailed human-readable descriptors', () {
      final res = service.generateDynamicQris(
        amount: 250000.0,
        merchantName: 'Bandung Cafe',
        acquirerCode: 'MANDIRI',
      );

      final tags = service.inspectTlvTags(res.rawQris);
      expect(tags.isNotEmpty, true);

      final tag01 = tags.firstWhere((t) => t.tag == '01');
      expect(tag01.name, 'Point of Initiation Method');
      expect(tag01.value, '12');

      final tag54 = tags.firstWhere((t) => t.tag == '54');
      expect(tag54.name, 'Transaction Amount');
      expect(tag54.value, '250000.00');
    });

    test('generateWhatsAppShareText formats clean Indonesian receipt message', () {
      final session = BillSplitSession(
        id: 'test_session',
        userId: 'user_1',
        title: 'Sushi Tei Dinner',
        date: DateTime(2026, 10, 24, 19, 30),
        hostName: 'Alex',
        currency: 'IDR',
        taxConfig: const TaxAndServiceConfig(taxPercent: 11.0, servicePercent: 5.0),
        items: const [
          BillItem(
            id: 'item_1',
            name: 'Wagyu Beef Don',
            price: 135000.0,
            assignedParticipantIds: ['p_sarah'],
          ),
        ],
        participants: const [
          BillParticipant(id: 'p_alex', name: 'Alex', paidUpfront: 156600.0),
          BillParticipant(id: 'p_sarah', name: 'Sarah', phone: '+628123456789'),
        ],
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final debt = const SettlementDebt(
        id: 'debt_1',
        fromParticipantId: 'p_sarah',
        fromName: 'Sarah',
        toParticipantId: 'p_alex',
        toName: 'Alex',
        amount: 156600.0,
      );

      final text = service.generateWhatsAppShareText(
        session: session,
        participant: session.participants[1],
        debt: debt,
        qrisPayload: '000201010212...6304ABCD',
      );

      expect(text.contains('Peggy Bill Split: Sushi Tei Dinner'), true);
      expect(text.contains('Sarah'), true);
      expect(text.contains('Alex'), true);
      expect(text.contains('TOTAL TO TRANSFER: Rp 156.600'), true);
      expect(text.contains('000201010212...6304ABCD'), true);
    });
  });
}
