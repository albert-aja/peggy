import 'package:intl/intl.dart';
import 'package:peggy/data/models/transaction.dart';

/// Status of a captured bank push notification
enum CapturedNotificationStatus {
  pending,
  logged,
  dismissed,
  duplicate,
}

/// Mode of operation for bank notification auto-logging
enum AutoLogMode {
  /// Prompts in app or heads-up with 1-tap "Auto-Log" button (safe, default)
  oneTapReview,

  /// Instantly logs transaction to ledger automatically without manual tap
  instantSilentAutoLog,
}

/// Known supported Indonesian banking & e-wallet applications
class MonitoredBankApp {
  final String packageName;
  final String displayName;
  final String institutionCode;
  final String logoAsset;
  final int primaryColorHex;

  const MonitoredBankApp({
    required this.packageName,
    required this.displayName,
    required this.institutionCode,
    required this.logoAsset,
    required this.primaryColorHex,
  });

  static const List<MonitoredBankApp> supportedApps = [
    MonitoredBankApp(
      packageName: 'com.bca',
      displayName: 'BCA (Mobile / myBCA)',
      institutionCode: 'BCA',
      logoAsset: 'assets/img/bca.png',
      primaryColorHex: 0xFF003D79,
    ),
    MonitoredBankApp(
      packageName: 'com.bankmandiri.livin',
      displayName: 'Livin\' by Mandiri',
      institutionCode: 'MANDIRI',
      logoAsset: 'assets/img/mandiri.png',
      primaryColorHex: 0xFF00387A,
    ),
    MonitoredBankApp(
      packageName: 'id.co.bri.brimo',
      displayName: 'BRImo (Bank BRI)',
      institutionCode: 'BRI',
      logoAsset: 'assets/img/bri.png',
      primaryColorHex: 0xFF00529C,
    ),
    MonitoredBankApp(
      packageName: 'id.co.bni.mobilebanking',
      displayName: 'BNI Mobile / wondr',
      institutionCode: 'BNI',
      logoAsset: 'assets/img/bni.png',
      primaryColorHex: 0xFFF15A24,
    ),
    MonitoredBankApp(
      packageName: 'com.gojek.app',
      displayName: 'GoPay / Gojek',
      institutionCode: 'GOPAY',
      logoAsset: 'assets/img/gopay.png',
      primaryColorHex: 0xFF00AA13,
    ),
    MonitoredBankApp(
      packageName: 'ovo.id',
      displayName: 'OVO',
      institutionCode: 'OVO',
      logoAsset: 'assets/img/ovo.png',
      primaryColorHex: 0xFF4C2A86,
    ),
    MonitoredBankApp(
      packageName: 'id.dana',
      displayName: 'DANA Indonesia',
      institutionCode: 'DANA',
      logoAsset: 'assets/img/dana.png',
      primaryColorHex: 0xFF118EEA,
    ),
    MonitoredBankApp(
      packageName: 'com.shopee.id',
      displayName: 'ShopeePay',
      institutionCode: 'SHOPEEPAY',
      logoAsset: 'assets/img/shopee.png',
      primaryColorHex: 0xFFEE4D2D,
    ),
  ];

  static MonitoredBankApp? findByPackage(String packageName) {
    final lower = packageName.toLowerCase();
    for (final app in supportedApps) {
      if (lower.contains(app.packageName.toLowerCase()) ||
          app.packageName.toLowerCase().contains(lower)) {
        return app;
      }
    }
    // Fallback checks for common sub-packages
    if (lower.contains('bca')) return supportedApps[0];
    if (lower.contains('mandiri')) return supportedApps[1];
    if (lower.contains('bri')) return supportedApps[2];
    if (lower.contains('bni')) return supportedApps[3];
    if (lower.contains('gojek') || lower.contains('gopay')) return supportedApps[4];
    if (lower.contains('ovo')) return supportedApps[5];
    if (lower.contains('dana')) return supportedApps[6];
    if (lower.contains('shopee')) return supportedApps[7];
    return null;
  }
}

