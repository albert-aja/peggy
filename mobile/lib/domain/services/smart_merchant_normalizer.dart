import 'package:flutter/foundation.dart';

/// Structured result of normalizing an ugly bank statement line or merchant title.
class MerchantNormalizationResult {
  /// Original raw string from bank statement or OCR
  final String originalText;

  /// Cleaned, human-friendly merchant or transaction title
  final String cleanName;

  /// Auto-inferred category ID (e.g., 'food', 'transport', 'shopping', 'utilities', 'salary')
  final String? categoryId;

  /// Whether the text was changed during normalization
  final bool wasCleaned;

  /// Canonical brand name if recognized in curated brand directory
  final String? matchedBrand;

  /// List of noise tokens / substrings stripped by the regex cleaner
  final List<String> removedNoise;

  const MerchantNormalizationResult({
    required this.originalText,
    required this.cleanName,
    this.categoryId,
    required this.wasCleaned,
    this.matchedBrand,
    this.removedNoise = const [],
  });

  @override
  String toString() =>
      'MerchantNormalizationResult(original: "$originalText" -> clean: "$cleanName", category: $categoryId, brand: $matchedBrand)';
}

class _BrandEntry {
  final String canonicalName;
  final String categoryId;
  final List<String> keywords;

  const _BrandEntry(this.canonicalName, this.categoryId, this.keywords);
}

/// Smart Merchant Text Normalizer (Regex Cleaner).
///
/// Automatically cleans ugly bank statement text and m-banking SMS/push notifications.
/// Examples:
/// - `TRSF E-BANKING CR 23/10 98213 TOKOPEDIA WS` -> `Tokopedia`
/// - `QRIS-KOPITIAM-BDG-01` -> `Kopitiam`
/// - `QRIS 0001020304 KOPI KENANGAN JAKARTA` -> `Kopi Kenangan`
/// - `QRIS-WARUNG-BU-TINI-02` -> `Warung Bu Tini`
class SmartMerchantNormalizer {
  // ========================================================
  // CURATED BRAND DIRECTORY
  // ========================================================

