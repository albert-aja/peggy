import 'package:csv/csv.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import 'package:peggy/data/models/statement_row.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/services/smart_merchant_normalizer.dart';

/// Robust parser for Indonesian and International Bank Mutasi / E-Statements.
/// Supports CSV, TSV, and freeform text copy-pasted from m-banking apps (KlikBCA, myBCA, Livin', BRImo, etc.).
class EStatementParserService {
  static final EStatementParserService _instance = EStatementParserService._internal();
  factory EStatementParserService() => _instance;
  EStatementParserService._internal();

  /// Parse statement content (auto-detects CSV vs raw text)
  ParsedStatement parse(String rawContent, {String? bankHint}) {
    final clean = rawContent.trim();
    if (clean.isEmpty) {
      return ParsedStatement(bankName: bankHint ?? 'Generic', rows: []);
    }

    // 1. Detect if content is delimited (CSV/TSV)
    final isDelimited = _isDelimitedData(clean);

    if (isDelimited) {
      final parsed = _parseDelimited(clean, bankHint);
      if (parsed.rows.isNotEmpty) return parsed;
    }

    // 2. Fallback to freeform line-by-line text parsing (for KlikBCA / myBCA / mobile app copy-pastes)
    return _parseFreeformText(clean, bankHint);
  }

  // ========================================================
  // DELIMITED PARSING (CSV / TSV)
  // ========================================================

  bool _isDelimitedData(String content) {
    final lines = content.split('\n').where((l) => l.trim().isNotEmpty).take(5).toList();
    if (lines.isEmpty) return false;

    // Check for comma, semicolon, or tab separation
    int commaCount = 0;
    int semiCount = 0;
    int tabCount = 0;

    for (final line in lines) {
      commaCount += ','.allMatches(line).length;
      semiCount += ';'.allMatches(line).length;
      tabCount += '\t'.allMatches(line).length;
    }

    return commaCount >= lines.length || semiCount >= lines.length || tabCount >= lines.length;
  }

  String _detectDelimiter(String content) {
    final firstLine = content.split('\n').firstWhere((l) => l.trim().isNotEmpty, orElse: () => '');
    final commas = ','.allMatches(firstLine).length;
    final semis = ';'.allMatches(firstLine).length;
    final tabs = '\t'.allMatches(firstLine).length;

    if (tabs > commas && tabs > semis) return '\t';
    if (semis > commas) return ';';
    return ',';
  }

