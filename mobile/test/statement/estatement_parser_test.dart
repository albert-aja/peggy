import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/services/estatement_parser_service.dart';

void main() {
  late EStatementParserService parser;

  setUp(() {
    parser = EStatementParserService();
  });

  group('EStatementParserService Delimited (CSV)', () {
    test('Parses Mandiri Livin CSV statement with separate debit and credit', () {
      const csv = '''
Tanggal Transaksi,Keterangan,No. Referensi,Debit,Kredit,Saldo
10/10/2026,GAJI BULANAN PT TEKNOLOGI,REF9012,0.00,12500000.00,15000000.00
12/10/2026,QRIS STARBUCKS RESERVE,REF9013,68000.00,0.00,14932000.00
13/10/2026,TAGIHAN LISTRIK PLN,REF9014,350000.00,0.00,14582000.00
''';

      final result = parser.parse(csv);

      expect(result.rows.length, 3);
      expect(result.bankName, 'Bank Mandiri');

      // Row 1: Gaji (Credit / Income)
      expect(result.rows[0].type, TransactionType.income);
      expect(result.rows[0].amount, 12500000.0);
      expect(result.rows[0].categoryId, 'salary');
      expect(result.rows[0].referenceNo, 'REF9012');

      // Row 2: Starbucks (Debit / Expense)
      expect(result.rows[1].type, TransactionType.expense);
      expect(result.rows[1].amount, 68000.0);
      expect(result.rows[1].categoryId, 'food');

      // Row 3: PLN (Debit / Expense)
      expect(result.rows[2].type, TransactionType.expense);
      expect(result.rows[2].amount, 350000.0);
      expect(result.rows[2].categoryId, 'utilities');

      expect(result.totalCredit, 12500000.0);
      expect(result.totalDebit, 418000.0);
    });

    test('Parses BRI CSV statement with Debet and Kredit', () {
      const csv = '''
Tanggal,Uraian Transaksi,No. Referensi,Debet,Kredit,Saldo
08/10/2026,TRANSFER BRIMO DARI KELUARGA,BR881,0,500000.00,3500000.00
09/10/2026,BELANJA ALFAMART CONDOMINIUM,BR882,42000.00,0,3458000.00
12/10/2026,TIKET KERETA KAI ACCESS,BR883,185000.00,0,3273000.00
''';

      final result = parser.parse(csv);

      expect(result.rows.length, 3);
      expect(result.bankName, 'BRI');

      expect(result.rows[0].type, TransactionType.income);
      expect(result.rows[0].amount, 500000.0);

      expect(result.rows[1].type, TransactionType.expense);
      expect(result.rows[1].amount, 42000.0);
      expect(result.rows[1].categoryId, 'food');

      expect(result.rows[2].type, TransactionType.expense);
      expect(result.rows[2].amount, 185000.0);
      expect(result.rows[2].categoryId, 'transport');
    });

    test('Parses BCA CSV with Amount and CR/DB indicators', () {
      const csv = '''
Tanggal,Keterangan,Cabang,Nominal,Tipe,Saldo
14/10/2026,TRSF E-BANKING CR DARI ALBERT,0000,1000000.00,CR,11000000.00
15/10/2026,QRIS KOPI KENANGAN SENAYAN,0000,32000.00,DB,10968000.00
16/10/2026,BIAYA ADM BULANAN,0000,15000.00,DB,10953000.00
''';

      final result = parser.parse(csv);

      expect(result.rows.length, 3);
      expect(result.bankName, 'BCA');

      expect(result.rows[0].type, TransactionType.income);
      expect(result.rows[0].amount, 1000000.0);

      expect(result.rows[1].type, TransactionType.expense);
      expect(result.rows[1].amount, 32000.0);
      expect(result.rows[1].categoryId, 'food');

      expect(result.rows[2].type, TransactionType.expense);
      expect(result.rows[2].amount, 15000.0);
      expect(result.rows[2].categoryId, 'other');
    });
  });

  group('EStatementParserService Freeform Text (KlikBCA / Mobile Paste)', () {
    test('Parses KlikBCA text lines with CR/DB and running balance', () {
      const text = '''
01/10  SALDO AWAL                                          10,000,000.00
02/10  TRSF E-BANKING CR 0210/FTSCY/WS95011    500,000.00 CR 10,500,000.00
05/10  QRIS 0001020304 KOPI KENANGAN JAKARTA    32,000.00 DB 10,468,000.00
11/10  SPBU PERTAMINA KUNINGAN                 100,000.00 DB 10,313,500.00
15/10  BIAYA ADM BULANAN                        15,000.00 DB 10,048,500.00
SALDO AKHIR                                                10,048,500.00
''';

      final result = parser.parse(text);

      expect(result.rows.length, 4);
      expect(result.bankName, 'BCA');

      // Row 1: Transfer In
      expect(result.rows[0].type, TransactionType.income);
      expect(result.rows[0].amount, 500000.0);

      // Row 2: Kopi Kenangan
      expect(result.rows[1].type, TransactionType.expense);
      expect(result.rows[1].amount, 32000.0);
      expect(result.rows[1].categoryId, 'food');

      // Row 3: SPBU Pertamina
      expect(result.rows[2].type, TransactionType.expense);
      expect(result.rows[2].amount, 100000.0);
      expect(result.rows[2].categoryId, 'transport');

      // Row 4: Biaya Adm
      expect(result.rows[3].type, TransactionType.expense);
      expect(result.rows[3].amount, 15000.0);
    });

    test('Correctly identifies categories across diverse Indonesian merchants', () {
      expect(parser.suggestCategory('QRIS MCDONALD SARINAH', TransactionType.expense), 'food');
      expect(parser.suggestCategory('TOPUP GRAB DRIVER', TransactionType.expense), 'transport');
      expect(parser.suggestCategory('TOKEN LISTRIK PLN PREPAID', TransactionType.expense), 'utilities');
      expect(parser.suggestCategory('SHOPEE ORDER 1882910', TransactionType.expense), 'shopping');
      expect(parser.suggestCategory('LANGGANAN NETFLIX BULANAN', TransactionType.expense), 'entertainment');
      expect(parser.suggestCategory('KIMIA FARMA APOTEK', TransactionType.expense), 'health');
      expect(parser.suggestCategory('GAJI KARYAWAN PT KARYA', TransactionType.income), 'salary');
    });
  });
}