  static const List<_BrandEntry> _brands = [
    // Shopping & E-Commerce
    _BrandEntry('Tokopedia', 'shopping', ['tokopedia', 'toped', 'tokped']),
    _BrandEntry('Shopee', 'shopping', ['shopee', 'shopeepay', 'shopeefood']),
    _BrandEntry('Blibli', 'shopping', ['blibli']),
    _BrandEntry('Lazada', 'shopping', ['lazada']),
    _BrandEntry('Bukalapak', 'shopping', ['bukalapak']),
    _BrandEntry('Tiktok Shop', 'shopping', ['tiktok shop', 'tiktokshop']),
    _BrandEntry('Uniqlo', 'shopping', ['uniqlo']),
    _BrandEntry('IKEA', 'shopping', ['ikea']),
    _BrandEntry('Ace Hardware', 'shopping', ['ace hardware']),
    _BrandEntry('Zalora', 'shopping', ['zalora']),
    _BrandEntry('Amazon', 'shopping', ['amazon']),

    // Food & Dining / Coffee
    _BrandEntry('Kopitiam', 'food', ['kopitiam', 'kopi tiam', 'lao kopitiam', 'kopitiam bdg']),
    _BrandEntry('Kopi Kenangan', 'food', ['kopi kenangan', 'kenangan heritage']),
    _BrandEntry('Starbucks', 'food', ['starbucks', 'sbux', 'starbuck']),
    _BrandEntry("McDonald's", 'food', ["mcdonald's", 'mcdonalds', 'mcdonald', 'mcd']),
    _BrandEntry('KFC', 'food', ['kfc', 'kentucky fried chicken']),
    _BrandEntry('Fore Coffee', 'food', ['fore coffee', 'fore']),
    _BrandEntry('Janji Jiwa', 'food', ['janji jiwa']),
    _BrandEntry('HokBen', 'food', ['hokben', 'hoka hoka bento']),
    _BrandEntry('Indomaret', 'food', ['indomaret fresh', 'indomaret point', 'indomaret', 'indomart']),
    _BrandEntry('Alfamart', 'food', ['alfamidi', 'alfa midi', 'alfamart']),
    _BrandEntry('Super Indo', 'food', ['super indo', 'superindo']),
    _BrandEntry('Hypermart', 'food', ['hypermart']),
    _BrandEntry('Chatime', 'food', ['chatime']),
    _BrandEntry('Mixue', 'food', ['mixue']),
    _BrandEntry('Subway', 'food', ['subway']),
    _BrandEntry('Pizza Hut', 'food', ['pizza hut', 'phd']),
    _BrandEntry('Burger King', 'food', ['burger king']),
    _BrandEntry('J.CO', 'food', ['j.co donuts', 'j.co', 'jco']),
    _BrandEntry('BreadTalk', 'food', ['breadtalk']),
    _BrandEntry('Holland Bakery', 'food', ['holland bakery']),
    _BrandEntry('A&W', 'food', ['a&w restaurants', 'a&w', 'aw resto']),
    _BrandEntry('D\'Cost', 'food', ["d'cost", 'dcost']),
    _BrandEntry('Bakmi GM', 'food', ['bakmi gm']),
    _BrandEntry('Solaria', 'food', ['solaria']),
    _BrandEntry('Yoshinoya', 'food', ['yoshinoya']),
    _BrandEntry('Kintan Buffet', 'food', ['kintan buffet', 'kintan']),
    _BrandEntry('Shaburi', 'food', ['shaburi']),
    _BrandEntry('GoFood', 'food', ['gofood']),
    _BrandEntry('GrabFood', 'food', ['grabfood']),

    // Transportation & Fuel
    _BrandEntry('Pertamina', 'transport', ['spbu pertamina', 'pertamina', 'pertamax', 'pertalite']),
    _BrandEntry('Shell', 'transport', ['spbu shell', 'shell']),
    _BrandEntry('BP-AKR', 'transport', ['bp akr', 'spbu bp']),
    _BrandEntry('Gojek', 'transport', ['gojek', 'goride', 'gocar']),
    _BrandEntry('Grab', 'transport', ['grab', 'grabride', 'grabcar']),
    _BrandEntry('GoPay', 'transport', ['gopay']),
    _BrandEntry('Bluebird', 'transport', ['bluebird', 'blue bird']),
    _BrandEntry('KAI Access', 'transport', ['kai access', 'kai commuter', 'kereta api', 'pt kai']),
    _BrandEntry('MRT Jakarta', 'transport', ['mrt jakarta', 'mrt']),
    _BrandEntry('LRT Jakarta', 'transport', ['lrt jakarta', 'lrt']),
    _BrandEntry('Garuda Indonesia', 'transport', ['garuda indonesia']),
    _BrandEntry('Lion Air', 'transport', ['lion air']),
    _BrandEntry('Citilink', 'transport', ['citilink']),
    _BrandEntry('AirAsia', 'transport', ['airasia', 'air asia']),

    // Utilities & Telco
    _BrandEntry('PLN Listrik', 'utilities', ['pln listrik', 'tagihan listrik pln', 'token pln', 'listrik pln', 'pln']),
    _BrandEntry('PDAM', 'utilities', ['pdam']),
    _BrandEntry('Telkom Indihome', 'utilities', ['telkom indihome', 'indihome', 'telkom']),
    _BrandEntry('Biznet', 'utilities', ['biznet']),
    _BrandEntry('First Media', 'utilities', ['first media', 'firstmedia']),
    _BrandEntry('MyRepublic', 'utilities', ['myrepublic']),
    _BrandEntry('BPJS Kesehatan', 'utilities', ['bpjs kesehatan', 'bpjs ketenagakerjaan', 'bpjs']),
    _BrandEntry('Telkomsel', 'utilities', ['telkomsel', 'by.u', 'halo telkomsel']),
    _BrandEntry('Indosat IM3', 'utilities', ['indosat ooredoo', 'indosat im3', 'indosat', 'im3']),
    _BrandEntry('XL Axiata', 'utilities', ['xl axiata', 'xl prioritas', 'xl']),
    _BrandEntry('Smartfren', 'utilities', ['smartfren']),
    _BrandEntry('Tri (3)', 'utilities', ['tri indonesia', 'tri']),

    // Entertainment & Digital Subscriptions
    _BrandEntry('Cinema XXI', 'entertainment', ['cinema xxi', 'xxi cinema', 'xxi', 'cinema 21']),
    _BrandEntry('CGV Cinemas', 'entertainment', ['cgv cinemas', 'cgv']),
    _BrandEntry('Cinepolis', 'entertainment', ['cinepolis']),
    _BrandEntry('Netflix', 'entertainment', ['netflix']),
    _BrandEntry('Spotify', 'entertainment', ['spotify']),
    _BrandEntry('Steam', 'entertainment', ['steam games', 'steam']),
    _BrandEntry('YouTube Premium', 'entertainment', ['youtube premium', 'youtube']),
    _BrandEntry('Disney+ Hotstar', 'entertainment', ['disney+ hotstar', 'disney+', 'hotstar']),
    _BrandEntry('Apple Services', 'entertainment', ['apple.com/bill', 'apple services', 'itunes']),
    _BrandEntry('Google Play', 'entertainment', ['google play', 'google *']),
    _BrandEntry('PlayStation', 'entertainment', ['playstation network', 'psn']),
    _BrandEntry('Nintendo', 'entertainment', ['nintendo eshop', 'nintendo']),

    // Health & Wellness
    _BrandEntry('Kimia Farma', 'health', ['apotek kimia farma', 'kimia farma']),
    _BrandEntry('Apotek K24', 'health', ['apotek k-24', 'apotek k24', 'k24']),
    _BrandEntry('Halodoc', 'health', ['halodoc']),
    _BrandEntry('Alodokter', 'health', ['alodokter']),
    _BrandEntry('Century Pharma', 'health', ['century pharma', 'apotek century']),
    _BrandEntry('Guardian', 'health', ['guardian pharmacy', 'guardian']),
    _BrandEntry('Watsons', 'health', ['watsons']),
    _BrandEntry('Siloam Hospitals', 'health', ['siloam hospitals', 'siloam']),
    _BrandEntry('Prodia', 'health', ['prodia lab', 'prodia']),

    // Investment & Wealth
    _BrandEntry('Bibit', 'investment', ['bibit reksadana', 'bibit']),
    _BrandEntry('Bareksa', 'investment', ['bareksa']),
    _BrandEntry('Ajaib', 'investment', ['ajaib sekuritas', 'ajaib']),
    _BrandEntry('Stockbit', 'investment', ['stockbit']),
    _BrandEntry('Pluang', 'investment', ['pluang']),
    _BrandEntry('Pintu', 'investment', ['pintu crypto', 'pintu']),
    _BrandEntry('Indodax', 'investment', ['indodax']),
    _BrandEntry('TokoCrypto', 'investment', ['tokocrypto']),
  ];