  ParsedStatement _parseDelimited(String content, String? bankHint) {
    final delimiter = _detectDelimiter(content);
    final csvCodec = Csv(
      fieldDelimiter: delimiter,
      autoDetect: true,
      dynamicTyping: false,
    );

    List<List<dynamic>> rows;
    try {
      rows = csvCodec.decode(content);
    } catch (_) {
      rows = csvCodec.decode(content.replaceAll('\r\n', '\n'));
    }

    if (rows.isEmpty) {
      return ParsedStatement(bankName: bankHint ?? 'Generic', rows: []);
    }

    // Detect Bank
    final detectedBank = bankHint ?? _detectBankFromText(content);

    // Find Header Row index
    int headerRowIndex = -1;
    int dateCol = -1;
    int descCol = -1;
    int debitCol = -1;
    int creditCol = -1;
    int amountCol = -1;
    int typeCol = -1;
    int balanceCol = -1;
    int refCol = -1;

    for (int i = 0; i < rows.length && i < 15; i++) {
      final row = rows[i].map((e) => e.toString().trim().toLowerCase()).toList();
      int matches = 0;

      for (int c = 0; c < row.length; c++) {
        final col = row[c];
        if (col.contains('tanggal') || col.contains('date') || col == 'tgl') {
          dateCol = c;
          matches++;
        } else if (col.contains('keterangan') || col.contains('uraian') || col.contains('deskripsi') || col.contains('description') || col == 'memo') {
          descCol = c;
          matches++;
        } else if (col == 'debit' || col == 'debet' || col == 'db' || col == 'pengeluaran' || col == 'outflow') {
          debitCol = c;
          matches++;
        } else if (col == 'kredit' || col == 'credit' || col == 'cr' || col == 'pemasukan' || col == 'inflow') {
          creditCol = c;
          matches++;
        } else if (col == 'nominal' || col == 'jumlah' || col == 'amount' || col == 'mutasi') {
          amountCol = c;
          matches++;
        } else if (col == 'tipe' || col == 'type' || col == 'd/k' || col == 'cr/db') {
          typeCol = c;
          matches++;
        } else if (col.contains('saldo') || col.contains('balance')) {
          balanceCol = c;
        } else if (col.contains('ref') || col.contains('cbg') || col.contains('cabang')) {
          refCol = c;
        }
      }

      // If at least date and (amount or debit/credit) found, treat as header
      if (matches >= 2 && dateCol != -1) {
        headerRowIndex = i;
        break;
      }
    }

    final parsedRows = <StatementRow>[];

    final startIdx = headerRowIndex != -1 ? headerRowIndex + 1 : 0;
    for (int i = startIdx; i < rows.length; i++) {
      final row = rows[i];
      if (row.isEmpty) continue;

      final rawLine = row.join(' | ');

      // Extract Date
      DateTime? date;
      if (dateCol != -1 && dateCol < row.length) {
        date = _parseFlexibleDate(row[dateCol].toString());
      } else {
        // Fallback: look for date in any of the first 3 columns
        for (int c = 0; c < 3 && c < row.length; c++) {
          date = _parseFlexibleDate(row[c].toString());
          if (date != null) break;
        }
      }
      if (date == null) continue; // Skip non-data rows (e.g. summary / empty lines)

      // Extract Description
      String desc = 'Bank Transaction';
      if (descCol != -1 && descCol < row.length) {
        final rawDesc = row[descCol].toString().trim();
        if (rawDesc.isNotEmpty) desc = rawDesc;
      }

      // Extract Reference
      String? refNo;
      if (refCol != -1 && refCol < row.length) {
        final rawRef = row[refCol].toString().trim();
        if (rawRef.isNotEmpty) refNo = rawRef;
      }

      // Extract Amount & Type
      double amount = 0.0;
      TransactionType type = TransactionType.expense;

      if (debitCol != -1 && creditCol != -1) {
        // Separate Debit & Credit columns
        final debitStr = debitCol < row.length ? row[debitCol].toString() : '';
        final creditStr = creditCol < row.length ? row[creditCol].toString() : '';

        final debitVal = _parseFlexibleAmount(debitStr);
        final creditVal = _parseFlexibleAmount(creditStr);

        if (creditVal > 0 && debitVal <= 0) {
          amount = creditVal;
          type = TransactionType.income;
        } else if (debitVal > 0) {
          amount = debitVal;
          type = TransactionType.expense;
        } else if (creditVal > 0) {
          amount = creditVal;
          type = TransactionType.income;
        }
      } else if (amountCol != -1 && amountCol < row.length) {
        // Single Amount column
        final amtStr = row[amountCol].toString();
        amount = _parseFlexibleAmount(amtStr);

        // Check Type
        if (typeCol != -1 && typeCol < row.length) {
          final tStr = row[typeCol].toString().trim().toUpperCase();
          if (tStr.contains('CR') || tStr == 'C' || tStr == 'K' || tStr.contains('IN') || tStr.contains('MASUK')) {
            type = TransactionType.income;
          } else {
            type = TransactionType.expense;
          }
        } else {
          // Check if amount or description contains CR / DB or minus sign
          if (amtStr.toUpperCase().contains('CR') || desc.toUpperCase().contains(' CR')) {
            type = TransactionType.income;
          } else if (amtStr.trim().startsWith('+')) {
            type = TransactionType.income;
          } else {
            type = TransactionType.expense;
          }
        }
      }

      if (amount <= 0.001) continue; // Ignore zero amount lines

      // Extract Balance
      double? balance;
      if (balanceCol != -1 && balanceCol < row.length) {
        final balVal = _parseFlexibleAmount(row[balanceCol].toString());
        if (balVal > 0) balance = balVal;
      }

      final category = suggestCategory(desc, type);

      parsedRows.add(StatementRow(
        id: const Uuid().v4(),
        date: date,
        description: _cleanDescription(desc),
        rawDescription: desc.trim(),
        amount: amount,
        type: type,
        balance: balance,
        referenceNo: refNo,
        rawLine: rawLine,
        categoryId: category,
        isSelected: true,
      ));
    }

    return ParsedStatement(
      bankName: detectedBank,
      rows: parsedRows,
      startingBalance: parsedRows.isNotEmpty ? parsedRows.last.balance : null,
      endingBalance: parsedRows.isNotEmpty ? parsedRows.first.balance : null,
      startDate: parsedRows.isNotEmpty ? parsedRows.map((r) => r.date).reduce((a, b) => a.isBefore(b) ? a : b) : null,
      endDate: parsedRows.isNotEmpty ? parsedRows.map((r) => r.date).reduce((a, b) => a.isAfter(b) ? a : b) : null,
    );
  }

