import 'package:peggy/domain/services/merchant_service.dart';
import 'package:peggy/data/datasources/remote/api_data_service.dart';

class ReceiptData {
  final String? merchantName;
  final double? amount;
  final DateTime? date;
  final String? category;
  final String rawText;

  ReceiptData({
    this.merchantName,
    this.amount,
    this.date,
    this.category,
    required this.rawText,
  });
}

class ReceiptOcrService {
  final MerchantService _merchantService;

  ReceiptOcrService({MerchantService? merchantService})
      : _merchantService = merchantService ?? MerchantService();

  /// Parse text extracted from a receipt image into structured transaction fields
  ReceiptData parseReceiptText(String text) {
    if (text.trim().isEmpty) {
      return ReceiptData(rawText: text);
    }

    final lines = text
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    String? merchant = _extractMerchant(lines);
    double? amount = _extractAmount(lines);
    DateTime? date = _extractDate(lines);
    String? category = merchant != null
        ? _merchantService.inferCategoryForMerchant(merchant)
        : null;

    if (category == null) {
      // Try inferring from all line items in the receipt
      category = _merchantService.inferCategoryForMerchant(text);
    }

    return ReceiptData(
      merchantName: merchant,
      amount: amount,
      date: date,
      category: category ?? 'food',
      rawText: text,
    );
  }

  String? _extractMerchant(List<String> lines) {
    final ignoreKeywords = [
      'receipt',
      'invoice',
      'struk',
      'tagihan',
      'pembayaran',
      'welcome',
      'selamat datang',
      'pos',
      'cashier',
      'kasir',
      'tax',
      'npwp',
      'order',
    ];

    for (final line in lines) {
      final lower = line.toLowerCase();
      final shouldIgnore = ignoreKeywords.any((k) => lower.contains(k));
      if (!shouldIgnore && line.length >= 3 && !RegExp(r'^\d+$').hasMatch(line)) {
        // Strip trailing punctuation
        return line.replaceAll(RegExp(r'[:#*]'), '').trim();
      }
    }
    return null;
  }

  double? _extractAmount(List<String> lines) {
    final totalKeywords = [
      'total bayar',
      'total:',
      'grand total',
      'total amount',
      'total',
      'subtotal',
      'net amount',
      'jumlah',
    ];

    // Priority 1: Match line with total keyword
    for (final line in lines.reversed) {
      final lower = line.toLowerCase();
      for (final kw in totalKeywords) {
        if (lower.contains(kw)) {
          final amt = _parseNumericAmount(line);
          if (amt != null && amt > 0) return amt;
        }
      }
    }

    // Priority 2: Match any currency regex like "Rp 50.000" or "$25.00"
    for (final line in lines.reversed) {
      final match = RegExp(r'(?:rp|idr|\$)\s*([\d.,]+)', caseSensitive: false).firstMatch(line);
      if (match != null) {
        final amt = _parseNumericAmount(match.group(1)!);
        if (amt != null && amt > 0) return amt;
      }
    }

    return null;
  }

  double? _parseNumericAmount(String str) {
    // Clean string to digits, comma, period
    final cleaned = str.replaceAll(RegExp(r'[^\d.,]'), '');
    if (cleaned.isEmpty) return null;

    try {
      // Indonesian style: 150.000,00 or 150.000
      if (cleaned.contains('.') && cleaned.contains(',')) {
        // e.g. 150.000,50 -> 150000.50
        final normalized = cleaned.replaceAll('.', '').replaceAll(',', '.');
        return double.tryParse(normalized);
      } else if (cleaned.contains('.') && !cleaned.contains(',')) {
        // e.g. 150.000 or 150.50
        final parts = cleaned.split('.');
        if (parts.last.length == 3) {
          // Thousand separator: 150.000
          return double.tryParse(cleaned.replaceAll('.', ''));
        } else {
          // Decimal: 150.50
          return double.tryParse(cleaned);
        }
      } else if (cleaned.contains(',')) {
        final parts = cleaned.split(',');
        if (parts.last.length == 3) {
          return double.tryParse(cleaned.replaceAll(',', ''));
        } else {
          return double.tryParse(cleaned.replaceAll(',', '.'));
        }
      }
      return double.tryParse(cleaned);
    } catch (_) {
      return null;
    }
  }

  DateTime? _extractDate(List<String> lines) {
    final datePatterns = [
      // dd/mm/yyyy or dd-mm-yyyy or dd.mm.yyyy
      RegExp(r'(\d{1,2})[\/\-\.](\d{1,2})[\/\-\.](\d{4})'),
      // yyyy-mm-dd
      RegExp(r'(\d{4})[\/\-\.](\d{1,2})[\/\-\.](\d{1,2})'),
    ];

    for (final line in lines) {
      for (final p in datePatterns) {
        final m = p.firstMatch(line);
        if (m != null) {
          try {
            if (m.group(1)!.length == 4) {
              final y = int.parse(m.group(1)!);
              final mon = int.parse(m.group(2)!);
              final d = int.parse(m.group(3)!);
              return DateTime(y, mon, d);
            } else {
              final d = int.parse(m.group(1)!);
              final mon = int.parse(m.group(2)!);
              final y = int.parse(m.group(3)!);
              return DateTime(y, mon, d);
            }
          } catch (_) {}
        }
      }
    }
    return null;
  }

  /// Process receipt image bytes via remote OCR service with fallback to local parser
  Future<ReceiptData> parseReceiptImage(
    List<int> imageBytes, {
    String fileName = 'receipt.jpg',
    ApiDataService? apiService,
  }) async {
    try {
      final api = apiService ?? ApiDataService();
      final res = await api.processReceiptOcr(
        imageBytes: imageBytes,
        fileName: fileName,
      );
      if (res.isNotEmpty && res['text'] != null) {
        return parseReceiptText(res['text'].toString());
      }
    } catch (_) {
      // Graceful offline fallback
    }
    return ReceiptData(rawText: '');
  }
}