  // Acronyms that should remain fully uppercase in smart title-casing
  static const Set<String> _uppercaseAcronyms = {
    'PT',
    'CV',
    'PLN',
    'PDAM',
    'BPJS',
    'BCA',
    'BRI',
    'BNI',
    'BSI',
    'CIMB',
    'KAI',
    'XXI',
    'CGV',
    'SPBU',
    'ATM',
    'EDC',
    'QRIS',
    'CVS',
    'MRT',
    'LRT',
    'KFC',
    'IKEA',
    'PHD',
    'VA',
    'IDR',
    'USD',
    'K24',
    'XL',
    'IM3',
    'SMS',
    'SIM',
  };

  // Small Indonesian / English connector words that should be lowercase in titles
  static const Set<String> _lowercaseConnectors = {
    'di',
    'ke',
    'dari',
    'dan',
    'yang',
    'untuk',
    'pada',
    'of',
    'and',
    'the',
    'for',
    'by',
    'in',
  };

  // ========================================================
  // COMPILED REGEX PATTERNS
  // ========================================================

  // 1. Bank transfer & channel prefixes (anchored at start)
  static final RegExp _transferPrefixRegex = RegExp(
    r'^\s*(?:'
    r'(?:TRSF|TRANSFER|TRF|TRFR)\s+E-?BANKING(?:\s+(?:CR|DB|DR))?|'
    r'(?:TRSF|TRANSFER|TRF|TRFR)\s+(?:ATMB|ATM|SMS|INTERNET|MOBILE|VA|BIF)(?:\s+(?:CR|DB|DR))?|'
    r'(?:TRSF|TRANSFER|TRF|TRFR)(?:\s+(?:CR|DB|DR))?|'
    r'BI-?FAST(?:\s+(?:CR|DB|DR))?|'
    r'BIF(?:\s+(?:CR|DB|DR))?|'
    r'LLG(?:\s+(?:CR|DB|DR))?|'
    r'RTGS(?:\s+(?:CR|DB|DR))?|'
    r'SKN(?:\s+(?:CR|DB|DR))?|'
    r'SWITCHING(?:\s+(?:CR|DB|DR))?|'
    r'AUTODEBET\b|'
    r'M-?BANKING\b|'
    r'QRIS[-_/\s]*|'
    r'Q-RIS[-_/\s]*|'
    r'(?:PEMBAYARAN|PEMBELIAN|TAGIHAN|BAYAR|BELI)\s+|'
    r'(?:TOPUP|TOP\s+UP|RELOAD)\s+|'
    r'(?:SETORAN\s+TUNAI|TARIK\s+TUNAI)\s+|'
    r'BELANJA\s+|'
    r'TIKET\s+|'
    r'TOKEN\s+|'
    r'(?:BCA|MANDIRI|BRI|BNI|BSI|CIMB|PERMATA|DANAMON)\s+VIRTUAL\s+ACCOUNT\b|'
    r'(?:BCA|MANDIRI|BRI|BNI|BSI|CIMB|PERMATA|DANAMON)\s+VA\b|'
    r'BRIVA\b'
    r')\s*',
    caseSensitive: false,
  );