  // ========================================================
  // FREEFORM TEXT PARSING (KlikBCA / myBCA / Mobile Copy-Paste)
  // ========================================================

  ParsedStatement _parseFreeformText(String text, String? bankHint) {
    final lines = text.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).toList();
    final detectedBank = bankHint ?? _detectBankFromText(text);
    final parsedRows = <StatementRow>[];

    // Regex for date at start of line: "DD/MM/YYYY", "DD/MM/YY", "DD/MM", "YYYY-MM-DD"
    final dateRegex = RegExp(r'^(\d{1,2}[/-]\d{1,2}(?:[/-]\d{2,4})?|\d{4}-\d{2}-\d{2})');

    // Match amount followed by CR/DB/DR/K/D indicators with word boundaries to avoid matching merchant names
    final amountWithIndicator = RegExp(
      r'([\d]{1,3}(?:[.,]\d{3})*(?:[.,]\d{2})?|\d+(?:\.\d{2})?)\s*\b(CR|DB|DR|K|D|\+|\-)\b',
      caseSensitive: false,
    );

    for (final line in lines) {
      // Skip header / summary noise
      final upper = line.toUpperCase();
      if (upper.contains('SALDO AWAL') ||
          upper.contains('SALDO AKHIR') ||
          upper.contains('TOTAL MUTASI') ||
          upper.contains('HALAMAN') ||
          upper.contains('PERIODE :') ||
          upper.contains('REKENING :')) {
        continue;
      }

      final matchDate = dateRegex.firstMatch(line);
      if (matchDate == null) continue;

      final dateStr = matchDate.group(1)!;
      final date = _parseFlexibleDate(dateStr);
      if (date == null) continue;

      final rest = line.substring(matchDate.end).trim();

      // Check for amount and CR/DB indicator
      double amount = 0.0;
      TransactionType type = TransactionType.expense;
      double? balance;
      String desc = rest;

      final allMatches = amountWithIndicator.allMatches(rest).toList();
      if (allMatches.isNotEmpty) {
        // Use the last match (closest to the end of the line)
        final matchAmt = allMatches.last;
        amount = _parseFlexibleAmount(matchAmt.group(1)!);
        final indicator = matchAmt.group(2)!.toUpperCase();
        if (indicator == 'CR' || indicator == 'K' || indicator == '+') {
          type = TransactionType.income;
        } else {
          type = TransactionType.expense;
        }

        // Description is everything before the amount
        final rawDesc = rest.substring(0, matchAmt.start).trim();
        if (rawDesc.isNotEmpty) desc = rawDesc;

        // Running balance might follow the indicator
        final afterIndicator = rest.substring(matchAmt.end).trim();
        final balMatch = RegExp(r'([\d]{1,3}(?:[.,]\d{3})*(?:[.,]\d{2})?|\d+)').firstMatch(afterIndicator);
        if (balMatch != null) {
          balance = _parseFlexibleAmount(balMatch.group(1)!);
        }
      } else {
        // Fallback: look for numbers in the string
        final numbers = RegExp(r'([\d]{1,3}(?:[.,]\d{3})*(?:[.,]\d{2})?)').allMatches(rest).toList();
        if (numbers.isNotEmpty) {
          amount = _parseFlexibleAmount(numbers.first.group(1)!);
          if (numbers.length > 1) {
            balance = _parseFlexibleAmount(numbers.last.group(1)!);
          }
          final rawDesc = rest.substring(0, numbers.first.start).trim();
          if (rawDesc.isNotEmpty) desc = rawDesc;

          if (rest.toUpperCase().contains('CR') || rest.toUpperCase().contains('MASUK') || rest.contains('+')) {
            type = TransactionType.income;
          } else {
            type = TransactionType.expense;
          }
        }
      }

      if (amount <= 0.001) continue;

      parsedRows.add(StatementRow(
        id: const Uuid().v4(),
        date: date,
        description: _cleanDescription(desc),
        rawDescription: desc.trim(),
        amount: amount,
        type: type,
        balance: balance,
        rawLine: line,
        categoryId: suggestCategory(desc, type),
        isSelected: true,
      ));
    }

