/// QRIS (Quick Response Code Indonesian Standard) Destructuring Engine
/// Follows EMV QR Code Specification for Payment Systems & Bank Indonesia ASPI Standard
library;

class AcquirerInfo {
  final String name;
  final String institutionId;
  final String? code;

  const AcquirerInfo({
    required this.name,
    required this.institutionId,
    this.code,
  });
}

class QrisData {
  final String? merchantName;
  final String? merchantCity;
  final String? postalCode;
  final String? merchantCategory;
  final String? mcc;
  final double? amount;
  final String? currency;
  final String? pointOfInitiation; // '11' = Static QR, '12' = Dynamic QR
  final String? countryCode;
  final String? nmid;
  final String? acquirerId;
  final String? acquirerName;
  final String? acquirerInstitutionId;
  final String? guid;
  final String? terminalId;
  final String? billNumber;
  final String? referenceLabel;
  final String? storeLabel;
  final String? customerLabel;
  final String? transactionReference;
  final String? invoiceNumber;
  final String? rawData;

  QrisData({
    this.merchantName,
    this.merchantCity,
    this.postalCode,
    this.merchantCategory,
    this.mcc,
    this.amount,
    this.currency = 'IDR',
    this.pointOfInitiation,
    this.countryCode = 'ID',
    this.nmid,
    this.acquirerId,
    this.acquirerName,
    this.acquirerInstitutionId,
    this.guid,
    this.terminalId,
    this.billNumber,
    this.referenceLabel,
    this.storeLabel,
    this.customerLabel,
    this.transactionReference,
    this.invoiceNumber,
    this.rawData,
  });

  /// Check if QRIS contains valid transaction data
  bool get isValid => (merchantName != null && merchantName!.trim().isNotEmpty) || (nmid != null && nmid!.isNotEmpty);

  /// True if Dynamic QRIS (Amount is fixed and pre-populated)
  bool get isDynamic => pointOfInitiation == '12' || (amount != null && amount! > 0);

  /// True if Static QRIS (Requires user to manually enter the payment amount)
  bool get isStatic => !isDynamic;

  /// Get suggested category based on MCC or merchant name keywords
  String getSuggestedCategory() {
    final code = (mcc ?? merchantCategory ?? '').toLowerCase();
    final name = (merchantName ?? '').toLowerCase();

    // 1. Check MCC first (ISO 18245 / EMV standard)
    if (code.startsWith('581') || // Eating places, restaurants, fast food
        code.startsWith('541') || // Grocery stores, supermarkets
        code.startsWith('542') || // Meat markets
        code.startsWith('549')) {
      return 'Food';
    } else if (code.startsWith('53') || // Department stores
        code.startsWith('56') || // Apparel, clothing
        code.startsWith('57') || // Furniture, electronics
        code.startsWith('592') ||
        code.startsWith('596') ||
        code.startsWith('599')) {
      return 'Shopping';
    } else if (code.startsWith('41') || // Passenger transport, taxis, trains
        code.startsWith('45') || // Airlines
        code.startsWith('47') || // Transportation services
        code.startsWith('554') || // Gas/petrol stations
        code.startsWith('752')) { // Parking
      return 'Transport';
    } else if (code.startsWith('78') || // Motion pictures, theaters
        code.startsWith('79') || // Amusement, gaming, entertainment
        code.startsWith('5813') || // Bars/clubs
        code.startsWith('597')) {
      return 'Entertainment';
    } else if (code.startsWith('80') || // Doctors, hospitals, pharmacies
        code.startsWith('5912')) { // Drug stores
      return 'Health';
    } else if (code.startsWith('48') || // Telecommunications, cable, utilities
        code.startsWith('49')) { // Electric, gas, water
      return 'Utilities';
    }

    // 2. Keyword fallback on merchant name
    if (name.contains('kopi') ||
        name.contains('cafe') ||
        name.contains('coffee') ||
        name.contains('resto') ||
        name.contains('bakso') ||
        name.contains('warung') ||
        name.contains('kitchen') ||
        name.contains('food') ||
        name.contains('mart') ||
        name.contains('indomaret') ||
        name.contains('alfamart')) {
      return 'Food';
    } else if (name.contains('trans') ||
        name.contains('grab') ||
        name.contains('gojek') ||
        name.contains('taxi') ||
        name.contains('parkir') ||
        name.contains('parking') ||
        name.contains('bensin') ||
        name.contains('spbu') ||
        name.contains('pertamina')) {
      return 'Transport';
    } else if (name.contains('cinema') ||
        name.contains('xxi') ||
        name.contains('cgv') ||
        name.contains('karaoke') ||
        name.contains('game') ||
        name.contains('billiard')) {
      return 'Entertainment';
    } else if (name.contains('apotek') ||
        name.contains('klinik') ||
        name.contains('farma') ||
        name.contains('hospital') ||
        name.contains('dental') ||
        name.contains('medika')) {
      return 'Health';
    } else if (name.contains('pln') ||
        name.contains('pdam') ||
        name.contains('pulsa') ||
        name.contains('wifi') ||
        name.contains('telkom')) {
      return 'Utilities';
    }

    return 'Shopping';
  }
}