  // 2. Embedded date stamps like 23/10, 23/10/2026, 23-10-26, 2026-10-23
  static final RegExp _dateRegex = RegExp(
    r'\b(?:\d{1,2}[/-]\d{1,2}(?:[/-]\d{2,4})?|\d{4}[/-]\d{1,2}[/-]\d{1,2})\b',
  );

  // 3. Time stamps like 14:30 or 14:30:15
  static final RegExp _timeRegex = RegExp(r'\b\d{1,2}:\d{2}(?::\d{2})?\b');

  // 4. Trace paths, slash codes, e.g. "0210/FTSCY/WS95011", "/WS95011"
  static final RegExp _tracePathRegex = RegExp(
    r'(?:\b\d{2,4}/[A-Z0-9/]+|/[A-Z0-9/]+)',
    caseSensitive: false,
  );

  // 5. Reference number keywords: "REF9012", "NO. REF 1234", "REF: 888"
  static final RegExp _referenceTagRegex = RegExp(
    r'\b(?:REF|NO\.?\s*REF)[0-9A-Z]*\b',
    caseSensitive: false,
  );

  // 6. Standalone numeric trace or transaction sequences: 4 to 12 digits (e.g. "98213", "0001020304")
  static final RegExp _numericCodeRegex = RegExp(r'\b\d{4,}\b');

  // 7. Terminal codes: "WS", "WS95011", "EDC", "POS"
  static final RegExp _terminalCodeRegex = RegExp(
    r'\b(?:WS\s*\d*|EDC\s*\d*|POS\s*\d*)\b',
    caseSensitive: false,
  );

  // 8. Location & branch suffixes: "-BDG-01", "-JKT-02", "-01", "-02", "BDG-01"
  static final RegExp _locationTerminalSuffixRegex = RegExp(
    r'[-_/\s]+(?:(?:BDG|JKT|SBY|SMG|DPS|MDN|BPN|KNG|PLB|BKS|TGR|YOG|SOLO|MLG)[-_/\s]*\d{1,3}|\d{1,3}|BDG|JKT|SBY|SMG|DPS|MDN|BPN|KNG|PLB|BKS|TGR|YOG|SOLO|MLG)\s*$',
    caseSensitive: false,
  );

  // 9. Direction / Currency suffix markers at line end: "CR", "DB", "DR", "IDR", "RP"
  static final RegExp _trailingMarkersRegex = RegExp(
    r'\s*\b(?:CR|DB|DR|K|D|IDR|RP)\b\s*$',
    caseSensitive: false,
  );

  // ========================================================
  // PUBLIC API
  // ========================================================

  /// Convenience method: returns cleaned string title directly.
  ///
  /// Examples:
  /// - `TRSF E-BANKING CR 23/10 98213 TOKOPEDIA WS` -> `Tokopedia`
  /// - `QRIS-KOPITIAM-BDG-01` -> `Kopitiam`
  static String clean(String rawText) {
    return normalize(rawText).cleanName;
  }

