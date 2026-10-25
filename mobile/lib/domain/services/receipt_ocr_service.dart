import 'package:peggy/domain/services/merchant_service.dart';
import 'package:peggy/data/datasources/remote/api_data_service.dart';
import 'package:peggy/data/models/feature_flag_config.dart';
import 'package:peggy/domain/services/feature_flag_service.dart';

class ReceiptData {
  final String? merchantName;
  final double? amount;
  final DateTime? date;
  final String? category;
  final String rawText;
  final String? currency;
  final String? currencySymbol;
  final String? totalLine;

  ReceiptData({
    this.merchantName,
    this.amount,
    this.date,
    this.category,
    required this.rawText,
    this.currency,
    this.currencySymbol,
    this.totalLine,
  });

  bool get isForeignCurrency =>
      currency != null && currency!.isNotEmpty && currency!.toUpperCase() != 'IDR';
}

class DetectedCurrencyInfo {
  final String code;
  final String symbol;
  final double confidence;

  const DetectedCurrencyInfo({
    required this.code,
    required this.symbol,
    this.confidence = 1.0,
  });
}

class _ExtractedAmountResult {
  final double? amount;
  final String? totalLine;

  const _ExtractedAmountResult(this.amount, this.totalLine);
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

    // Remote Feature Flag Gating (Instant Kill-Switch)
    if (!FeatureFlagService().isFeatureEnabled(FeatureFlagKeys.ocrReceiptParsing)) {
      return ReceiptData(
        merchantName: null,
        amount: null,
        date: null,
        category: null,
        rawText: text,
      );
    }