class QrisParser {
  /// Known National Acquirer Prefix Mapping for Indonesian QRIS
  static const Map<String, AcquirerInfo> acquirerCodeMap = {
    '93600002': AcquirerInfo(name: 'Bank Central Asia (BCA)', institutionId: 'inst_bca', code: 'BCA'),
    '93600014': AcquirerInfo(name: 'Bank Mandiri', institutionId: 'inst_mandiri', code: 'MANDIRI'),
    '93600008': AcquirerInfo(name: 'Bank Rakyat Indonesia (BRI)', institutionId: 'inst_bri', code: 'BRI'),
    '93600009': AcquirerInfo(name: 'Bank Negara Indonesia (BNI)', institutionId: 'inst_bni', code: 'BNI'),
    '93600811': AcquirerInfo(name: 'Bank Syariah Indonesia (BSI)', institutionId: 'inst_bsi', code: 'BSI'),
    '93600542': AcquirerInfo(name: 'Bank Jago', institutionId: 'inst_jago', code: 'JAGO'),
    '93600022': AcquirerInfo(name: 'CIMB Niaga', institutionId: 'inst_cimb', code: 'CIMB'),
    '93600013': AcquirerInfo(name: 'Permata Bank', institutionId: 'inst_permata', code: 'PERMATA'),
    '93600914': AcquirerInfo(name: 'GoPay', institutionId: 'inst_gopay', code: 'GOPAY'),
    '93600918': AcquirerInfo(name: 'ShopeePay', institutionId: 'inst_shopee', code: 'SHOPEEPAY'),
    '93600912': AcquirerInfo(name: 'OVO', institutionId: 'inst_ovo', code: 'OVO'),
    '93600911': AcquirerInfo(name: 'DANA', institutionId: 'inst_dana', code: 'DANA'),
    '93600999': AcquirerInfo(name: 'LinkAja', institutionId: 'inst_linkaja', code: 'LINKAJA'),
  };

  /// Parse QRIS code string into structured [QrisData]
  static QrisData parseQris(String qrData) {
    if (qrData.isEmpty) return QrisData(rawData: qrData);

    try {
      final tags = _parseTlv(qrData);
      if (tags.containsKey('59') || tags.containsKey('51') || tags.containsKey('00')) {
        return _extractQrisFromTags(tags, qrData);
      }

      // If strict TLV didn't capture merchant name, try sliding pattern matching
      final fallbackTags = _slidingTlvExtract(qrData);
      if (fallbackTags.containsKey('59') || fallbackTags.containsKey('51')) {
        return _extractQrisFromTags(fallbackTags, qrData);
      }

      return _parseGenericQr(qrData);
    } catch (_) {
      return _parseGenericQr(qrData);
    }
  }