/// Represents an incoming push notification intercepted from a banking or e-wallet application
class CapturedBankNotification {
  final String id;
  final String packageName;
  final String appName;
  final String institutionCode;
  final String rawTitle;
  final String rawBody;
  final double amount;
  final TransactionType type;
  final String merchantOrBeneficiary;
  final int? targetPocketId;
  final String category;
  final DateTime timestamp;
  final CapturedNotificationStatus status;
  final String? loggedTransactionId;
  final double confidenceScore;

  const CapturedBankNotification({
    required this.id,
    required this.packageName,
    required this.appName,
    required this.institutionCode,
    required this.rawTitle,
    required this.rawBody,
    required this.amount,
    required this.type,
    required this.merchantOrBeneficiary,
    this.targetPocketId,
    required this.category,
    required this.timestamp,
    this.status = CapturedNotificationStatus.pending,
    this.loggedTransactionId,
    this.confidenceScore = 1.0,
  });

  String get formattedAmount {
    final formatter = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    return formatter.format(amount).replaceAll(',00', '');
  }

  String get merchantOrParty => merchantOrBeneficiary;

  String get relativeTime {
    final diff = DateTime.now().difference(timestamp);
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return DateFormat('dd MMM, HH:mm').format(timestamp);
  }

  CapturedBankNotification copyWith({
    String? id,
    String? packageName,
    String? appName,
    String? institutionCode,
    String? rawTitle,
    String? rawBody,
    double? amount,
    TransactionType? type,
    String? merchantOrBeneficiary,
    int? targetPocketId,
    String? category,
    DateTime? timestamp,
    CapturedNotificationStatus? status,
    String? loggedTransactionId,
    double? confidenceScore,
  }) {
    return CapturedBankNotification(
      id: id ?? this.id,
      packageName: packageName ?? this.packageName,
      appName: appName ?? this.appName,
      institutionCode: institutionCode ?? this.institutionCode,
      rawTitle: rawTitle ?? this.rawTitle,
      rawBody: rawBody ?? this.rawBody,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      merchantOrBeneficiary: merchantOrBeneficiary ?? this.merchantOrBeneficiary,
      targetPocketId: targetPocketId ?? this.targetPocketId,
      category: category ?? this.category,
      timestamp: timestamp ?? this.timestamp,
      status: status ?? this.status,
      loggedTransactionId: loggedTransactionId ?? this.loggedTransactionId,
      confidenceScore: confidenceScore ?? this.confidenceScore,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'packageName': packageName,
        'appName': appName,
        'institutionCode': institutionCode,
        'rawTitle': rawTitle,
        'rawBody': rawBody,
        'amount': amount,
        'type': type.name,
        'merchantOrBeneficiary': merchantOrBeneficiary,
        'targetPocketId': targetPocketId,
        'category': category,
        'timestamp': timestamp.toIso8601String(),
        'status': status.name,
        'loggedTransactionId': loggedTransactionId,
        'confidenceScore': confidenceScore,
      };

  factory CapturedBankNotification.fromJson(Map<String, dynamic> json) {
    return CapturedBankNotification(
      id: json['id'] as String,
      packageName: json['packageName'] as String? ?? '',
      appName: json['appName'] as String? ?? 'Banking App',
      institutionCode: json['institutionCode'] as String? ?? 'BANK',
      rawTitle: json['rawTitle'] as String? ?? '',
      rawBody: json['rawBody'] as String? ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      type: (json['type'] as String?) == 'income'
          ? TransactionType.income
          : TransactionType.expense,
      merchantOrBeneficiary: json['merchantOrBeneficiary'] as String? ?? 'Unknown',
      targetPocketId: json['targetPocketId'] as int?,
      category: json['category'] as String? ?? 'General',
      timestamp: json['timestamp'] != null
          ? DateTime.tryParse(json['timestamp'] as String) ?? DateTime.now()
          : DateTime.now(),
      status: CapturedNotificationStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => CapturedNotificationStatus.pending,
      ),
      loggedTransactionId: json['loggedTransactionId'] as String?,
      confidenceScore: (json['confidenceScore'] as num?)?.toDouble() ?? 1.0,
    );
  }
}

/// User preferences for the opt-in Android notification listener
class BankListenerPreferences {
  final bool isEnabled;
  final AutoLogMode autoLogMode;
  final double minAmountThreshold;
  final Map<String, bool> monitoredPackages;
  final int deduplicationWindowMinutes;
  final bool autoTagCategory;