    return ParsedStatement(
      bankName: detectedBank,
      rows: parsedRows,
      startingBalance: parsedRows.isNotEmpty ? parsedRows.last.balance : null,
      endingBalance: parsedRows.isNotEmpty ? parsedRows.first.balance : null,
      startDate: parsedRows.isNotEmpty ? parsedRows.map((r) => r.date).reduce((a, b) => a.isBefore(b) ? a : b) : null,
      endDate: parsedRows.isNotEmpty ? parsedRows.map((r) => r.date).reduce((a, b) => a.isAfter(b) ? a : b) : null,
    );
  }

  // ========================================================
  // UTILITIES & HELPERS
  // ========================================================

  String _detectBankFromText(String text) {
    final t = text.toUpperCase();
    if (t.contains('KLIKBCA') || t.contains('MYBCA') || t.contains('BCA') || t.contains('TRSF E-BANKING')) {
      return 'BCA';
    }
    if (t.contains('LIVIN') || t.contains('MANDIRI') || t.contains('BANK MANDIRI') || (t.contains('NO. REFERENSI') && t.contains('DEBIT'))) {
      return 'Bank Mandiri';
    }
    if (t.contains('BRIMO') || t.contains('BANK RAKYAT INDONESIA') || t.contains('BRI')) {
      return 'BRI';
    }
    if (t.contains('BNI') || t.contains('WONDROUS')) {
      return 'BNI';
    }
    if (t.contains('BSI') || t.contains('SYARIAH INDONESIA')) {
      return 'BSI';
    }
    if (t.contains('JAGO')) {
      return 'Bank Jago';
    }
    if (t.contains('SEABANK')) {
      return 'SeaBank';
    }
    if (t.contains('GOPAY')) {
      return 'GoPay';
    }
    if (t.contains('OVO')) {
      return 'OVO';
    }
    if (t.contains('DANA')) {
      return 'DANA';
    }
    return 'Generic Statement';
  }

  DateTime? _parseFlexibleDate(String input) {
    final clean = input.trim();
    if (clean.isEmpty) return null;

    final now = DateTime.now();

    // 1. DD/MM/YYYY or DD-MM-YYYY
    final dmy = RegExp(r'^(\d{1,2})[/-](\d{1,2})[/-](\d{4})');
    final matchDmy = dmy.firstMatch(clean);
    if (matchDmy != null) {
      final day = int.parse(matchDmy.group(1)!);
      final month = int.parse(matchDmy.group(2)!);
      final year = int.parse(matchDmy.group(3)!);
      return DateTime(year, month, day);
    }

    // 2. YYYY-MM-DD
    final ymd = RegExp(r'^(\d{4})[/-](\d{1,2})[/-](\d{1,2})');
    final matchYmd = ymd.firstMatch(clean);
    if (matchYmd != null) {
      final year = int.parse(matchYmd.group(1)!);
      final month = int.parse(matchYmd.group(2)!);
      final day = int.parse(matchYmd.group(3)!);
      return DateTime(year, month, day);
    }

    // 3. DD/MM/YY
    final dmyShort = RegExp(r'^(\d{1,2})[/-](\d{1,2})[/-](\d{2})(?!\d)');
    final matchDmyShort = dmyShort.firstMatch(clean);
    if (matchDmyShort != null) {
      final day = int.parse(matchDmyShort.group(1)!);
      final month = int.parse(matchDmyShort.group(2)!);
      final year = 2000 + int.parse(matchDmyShort.group(3)!);
      return DateTime(year, month, day);
    }

    // 4. DD/MM (KlikBCA format without year -> assume current year)
    final dm = RegExp(r'^(\d{1,2})[/-](\d{1,2})$');
    final matchDm = dm.firstMatch(clean);
    if (matchDm != null) {
      final day = int.parse(matchDm.group(1)!);
      final month = int.parse(matchDm.group(2)!);
      return DateTime(now.year, month, day);
    }

    // 5. Intl tryParse
    try {
      return DateFormat('dd/MM/yyyy').parseLoose(clean);
    } catch (_) {}

    return null;
  }

  double _parseFlexibleAmount(String input) {
    if (input.trim().isEmpty) return 0.0;

    // Remove currency prefixes & indicators: "IDR", "Rp", "CR", "DB", spaces
    var clean = input.toUpperCase().replaceAll(RegExp(r'[^\d.,]'), '').trim();
    if (clean.isEmpty) return 0.0;

    // Detect if format is Indonesian (1.000.000,50) or International (1,000,000.50)
    final lastComma = clean.lastIndexOf(',');
    final lastDot = clean.lastIndexOf('.');

    if (lastComma > lastDot) {
      // Indonesian format: 1.250.000,00 -> dot is thousand separator, comma is decimal
      clean = clean.replaceAll('.', '').replaceAll(',', '.');
    } else if (lastDot > lastComma) {
      // International format: 1,250,000.00 -> comma is thousand separator, dot is decimal
      clean = clean.replaceAll(',', '');
    } else {
      // No separators or only one
      clean = clean.replaceAll(',', '.');
    }

    return double.tryParse(clean) ?? 0.0;
  }

  String _cleanDescription(String desc) {
    var d = desc.trim();
    if (d.isEmpty) return 'Bank Transaction';
    final cleaned = SmartMerchantNormalizer.clean(d);
    return cleaned.isNotEmpty ? cleaned : 'Bank Transaction';
  }

  /// Automatically suggests a category ID based on transaction description and type
  String suggestCategory(String description, TransactionType type) {
    // 1. Check SmartMerchantNormalizer category inference first
    final norm = SmartMerchantNormalizer.normalize(description);
    if (norm.categoryId != null && norm.categoryId != 'other') {
      return norm.categoryId!;
    }

    final lower = description.toLowerCase();

    if (type == TransactionType.income) {
      if (lower.contains('gaji') ||
          lower.contains('payroll') ||
          lower.contains('salary') ||
          lower.contains('upah') ||
          lower.contains('honor') ||
          lower.contains('bonus') ||
          lower.contains('thr') ||
          lower.contains('tunjangan')) {
        return 'salary';
      }
      if (lower.contains('dividen') ||
          lower.contains('bunga') ||
          lower.contains('reksadana') ||
          lower.contains('saham') ||
          lower.contains('deposito') ||
          lower.contains('crypto') ||
          lower.contains('yield')) {
        return 'investment';
      }
      if (lower.contains('hadiah') || lower.contains('gift') || lower.contains('cashback') || lower.contains('reward')) {
        return 'gift';
      }
      return 'other';
    }

    // Expense Categories:
    // Food & Dining
    if (lower.contains('kfc') ||
        lower.contains('mcdonald') ||
        lower.contains('mcd') ||
        lower.contains('starbucks') ||
        lower.contains('indomaret') ||
        lower.contains('alfamart') ||
        lower.contains('kopi') ||
        lower.contains('kenangan') ||
        lower.contains('janji jiwa') ||
        lower.contains('fore') ||
        lower.contains('resto') ||
        lower.contains('restaurant') ||
        lower.contains('cafe') ||
        lower.contains('warung') ||
        lower.contains('bakso') ||
        lower.contains('mie') ||
        lower.contains('gofood') ||
        lower.contains('grabfood') ||
        lower.contains('shopeefood') ||
        lower.contains('superindo') ||
        lower.contains('hypermart') ||
        lower.contains('bakery') ||
        lower.contains('bread') ||
        lower.contains('food')) {
      return 'food';
    }

    // Transportation
    if (lower.contains('pertamina') ||
        lower.contains('spbu') ||
        lower.contains('shell') ||
        lower.contains('bp') ||
        lower.contains('gojek') ||
        lower.contains('goride') ||
        lower.contains('gocar') ||
        lower.contains('grab') ||
        lower.contains('grabride') ||
        lower.contains('grabcar') ||
        lower.contains('kai') ||
        lower.contains('kereta') ||
        lower.contains('commuter') ||
        lower.contains('mrt') ||
        lower.contains('lrt') ||
        lower.contains('bluebird') ||
        lower.contains('parkir') ||
        lower.contains('parking') ||
        lower.contains('toll') ||
        lower.contains('etoll') ||
        lower.contains('flazz') ||
        lower.contains('brizzi') ||
        lower.contains('emoney')) {
      return 'transport';
    }

    // Utilities & Bills
    if (lower.contains('pln') ||
        lower.contains('listrik') ||
        lower.contains('pdam') ||
        lower.contains('air') ||
        lower.contains('bpjs') ||
        lower.contains('wifi') ||
        lower.contains('indihome') ||
        lower.contains('biznet') ||
        lower.contains('first media') ||
        lower.contains('telkomsel') ||
        lower.contains('indosat') ||
        lower.contains('xl') ||
        lower.contains('smartfren') ||
        lower.contains('tri') ||
        lower.contains('pulsa') ||
        lower.contains('paket data') ||
        lower.contains('pbb') ||
        lower.contains('tagihan')) {
      return 'utilities';
    }

    // Shopping
    if (lower.contains('tokopedia') ||
        lower.contains('shopee') ||
        lower.contains('lazada') ||
        lower.contains('blibli') ||
        lower.contains('tiktok shop') ||
        lower.contains('zara') ||
        lower.contains('uniqlo') ||
        lower.contains('h&m') ||
        lower.contains('miniso') ||
        lower.contains('ace hardware') ||
        lower.contains('ikea') ||
        lower.contains('mall')) {
      return 'shopping';
    }

    // Entertainment
    if (lower.contains('netflix') ||
        lower.contains('spotify') ||
        lower.contains('youtube') ||
        lower.contains('disney') ||
        lower.contains('cinema') ||
        lower.contains('xxi') ||
        lower.contains('cgv') ||
        lower.contains('steam') ||
        lower.contains('playstation') ||
        lower.contains('game')) {
      return 'entertainment';
    }

    // Health
    if (lower.contains('apotek') ||
        lower.contains('kimia farma') ||
        lower.contains('k24') ||
        lower.contains('halodoc') ||
        lower.contains('alodokter') ||
        lower.contains('rs') ||
        lower.contains('rumah sakit') ||
        lower.contains('klinik') ||
        lower.contains('optik') ||
        lower.contains('guardian') ||
        lower.contains('watsons')) {
      return 'health';
    }

    // Education
    if (lower.contains('kursus') ||
        lower.contains('udemy') ||
        lower.contains('coursera') ||
        lower.contains('sekolah') ||
        lower.contains('spp') ||
        lower.contains('universitas') ||
        lower.contains('buku') ||
        lower.contains('gramedia')) {
      return 'education';
    }

    return 'other';
  }

  // ========================================================
  // PRE-CONFIGURED SAMPLE STATEMENTS (For 1-tap testing in app)
  // ========================================================

  static const String sampleBcaText = '''
01/10  SALDO AWAL                                          10,000,000.00
02/10  TRSF E-BANKING CR 0210/FTSCY/WS95011    500,000.00 CR 10,500,000.00
05/10  QRIS 0001020304 KOPI KENANGAN JAKARTA    32,000.00 DB 10,468,000.00
08/10  QRIS INDOMARET POINT PLAZA               54,500.00 DB 10,413,500.00
11/10  SPBU PERTAMINA KUNINGAN                 100,000.00 DB 10,313,500.00
14/10  PEMBAYARAN TOKOPEDIA                    250,000.00 DB 10,063,500.00
15/10  BIAYA ADM BULANAN                        15,000.00 DB 10,048,500.00
''';

  static const String sampleMandiriCsv = '''
Tanggal Transaksi,Keterangan,No. Referensi,Debit,Kredit,Saldo
10/10/2026,GAJI BULANAN PT TEKNOLOGI,REF9012,0.00,12500000.00,15000000.00
12/10/2026,QRIS STARBUCKS RESERVE,REF9013,68000.00,0.00,14932000.00
13/10/2026,TAGIHAN LISTRIK PLN,REF9014,350000.00,0.00,14582000.00
14/10/2026,TOPUP GOPAY DRIVER,REF9015,100000.00,0.00,14482000.00
15/10/2026,BIAYA TRANSAKSI BI-FAST,REF9016,2500.00,0.00,14479500.00
''';

  static const String sampleBriCsv = '''
Tanggal,Uraian Transaksi,No. Referensi,Debet,Kredit,Saldo
08/10/2026,TRANSFER BRIMO DARI KELUARGA,BR881,0,500000.00,3500000.00
09/10/2026,BELANJA ALFAMART CONDOMINIUM,BR882,42000.00,0,3458000.00
12/10/2026,TIKET KERETA KAI ACCESS,BR883,185000.00,0,3273000.00
14/10/2026,APOTEK KIMIA FARMA,BR884,75000.00,0,3198000.00
''';
}