  /// Sequential EMVCo TLV (Tag-Length-Value) parser
  static Map<String, String> _parseTlv(String data) {
    final Map<String, String> tags = {};
    int index = 0;

    while (index + 4 <= data.length) {
      final tag = data.substring(index, index + 2);
      final lenStr = data.substring(index + 2, index + 4);
      final len = int.tryParse(lenStr);

      if (len == null || len < 0 || index + 4 + len > data.length) {
        // Attempt recovery by skipping 1 char if not valid TLV header
        index++;
        continue;
      }

      final value = data.substring(index + 4, index + 4 + len);
      tags[tag] = value;
      index += 4 + len;
    }

    return tags;
  }

  /// Sliding regex extraction for corrupt or truncated QRIS strings
  static Map<String, String> _slidingTlvExtract(String data) {
    final Map<String, String> tags = {};

    // Common tags: 01 (point of initiation), 54 (amount), 59 (merchant), 60 (city), 52 (mcc), 51 (nmid)
    final tagRegex = RegExp(r'(01|26|51|52|53|54|58|59|60|61|62)(\d{2})');
    final matches = tagRegex.allMatches(data);

    for (final match in matches) {
      final tag = match.group(1)!;
      final len = int.tryParse(match.group(2)!);
      if (len != null) {
        final valStart = match.end;
        if (valStart + len <= data.length) {
          final val = data.substring(valStart, valStart + len);
          tags[tag] = val;
        }
      }
    }

    return tags;
  }

  /// Construct comprehensive [QrisData] from parsed TLV dictionary
  static QrisData _extractQrisFromTags(Map<String, String> tags, String rawData) {
    final pointOfInitiation = tags['01'];
    final mcc = tags['52'];
    final currencyCode = tags['53'];
    final currency = currencyCode == '360' ? 'IDR' : (currencyCode ?? 'IDR');
    final amount = _parseAmount(tags['54']);
    final countryCode = tags['58'] ?? 'ID';
    final merchantName = tags['59']?.trim();
    final merchantCity = tags['60']?.trim();
    final postalCode = tags['61']?.trim();

    // Destructure Tag 51 (NMID)
    String? nmid;
    if (tags.containsKey('51')) {
      final sub51 = _parseTlv(tags['51']!);
      nmid = sub51['01'] ?? tags['51'];
    }

    // Destructure Merchant Account Information (Tags 26 to 45) to detect Acquirer
    String? guid;
    String? acquirerId;
    String? acquirerName;
    String? acquirerInstId;

    for (int t = 26; t <= 45; t++) {
      final tagKey = t.toString().padLeft(2, '0');
      if (tags.containsKey(tagKey)) {
        final subTags = _parseTlv(tags[tagKey]!);
        if (subTags.containsKey('00')) {
          guid ??= subTags['00'];
        }
        final candidateAcquirer = subTags['01'] ?? subTags['02'];
        if (candidateAcquirer != null) {
          final matched = _matchAcquirer(candidateAcquirer, subTags['00']);
          if (matched != null) {
            acquirerId = candidateAcquirer;
            acquirerName = matched.name;
            acquirerInstId = matched.institutionId;
            break;
          }
        }
      }
    }

    // Fallback acquirer detection via NMID, GUID, or full raw string
    if (acquirerInstId == null) {
      if (nmid != null) {
        final matched = _matchAcquirer(nmid, guid);
        if (matched != null) {
          acquirerName = matched.name;
          acquirerInstId = matched.institutionId;
        }
      }
      if (acquirerInstId == null && guid != null) {
        final matched = _matchAcquirer('', guid);
        if (matched != null) {
          acquirerName = matched.name;
          acquirerInstId = matched.institutionId;
        }
      }
      if (acquirerInstId == null) {
        final matched = _matchAcquirer(rawData, rawData);
        if (matched != null) {
          acquirerName = matched.name;
          acquirerInstId = matched.institutionId;
        }
      }
    }

    // Destructure Tag 62 (Additional Data Field)
    String? billNumber;
    String? referenceLabel;
    String? storeLabel;
    String? terminalId = tags['31'];
    String? customerLabel;

    if (tags.containsKey('62')) {
      final sub62 = _parseTlv(tags['62']!);
      billNumber = sub62['01'];
      storeLabel = sub62['03'];
      referenceLabel = sub62['05'];
      customerLabel = sub62['06'];
      terminalId = sub62['07'] ?? terminalId;
    }

    return QrisData(
      merchantName: merchantName,
      merchantCity: merchantCity,
      postalCode: postalCode,
      merchantCategory: mcc,
      mcc: mcc,
      amount: amount,
      currency: currency,
      pointOfInitiation: pointOfInitiation,
      countryCode: countryCode,
      nmid: nmid,
      acquirerId: acquirerId,
      acquirerName: acquirerName,
      acquirerInstitutionId: acquirerInstId,
      guid: guid,
      terminalId: terminalId,
      billNumber: billNumber,
      referenceLabel: referenceLabel,
      storeLabel: storeLabel,
      customerLabel: customerLabel,
      transactionReference: referenceLabel ?? billNumber,
      invoiceNumber: billNumber,
      rawData: rawData,
    );
  }