  const BankListenerPreferences({
    this.isEnabled = false,
    this.autoLogMode = AutoLogMode.oneTapReview,
    this.minAmountThreshold = 0.0,
    this.monitoredPackages = const {
      'com.bca': true,
      'com.bankmandiri.livin': true,
      'id.co.bri.brimo': true,
      'id.co.bni.mobilebanking': true,
      'com.gojek.app': true,
      'ovo.id': true,
      'id.dana': true,
      'com.shopee.id': true,
    },
    this.deduplicationWindowMinutes = 5,
    this.autoTagCategory = true,
  });

  BankListenerPreferences copyWith({
    bool? isEnabled,
    AutoLogMode? autoLogMode,
    double? minAmountThreshold,
    Map<String, bool>? monitoredPackages,
    int? deduplicationWindowMinutes,
    bool? autoTagCategory,
  }) {
    return BankListenerPreferences(
      isEnabled: isEnabled ?? this.isEnabled,
      autoLogMode: autoLogMode ?? this.autoLogMode,
      minAmountThreshold: minAmountThreshold ?? this.minAmountThreshold,
      monitoredPackages: monitoredPackages ?? this.monitoredPackages,
      deduplicationWindowMinutes:
          deduplicationWindowMinutes ?? this.deduplicationWindowMinutes,
      autoTagCategory: autoTagCategory ?? this.autoTagCategory,
    );
  }

  Map<String, dynamic> toJson() => {
        'isEnabled': isEnabled,
        'autoLogMode': autoLogMode.name,
        'minAmountThreshold': minAmountThreshold,
        'monitoredPackages': monitoredPackages,
        'deduplicationWindowMinutes': deduplicationWindowMinutes,
        'autoTagCategory': autoTagCategory,
      };

  factory BankListenerPreferences.fromJson(Map<String, dynamic> json) {
    return BankListenerPreferences(
      isEnabled: json['isEnabled'] as bool? ?? false,
      autoLogMode: AutoLogMode.values.firstWhere(
        (e) => e.name == json['autoLogMode'],
        orElse: () => AutoLogMode.oneTapReview,
      ),
      minAmountThreshold: (json['minAmountThreshold'] as num?)?.toDouble() ?? 0.0,
      monitoredPackages: (json['monitoredPackages'] as Map<String, dynamic>?)?.map(
            (k, v) => MapEntry(k, v as bool),
          ) ??
          const {
            'com.bca': true,
            'com.bankmandiri.livin': true,
            'id.co.bri.brimo': true,
            'id.co.bni.mobilebanking': true,
            'com.gojek.app': true,
            'ovo.id': true,
            'id.dana': true,
            'com.shopee.id': true,
          },
      deduplicationWindowMinutes: json['deduplicationWindowMinutes'] as int? ?? 5,
      autoTagCategory: json['autoTagCategory'] as bool? ?? true,
    );
  }
}

/// Regex parsing engine for Indonesian banking & e-wallet push notifications
class BankNotificationParser {
  static final RegExp _amountRegex = RegExp(
    r'(?:Rp\.?|IDR)\s*([0-9]{1,3}(?:[.,][0-9]{3})*(?:[.,][0-9]{2})?|[0-9]+)',
    caseSensitive: false,
  );

  /// Parse incoming raw notification title & body into a structured [CapturedBankNotification]
  static CapturedBankNotification? parse({
    required String packageName,
    required String title,
    required String body,
    DateTime? timestamp,
  }) {
    final combined = '$title $body';
    final detectedApp = MonitoredBankApp.findByPackage(packageName);

    // If app not recognized by package, inspect title/body keywords
    final appName = detectedApp?.displayName ?? _detectAppNameFromText(combined);
    final institutionCode = detectedApp?.institutionCode ?? _detectInstitutionCode(combined);

    // Extract amount
    final amount = _extractAmount(combined);
    if (amount == null || amount <= 0) return null;

    // Detect transaction type (income vs expense)
    final type = _detectTransactionType(combined);

    // Extract merchant or counterparty name
    final merchant = _extractMerchant(combined, type);

    // Auto-detect category from merchant and text
    final category = _detectCategory(merchant, combined, type);

    final id = 'notif_${(timestamp ?? DateTime.now()).millisecondsSinceEpoch}_${amount.toInt()}';

    return CapturedBankNotification(
      id: id,
      packageName: packageName,
      appName: appName,
      institutionCode: institutionCode,
      rawTitle: title,
      rawBody: body,
      amount: amount,
      type: type,
      merchantOrBeneficiary: merchant,
      category: category,
      timestamp: timestamp ?? DateTime.now(),
      status: CapturedNotificationStatus.pending,
      confidenceScore: detectedApp != null ? 0.95 : 0.80,
    );
  }