    final lines = text
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    String? merchant = _extractMerchant(lines);
    final amountResult = _extractAmountAndTotalLine(lines);
    final amount = amountResult.amount;
    final totalLine = amountResult.totalLine;
    final detectedCurrency = detectCurrency(lines, totalLine: totalLine);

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
      currency: detectedCurrency?.code ?? 'IDR',
      currencySymbol: detectedCurrency?.symbol ?? 'Rp',
      totalLine: totalLine,
    );
  }

  /// Detect foreign or local currency code and display symbol from receipt text
  DetectedCurrencyInfo? detectCurrency(List<String> lines, {String? totalLine}) {
    // Priority 1: Check the line where total amount was found (highest confidence)
    if (totalLine != null && totalLine.isNotEmpty) {
      final info = _detectCurrencyInString(totalLine);
      if (info != null) return info;
    }

    // Priority 2: Scan all lines for prominent foreign currency symbols/codes
    for (final line in lines) {
      final info = _detectCurrencyInString(line);
      if (info != null && info.code != 'IDR') {
        return info;
      }
    }

    // Priority 3: Check full text for regional/country cues
    final fullText = lines.join(' ').toLowerCase();
    if (fullText.contains('singapore')) {
      return const DetectedCurrencyInfo(code: 'SGD', symbol: r'S$');
    }
    if (fullText.contains('malaysia') || fullText.contains('kuala lumpur')) {
      return const DetectedCurrencyInfo(code: 'MYR', symbol: 'RM');
    }
    if (fullText.contains('japan') || fullText.contains('tokyo') || fullText.contains('osaka')) {
      return const DetectedCurrencyInfo(code: 'JPY', symbol: '¥');
    }
    if (fullText.contains('thailand') || fullText.contains('bangkok')) {
      return const DetectedCurrencyInfo(code: 'THB', symbol: '฿');
    }
    if (fullText.contains('australia') || fullText.contains('melbourne') || fullText.contains('sydney')) {
      return const DetectedCurrencyInfo(code: 'AUD', symbol: r'A$');
    }
    if (fullText.contains('london') || fullText.contains('united kingdom')) {
      return const DetectedCurrencyInfo(code: 'GBP', symbol: '£');
    }
    if (fullText.contains('paris') || fullText.contains('france') || fullText.contains('germany') || fullText.contains('berlin')) {
      return const DetectedCurrencyInfo(code: 'EUR', symbol: '€');
    }

    // Priority 4: Check for Indonesian markers
    final idrMarkers = [
      'rp',
      'idr',
      'rupiah',
      'struk',
      'pembayaran',
      'kembalian',
      'kasir',
      'tunai',
      'ppn',
      'pajak',
      'indomaret',
      'alfamart',
      'bca',
      'mandiri',
    ];
    if (idrMarkers.any((m) => fullText.contains(m))) {
      return const DetectedCurrencyInfo(code: 'IDR', symbol: 'Rp');
    }

    // If generic dollar was found anywhere in body, fallback to USD
    for (final line in lines) {
      if (line.contains(r'$')) {
        return const DetectedCurrencyInfo(code: 'USD', symbol: r'$');
      }
    }

    return null;
  }

  DetectedCurrencyInfo? _detectCurrencyInString(String str) {
    // Specific compound dollar symbols first (must precede generic $)
    if (RegExp(r'(?:^|[^\w])s\$', caseSensitive: false).hasMatch(str) ||
        RegExp(r'\bsgd\b', caseSensitive: false).hasMatch(str)) {
      return const DetectedCurrencyInfo(code: 'SGD', symbol: r'S$');
    }
    if (RegExp(r'(?:^|[^\w])us\$', caseSensitive: false).hasMatch(str) ||
        RegExp(r'(?:^|[^\w])u\.s\.\$', caseSensitive: false).hasMatch(str) ||
        RegExp(r'\busd\b', caseSensitive: false).hasMatch(str)) {
      return const DetectedCurrencyInfo(code: 'USD', symbol: r'US$');
    }
    if (RegExp(r'(?:^|[^\w])(?:a\$|au\$)', caseSensitive: false).hasMatch(str) ||
        RegExp(r'\baud\b', caseSensitive: false).hasMatch(str)) {
      return const DetectedCurrencyInfo(code: 'AUD', symbol: r'A$');
    }
    if (RegExp(r'(?:^|[^\w])hk\$', caseSensitive: false).hasMatch(str) ||
        RegExp(r'\bhkd\b', caseSensitive: false).hasMatch(str)) {
      return const DetectedCurrencyInfo(code: 'HKD', symbol: r'HK$');
    }
    if (RegExp(r'(?:^|[^\w])(?:c\$|ca\$)', caseSensitive: false).hasMatch(str) ||
        RegExp(r'\bcad\b', caseSensitive: false).hasMatch(str)) {
      return const DetectedCurrencyInfo(code: 'CAD', symbol: r'C$');
    }
    if (RegExp(r'(?:^|[^\w])nz\$', caseSensitive: false).hasMatch(str) ||
        RegExp(r'\bnzd\b', caseSensitive: false).hasMatch(str)) {
      return const DetectedCurrencyInfo(code: 'NZD', symbol: r'NZ$');
    }

    // European Euro
    if (str.contains('€') || RegExp(r'\b(?:eur|euro|euros)\b', caseSensitive: false).hasMatch(str)) {
      return const DetectedCurrencyInfo(code: 'EUR', symbol: '€');
    }

    // British Pound
    if (str.contains('£') || RegExp(r'\b(?:gbp|pound|pounds)\b', caseSensitive: false).hasMatch(str)) {
      return const DetectedCurrencyInfo(code: 'GBP', symbol: '£');
    }

    // Chinese Yuan vs Japanese Yen
    if (RegExp(r'\b(?:cny|rmb|yuan)\b', caseSensitive: false).hasMatch(str)) {
      return const DetectedCurrencyInfo(code: 'CNY', symbol: 'CN¥');
    }
    if (str.contains('¥') || str.contains('円') || RegExp(r'\b(?:jpy|yen)\b', caseSensitive: false).hasMatch(str)) {
      return const DetectedCurrencyInfo(code: 'JPY', symbol: '¥');
    }

    // Malaysian Ringgit (number nearby or explicit keyword)
    if (RegExp(r'\bmyr\b', caseSensitive: false).hasMatch(str) ||
        RegExp(r'(?:^|[^\w])rm\s*\d', caseSensitive: false).hasMatch(str) ||
        RegExp(r'\d\s*rm\b', caseSensitive: false).hasMatch(str) ||
        RegExp(r'total\s*rm', caseSensitive: false).hasMatch(str) ||
        RegExp(r'\bringgit\b', caseSensitive: false).hasMatch(str)) {
      return const DetectedCurrencyInfo(code: 'MYR', symbol: 'RM');
    }

    // Thai Baht
    if (str.contains('฿') || RegExp(r'\b(?:thb|baht)\b', caseSensitive: false).hasMatch(str)) {
      return const DetectedCurrencyInfo(code: 'THB', symbol: '฿');
    }

    // Korean Won
    if (str.contains('₩') || str.contains('원') || RegExp(r'\b(?:krw|won)\b', caseSensitive: false).hasMatch(str)) {
      return const DetectedCurrencyInfo(code: 'KRW', symbol: '₩');
    }

    // Vietnamese Dong
    if (str.contains('₫') || RegExp(r'\b(?:vnd|dong)\b', caseSensitive: false).hasMatch(str)) {
      return const DetectedCurrencyInfo(code: 'VND', symbol: '₫');
    }

    // Philippine Peso
    if (str.contains('₱') || RegExp(r'\b(?:php|peso|pesos)\b', caseSensitive: false).hasMatch(str)) {
      return const DetectedCurrencyInfo(code: 'PHP', symbol: '₱');
    }

    // Indian Rupee
    if (str.contains('₹') || RegExp(r'\b(?:inr|rupee|rupees)\b', caseSensitive: false).hasMatch(str)) {
      return const DetectedCurrencyInfo(code: 'INR', symbol: '₹');
    }

    // Swiss Franc
    if (RegExp(r'\bchf\b', caseSensitive: false).hasMatch(str)) {
      return const DetectedCurrencyInfo(code: 'CHF', symbol: 'CHF');
    }

    // Middle Eastern Currencies
    if (RegExp(r'\bsar\b', caseSensitive: false).hasMatch(str)) {
      return const DetectedCurrencyInfo(code: 'SAR', symbol: 'SAR');
    }
    if (RegExp(r'\baed\b', caseSensitive: false).hasMatch(str)) {
      return const DetectedCurrencyInfo(code: 'AED', symbol: 'AED');
    }

    // Indonesian Rupiah
    if (RegExp(r'(?:^|[^\w])rp\.?\s*\d', caseSensitive: false).hasMatch(str) ||
        RegExp(r'\bidr\b', caseSensitive: false).hasMatch(str) ||
        RegExp(r'\brupiah\b', caseSensitive: false).hasMatch(str)) {
      return const DetectedCurrencyInfo(code: 'IDR', symbol: 'Rp');
    }

    // Generic dollar symbol $ (if none of the specific compound dollars above matched)
    if (str.contains(r'$')) {
      return const DetectedCurrencyInfo(code: 'USD', symbol: r'$');
    }

    return null;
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

  _ExtractedAmountResult _extractAmountAndTotalLine(List<String> lines) {
    final totalKeywords = [
      'total bayar',
      'grand total',
      'total amount',
      'amount due',
      'total due',
      'balance due',
      'total payable',
      'final total',
      'total ttc',
      'montant total',
      'gesamtbetrag',
      'totale',
      'total a pagar',
      '合計',
      '税込',
      '총액',
      '합계',
      'jumlah bayar',
      'jumlah bersih',
      'total:',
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
          if (amt != null && amt > 0) {
            return _ExtractedAmountResult(amt, line);
          }
        }
      }
    }

    // Priority 2: Match any currency regex line
    final currencyPattern = RegExp(
      r'(?:rp|idr|s\$|sgd|us\$|usd|au\$|a\$|aud|hk\$|hkd|c\$|cad|nz\$|€|eur|£|gbp|¥|jpy|円|rm|myr|฿|thb|₩|krw|₫|vnd|₱|php|₹|inr|\$)\s*[\d.,]+|[\d.,]+\s*(?:€|eur|円|¥|gbp|£|sgd|s\$|usd|\$)',
      caseSensitive: false,
    );
    for (final line in lines.reversed) {
      if (currencyPattern.hasMatch(line)) {
        final amt = _parseNumericAmount(line);
        if (amt != null && amt > 0) {
          return _ExtractedAmountResult(amt, line);
        }
      }
    }

    return const _ExtractedAmountResult(null, null);
  }

  double? _parseNumericAmount(String str) {
    final matches = RegExp(r'\d+(?:[.,]\d+)*').allMatches(str).toList();
    if (matches.isEmpty) return null;

    // Scan from right to left (amounts are placed on the right side)
    for (final m in matches.reversed) {
      final numStr = m.group(0)!;
      final parsed = _convertStringToNumber(numStr);
      if (parsed != null && parsed > 0) return parsed;
    }
    return null;
  }

  double? _convertStringToNumber(String cleaned) {
    if (cleaned.isEmpty) return null;

    try {
      // Case 1: contains both '.' and ','
      if (cleaned.contains('.') && cleaned.contains(',')) {
        final lastDot = cleaned.lastIndexOf('.');
        final lastComma = cleaned.lastIndexOf(',');
        if (lastDot > lastComma) {
          // Format 1,250.50 (US, UK, SGD, AUD): comma = thousand, dot = decimal
          final normalized = cleaned.replaceAll(',', '');
          return double.tryParse(normalized);
        } else {
          // Format 1.250,50 (Europe, IDR): dot = thousand, comma = decimal
          final normalized = cleaned.replaceAll('.', '').replaceAll(',', '.');
          return double.tryParse(normalized);
        }
      }

      // Case 2: contains '.' only
      if (cleaned.contains('.') && !cleaned.contains(',')) {
        final parts = cleaned.split('.');
        if (parts.length > 2) {
          // Multiple thousand separators, e.g. 1.250.000
          return double.tryParse(cleaned.replaceAll('.', ''));
        }
        // Single dot: e.g. 150.000 vs 14.50
        if (parts.last.length == 3 && int.tryParse(parts.first) != null && int.parse(parts.first) >= 1) {
          return double.tryParse(cleaned.replaceAll('.', ''));
        } else {
          return double.tryParse(cleaned);
        }
      }

      // Case 3: contains ',' only
      if (cleaned.contains(',') && !cleaned.contains('.')) {
        final parts = cleaned.split(',');
        if (parts.length > 2) {
          // Multiple separators, e.g. 1,250,000
          return double.tryParse(cleaned.replaceAll(',', ''));
        }
        // European decimal 18,50 vs thousand separator 1,280
        if (parts.last.length == 2) {
          return double.tryParse(cleaned.replaceAll(',', '.'));
        } else if (parts.last.length == 3) {
          return double.tryParse(cleaned.replaceAll(',', ''));
        } else {
          return double.tryParse(cleaned.replaceAll(',', '.'));
        }
      }

      // Case 4: clean integer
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