  /// Full normalization pipeline returning structured [MerchantNormalizationResult].
  static MerchantNormalizationResult normalize(String rawText) {
    final original = rawText.trim();
    if (original.isEmpty) {
      return const MerchantNormalizationResult(
        originalText: '',
        cleanName: 'Bank Transaction',
        categoryId: 'other',
        wasCleaned: false,
      );
    }

    final removedNoise = <String>[];
    String working = original;

    // Special Case: Handle internal bank fees & summary lines directly
    final upper = working.toUpperCase();
    if (upper.contains('BIAYA ADM') || upper.contains('ADMIN FEE') || upper.contains('BIAYA TRANSAKSI')) {
      final name = smartTitleCase(working);
      return MerchantNormalizationResult(
        originalText: original,
        cleanName: name,
        categoryId: 'other',
        wasCleaned: name != original,
        matchedBrand: null,
      );
    }
    if (upper.contains('SALDO AWAL') || upper.contains('SALDO AKHIR')) {
      final name = smartTitleCase(working);
      return MerchantNormalizationResult(
        originalText: original,
        cleanName: name,
        categoryId: 'other',
        wasCleaned: name != original,
        matchedBrand: null,
      );
    }

    // Step 1: Check if an exact curated brand matches the raw input
    final initialBrandMatch = _matchBrand(working);

    // Step 2: Apply multi-stage regex cleaning pipeline

    // 2a. Strip transfer & channel prefix (e.g., "TRSF E-BANKING CR ", "QRIS-", "BI-FAST ")
    final prefixMatch = _transferPrefixRegex.firstMatch(working);
    if (prefixMatch != null) {
      final noise = prefixMatch.group(0)!;
      removedNoise.add(noise.trim());
      working = working.substring(prefixMatch.end);
    }

    // 2b. Strip embedded trace paths (e.g., "0210/FTSCY/WS95011")
    working = working.replaceAllMapped(_tracePathRegex, (m) {
      final matchStr = m.group(0)!;
      removedNoise.add(matchStr.trim());
      return ' ';
    });

    // 2c. Strip embedded date stamps (e.g., "23/10", "14/10/2026")
    working = working.replaceAllMapped(_dateRegex, (m) {
      final matchStr = m.group(0)!;
      removedNoise.add(matchStr.trim());
      return ' ';
    });

    // 2d. Strip timestamps (e.g., "14:30")
    working = working.replaceAllMapped(_timeRegex, (m) {
      final matchStr = m.group(0)!;
      removedNoise.add(matchStr.trim());
      return ' ';
    });

    // 2e. Strip reference tags (e.g., "REF9012")
    working = working.replaceAllMapped(_referenceTagRegex, (m) {
      final matchStr = m.group(0)!;
      removedNoise.add(matchStr.trim());
      return ' ';
    });

    // 2f. Strip numeric trace / transaction numbers (e.g., "98213", "0001020304")
    working = working.replaceAllMapped(_numericCodeRegex, (m) {
      final matchStr = m.group(0)!;
      removedNoise.add(matchStr.trim());
      return ' ';
    });

    // 2g. Strip terminal codes (e.g., "WS", "EDC", "POS")
    working = working.replaceAllMapped(_terminalCodeRegex, (m) {
      final matchStr = m.group(0)!;
      removedNoise.add(matchStr.trim());
      return ' ';
    });

    // 2h. Strip trailing direction / currency markers (e.g., "CR", "DB")
    final trailingMatch = _trailingMarkersRegex.firstMatch(working);
    if (trailingMatch != null) {
      final noise = trailingMatch.group(0)!;
      removedNoise.add(noise.trim());
      working = working.substring(0, trailingMatch.start);
    }

    // 2i. Strip location & terminal suffix (e.g., "-BDG-01", "-01", "-JKT")
    final locSuffixMatch = _locationTerminalSuffixRegex.firstMatch(working);
    if (locSuffixMatch != null) {
      final noise = locSuffixMatch.group(0)!;
      removedNoise.add(noise.trim());
      working = working.substring(0, locSuffixMatch.start);
    }

    // 2j. Replace remaining dashes, underscores, and slashes separating merchant name tokens
    working = working.replaceAll(RegExp(r'[-_]+'), ' ');

    // 2k. Collapse whitespace
    working = working.replaceAll(RegExp(r'\s+'), ' ').trim();

    // Step 3: Check curated brand on the cleaned text or use initial brand match
    final cleanedBrandMatch = _matchBrand(working) ?? initialBrandMatch;

    if (cleanedBrandMatch != null) {
      return MerchantNormalizationResult(
        originalText: original,
        cleanName: cleanedBrandMatch.canonicalName,
        categoryId: cleanedBrandMatch.categoryId,
        wasCleaned: original != cleanedBrandMatch.canonicalName,
        matchedBrand: cleanedBrandMatch.canonicalName,
        removedNoise: removedNoise.where((s) => s.isNotEmpty).toList(),
      );
    }

    // Step 4: If empty after stripping (e.g. transfer with only code), fallback to generic title
    if (working.isEmpty) {
      final isCredit = original.toUpperCase().contains('CR') || original.toUpperCase().contains('MASUK');
      final fallbackName = isCredit ? 'Transfer Masuk' : 'Transfer Keluar';
      return MerchantNormalizationResult(
        originalText: original,
        cleanName: fallbackName,
        categoryId: isCredit ? 'income' : 'other',
        wasCleaned: true,
        removedNoise: removedNoise,
      );
    }

    // Step 5: Format arbitrary cleaned merchant name with Smart Title Casing
    final formattedName = smartTitleCase(working);

    return MerchantNormalizationResult(
      originalText: original,
      cleanName: formattedName,
      categoryId: _inferGenericCategory(formattedName),
      wasCleaned: original != formattedName,
      matchedBrand: null,
      removedNoise: removedNoise.where((s) => s.isNotEmpty).toList(),
    );
  }