  /// Extracts numeric amount from text containing Rupiah formats
  static double? _extractAmount(String text) {
    final match = _amountRegex.firstMatch(text);
    if (match == null) return null;

    String clean = match.group(1) ?? '';
    // Handle Indonesian dot as thousand separator e.g. "50.000" or "1.500.000,50"
    if (clean.contains('.') && clean.contains(',')) {
      clean = clean.replaceAll('.', '').replaceAll(',', '.');
    } else if (clean.contains('.')) {
      final parts = clean.split('.');
      if (parts.last.length == 3) {
        // Dot is thousand separator: 50.000 -> 50000
        clean = clean.replaceAll('.', '');
      } else {
        // Dot is decimal: 50.50 -> 50.50
      }
    } else if (clean.contains(',')) {
      final parts = clean.split(',');
      if (parts.last.length == 3) {
        clean = clean.replaceAll(',', '');
      } else {
        clean = clean.replaceAll(',', '.');
      }
    }
    return double.tryParse(clean);
  }

  /// Classifies transaction direction (expense vs income)
  static TransactionType _detectTransactionType(String text) {
    final lower = text.toLowerCase();
    const incomeKeywords = [
      'terima', 'menerima', 'transfer masuk', 'kredit', 'top up', 'topup',
      'cashback', 'pengembalian', 'received', 'incoming', 'masuk'
    ];
    for (final kw in incomeKeywords) {
      if (lower.contains(kw)) {
        return TransactionType.income;
      }
    }
    return TransactionType.expense;
  }

  /// Destructures merchant name or transfer recipient from text
  static String _extractMerchant(String text, TransactionType type) {
    // 1. QRIS patterns: "QRIS di <Merchant> Berhasil" or "pembayaran QRIS ke <Merchant>"
    final qrisRegex = RegExp(r'(?:qris|bayar|pembayaran)\s+(?:di|ke)\s+([a-zA-Z0-9\s&]+?)(?:\s+berhasil|\s+sukses|\.|$)', caseSensitive: false);
    final qrisMatch = qrisRegex.firstMatch(text);
    if (qrisMatch != null && qrisMatch.group(1)!.trim().isNotEmpty) {
      return qrisMatch.group(1)!.trim();
    }

    // 2. Transfer patterns: "ke <Recipient> berhasil" or "dari <Sender>"
    if (type == TransactionType.income) {
      final fromRegex = RegExp(r'dari\s+([a-zA-Z0-9\s&]+?)(?:\s+berhasil|\s+sukses|\.|$)', caseSensitive: false);
      final fromMatch = fromRegex.firstMatch(text);
      if (fromMatch != null && fromMatch.group(1)!.trim().isNotEmpty) {
        return fromMatch.group(1)!.trim();
      }
    } else {
      final toRegex = RegExp(r'ke\s+([a-zA-Z0-9\s&]+?)(?:\s+berhasil|\s+sukses|\.|$)', caseSensitive: false);
      final toMatch = toRegex.firstMatch(text);
      if (toMatch != null && toMatch.group(1)!.trim().isNotEmpty) {
        return toMatch.group(1)!.trim();
      }
    }

    // 3. Fallback to generic action verbs
    final forRegex = RegExp(r'untuk\s+([a-zA-Z0-9\s&]+?)(?:\s+berhasil|\s+sukses|\.|$)', caseSensitive: false);
    final forMatch = forRegex.firstMatch(text);
    if (forMatch != null && forMatch.group(1)!.trim().isNotEmpty) {
      return forMatch.group(1)!.trim();
    }

    return type == TransactionType.income ? 'Incoming Transfer' : 'Merchant Payment';
  }