  /// Match acquirer code, NMID, or GUID against known Indonesian financial institutions
  static AcquirerInfo? _matchAcquirer(String codeOrNmid, String? guid) {
    // 1. Direct national code prefix lookup (e.g. 93600002)
    for (final entry in acquirerCodeMap.entries) {
      if (codeOrNmid.contains(entry.key)) {
        return entry.value;
      }
    }

    // 2. GUID domain matching (e.g. COM.BCA.WWW or ID.CO.MANDIRI)
    final g = (guid ?? '').toUpperCase();
    if (g.contains('BCA')) return acquirerCodeMap['93600002'];
    if (g.contains('MANDIRI')) return acquirerCodeMap['93600014'];
    if (g.contains('BRI')) return acquirerCodeMap['93600008'];
    if (g.contains('BNI')) return acquirerCodeMap['93600009'];
    if (g.contains('BSI') || g.contains('SYARIAH')) return acquirerCodeMap['93600811'];
    if (g.contains('GOPAY') || g.contains('GOJEK') || g.contains('DOMPET')) return acquirerCodeMap['93600914'];
    if (g.contains('SHOPEE') || g.contains('AIRPAY')) return acquirerCodeMap['93600918'];
    if (g.contains('OVO') || g.contains('VISIONET')) return acquirerCodeMap['93600912'];
    if (g.contains('DANA') || g.contains('ESPAY')) return acquirerCodeMap['93600911'];
    if (g.contains('LINKAJA') || g.contains('FINTEK')) return acquirerCodeMap['93600999'];
    if (g.contains('CIMB')) return acquirerCodeMap['93600022'];
    if (g.contains('PERMATA')) return acquirerCodeMap['93600013'];
    if (g.contains('JAGO') || g.contains('ARTOS')) return acquirerCodeMap['93600542'];

    return null;
  }

  static double? _parseAmount(String? amtStr) {
    if (amtStr == null || amtStr.trim().isEmpty) return null;
    try {
      final parsed = double.tryParse(amtStr.trim());
      if (parsed != null && parsed > 0) return parsed;
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Generic delimiter fallback for non-standard QR codes
  static QrisData _parseGenericQr(String data) {
    String? merchantName;
    double? amount;

    if (data.contains('|')) {
      final parts = data.split('|');
      if (parts.isNotEmpty) merchantName = parts[0];
      if (parts.length > 1) amount = double.tryParse(parts[1]);
    } else if (data.contains(';')) {
      final parts = data.split(';');
      if (parts.isNotEmpty) merchantName = parts[0];
      if (parts.length > 1) amount = double.tryParse(parts[1]);
    } else {
      merchantName = data.length > 40 ? data.substring(0, 40) : data;
    }

    return QrisData(
      merchantName: merchantName,
      amount: amount,
      rawData: data,
    );
  }
}