  // ========================================================
  // SMART TITLE CASING & BRAND MATCHING
  // ========================================================

  /// Smartly title-cases words while preserving uppercase acronyms (PLN, BCA, KAI, etc.)
  /// and lowercase connecting words (di, ke, dari, dan, of, the, etc.)
  static String smartTitleCase(String text) {
    final tokens = text.trim().split(RegExp(r'\s+'));
    if (tokens.isEmpty) return text;

    final result = <String>[];

    for (int i = 0; i < tokens.length; i++) {
      final rawToken = tokens[i];
      if (rawToken.isEmpty) continue;

      final upper = rawToken.toUpperCase();
      final lower = rawToken.toLowerCase();

      // Check if word is a known uppercase acronym
      if (_uppercaseAcronyms.contains(upper)) {
        result.add(upper);
        continue;
      }

      // Check if word is a connecting particle (lowercase unless first word)
      if (i > 0 && _lowercaseConnectors.contains(lower)) {
        result.add(lower);
        continue;
      }

      // Special casing for words with apostrophe (e.g. McDonald's)
      if (lower.startsWith("mc") && lower.length > 2) {
        final rest = lower.substring(2);
        result.add('Mc${rest[0].toUpperCase()}${rest.substring(1)}');
        continue;
      }

      // Standard Title Case: capitalize first letter, lower remaining
      result.add(rawToken[0].toUpperCase() + rawToken.substring(1).toLowerCase());
    }

    return result.join(' ');
  }

  /// Matches string against known brand catalog using boundary checks
  static _BrandEntry? _matchBrand(String text) {
    if (text.isEmpty) return null;
    final lower = text.toLowerCase();

    for (final brand in _brands) {
      for (final keyword in brand.keywords) {
        // Use word or non-alphanumeric boundary check to prevent substring false positives
        final pattern = RegExp(
          '(?:^|[^a-z0-9])' + RegExp.escape(keyword) + r'(?:$|[^a-z0-9])',
          caseSensitive: false,
        );
        if (pattern.hasMatch(lower)) {
          return brand;
        }
      }
    }
    return null;
  }

  /// Heuristic fallback for category if brand is unknown
  static String _inferGenericCategory(String title) {
    final lower = title.toLowerCase();

    if (lower.contains('kopi') ||
        lower.contains('coffee') ||
        lower.contains('cafe') ||
        lower.contains('resto') ||
        lower.contains('bakso') ||
        lower.contains('mie') ||
        lower.contains('mart') ||
        lower.contains('food') ||
        lower.contains('warung')) {
      return 'food';
    }

    if (lower.contains('bensin') ||
        lower.contains('spbu') ||
        lower.contains('gas') ||
        lower.contains('fuel') ||
        lower.contains('parkir') ||
        lower.contains('toll') ||
        lower.contains('tol') ||
        lower.contains('trans') ||
        lower.contains('transport')) {
      return 'transport';
    }

    if (lower.contains('listrik') ||
        lower.contains('pdam') ||
        lower.contains('air') ||
        lower.contains('wifi') ||
        lower.contains('pulsa') ||
        lower.contains('tagihan')) {
      return 'utilities';
    }

    if (lower.contains('gaji') || lower.contains('salary') || lower.contains('payroll')) {
      return 'salary';
    }

    if (lower.contains('apotek') || lower.contains('klinik') || lower.contains('pharma')) {
      return 'health';
    }

    return 'other';
  }
}