  /// Heuristic rule engine for Indonesian spending categories
  static String _detectCategory(String merchant, String fullText, TransactionType type) {
    if (type == TransactionType.income) return 'Income / Transfer';

    final text = '${merchant.toLowerCase()} ${fullText.toLowerCase()}';

    if (text.contains('kopi') ||
        text.contains('starbucks') ||
        text.contains('kenangan') ||
        text.contains('makan') ||
        text.contains('restoran') ||
        text.contains('cafe') ||
        text.contains('gofood') ||
        text.contains('grabfood') ||
        text.contains('shopeefood') ||
        text.contains('mcdonald') ||
        text.contains('kfc') ||
        text.contains('hokben') ||
        text.contains('bakso') ||
        text.contains('mie')) {
      return 'Food & Drink';
    }

    if (text.contains('alfa') ||
        text.contains('indo') ||
        text.contains('mart') ||
        text.contains('supermarket') ||
        text.contains('hypermart') ||
        text.contains('sembako') ||
        text.contains('pasar') ||
        text.contains('sayur')) {
      return 'Groceries';
    }

    if (text.contains('spbu') ||
        text.contains('pertamina') ||
        text.contains('shell') ||
        text.contains('bensin') ||
        text.contains('goride') ||
        text.contains('gocar') ||
        text.contains('grab') ||
        text.contains('tol') ||
        text.contains('parkir') ||
        text.contains('ojol') ||
        text.contains('kereta') ||
        text.contains('krl') ||
        text.contains('mrt')) {
      return 'Transportation';
    }

    if (text.contains('pln') ||
        text.contains('listrik') ||
        text.contains('pdam') ||
        text.contains('air') ||
        text.contains('bpjs') ||
        text.contains('indihome') ||
        text.contains('wifi') ||
        text.contains('pulsa') ||
        text.contains('telkomsel') ||
        text.contains('xl') ||
        text.contains('tri')) {
      return 'Bills & Utilities';
    }

    if (text.contains('tokopedia') ||
        text.contains('shopee') ||
        text.contains('lazada') ||
        text.contains('blibli') ||
        text.contains('toko') ||
        text.contains('fashion') ||
        text.contains('baju') ||
        text.contains('sepatu') ||
        text.contains('uniqlo')) {
      return 'Shopping';
    }

    if (text.contains('apotek') ||
        text.contains('kimia farma') ||
        text.contains('k24') ||
        text.contains('dokter') ||
        text.contains('rumah sakit') ||
        text.contains('halodoc')) {
      return 'Health & Medical';
    }

    if (text.contains('netflix') ||
        text.contains('spotify') ||
        text.contains('bioskop') ||
        text.contains('xxi') ||
        text.contains('cgv') ||
        text.contains('steam')) {
      return 'Entertainment';
    }

    return 'General Expense';
  }

  static String _detectAppNameFromText(String text) {
    final lower = text.toLowerCase();
    if (lower.contains('bca')) return 'BCA';
    if (lower.contains('mandiri') || lower.contains('livin')) return 'Livin\' by Mandiri';
    if (lower.contains('brimo') || lower.contains('bri')) return 'BRImo';
    if (lower.contains('bni')) return 'BNI Mobile';
    if (lower.contains('gopay') || lower.contains('gojek')) return 'GoPay';
    if (lower.contains('ovo')) return 'OVO';
    if (lower.contains('dana')) return 'DANA';
    if (lower.contains('shopee')) return 'ShopeePay';
    return 'Bank / E-Wallet';
  }

  static String _detectInstitutionCode(String text) {
    final lower = text.toLowerCase();
    if (lower.contains('bca')) return 'BCA';
    if (lower.contains('mandiri')) return 'MANDIRI';
    if (lower.contains('bri')) return 'BRI';
    if (lower.contains('bni')) return 'BNI';
    if (lower.contains('gopay')) return 'GOPAY';
    if (lower.contains('ovo')) return 'OVO';
    if (lower.contains('dana')) return 'DANA';
    if (lower.contains('shopee')) return 'SHOPEEPAY';
    return 'BANK';
  }
}
