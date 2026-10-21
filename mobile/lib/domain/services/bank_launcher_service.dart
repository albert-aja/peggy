import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

class BankAppInfo {
  final String institutionId;
  final String displayName;
  final String shortName;
  final String androidPackage;
  final List<String> androidAlternatePackages;
  final String? iosScheme;
  final String? fallbackWebUrl;
  final Color brandColor;

  const BankAppInfo({
    required this.institutionId,
    required this.displayName,
    required this.shortName,
    required this.androidPackage,
    this.androidAlternatePackages = const [],
    this.iosScheme,
    this.fallbackWebUrl,
    required this.brandColor,
  });

  String get playStoreUrl => 'https://play.google.com/store/apps/details?id=$androidPackage';
}

/// Service to handle deep-linking into Indonesian m-banking and e-wallet apps
class BankLauncherService {
  static final BankLauncherService _instance = BankLauncherService._internal();
  factory BankLauncherService() => _instance;
  BankLauncherService._internal();

  /// Curated registry of Indonesian banking and e-wallet apps
  static const Map<String, BankAppInfo> registeredApps = {
    'inst_bca': BankAppInfo(
      institutionId: 'inst_bca',
      displayName: 'BCA Mobile',
      shortName: 'BCA',
      androidPackage: 'id.co.bca.mobile.banking',
      androidAlternatePackages: ['com.bca.mybca'],
      iosScheme: 'bca://',
      fallbackWebUrl: 'https://www.klikbca.com',
      brandColor: Color(0xFF005BAC),
    ),
    'inst_mandiri': BankAppInfo(
      institutionId: 'inst_mandiri',
      displayName: 'Livin by Mandiri',
      shortName: 'Mandiri',
      androidPackage: 'id.co.bankmandiri.livin',
      iosScheme: 'livin://',
      fallbackWebUrl: 'https://bankmandiri.co.id',
      brandColor: Color(0xFF003876),
    ),
    'inst_bri': BankAppInfo(
      institutionId: 'inst_bri',
      displayName: 'BRImo',
      shortName: 'BRI',
      androidPackage: 'id.co.bri.brimo',
      iosScheme: 'brimo://',
      fallbackWebUrl: 'https://bri.co.id',
      brandColor: Color(0xFF00529C),
    ),
    'inst_bni': BankAppInfo(
      institutionId: 'inst_bni',
      displayName: 'wondr by BNI',
      shortName: 'BNI',
      androidPackage: 'id.co.bni.wondr',
      androidAlternatePackages: ['src.mbs.bnismart'],
      iosScheme: 'wondr://',
      fallbackWebUrl: 'https://bni.co.id',
      brandColor: Color(0xFFE55300),
    ),
    'inst_bsi': BankAppInfo(
      institutionId: 'inst_bsi',
      displayName: 'BSI Mobile',
      shortName: 'BSI',
      androidPackage: 'com.bsi.mobile',
      iosScheme: 'bsimobile://',
      fallbackWebUrl: 'https://bankbsi.co.id',
      brandColor: Color(0xFF00A39D),
    ),
    'inst_jago': BankAppInfo(
      institutionId: 'inst_jago',
      displayName: 'Bank Jago',
      shortName: 'Jago',
      androidPackage: 'com.jago',
      iosScheme: 'jago://',
      fallbackWebUrl: 'https://jago.com',
      brandColor: Color(0xFF7A38FF),
    ),
    'inst_cimb': BankAppInfo(
      institutionId: 'inst_cimb',
      displayName: 'OCTO Mobile',
      shortName: 'CIMB',
      androidPackage: 'id.co.cimbniaga.octomobile',
      iosScheme: 'octomobile://',
      fallbackWebUrl: 'https://cimbniaga.co.id',
      brandColor: Color(0xFFED1B2D),
    ),
    'inst_permata': BankAppInfo(
      institutionId: 'inst_permata',
      displayName: 'Permata ME',
      shortName: 'Permata',
      androidPackage: 'net.myinfosys.permata.mobile',
      iosScheme: 'permatamobile://',
      fallbackWebUrl: 'https://permatabank.com',
      brandColor: Color(0xFF86BC25),
    ),
    'inst_gopay': BankAppInfo(
      institutionId: 'inst_gopay',
      displayName: 'GoPay',
      shortName: 'GoPay',
      androidPackage: 'com.gopay.wallet',
      androidAlternatePackages: ['com.gojek.app'],
      iosScheme: 'gopay://',
      fallbackWebUrl: 'https://gopay.co.id',
      brandColor: Color(0xFF00AED6),
    ),
    'inst_ovo': BankAppInfo(
      institutionId: 'inst_ovo',
      displayName: 'OVO',
      shortName: 'OVO',
      androidPackage: 'ovo.id',
      iosScheme: 'ovo://',
      fallbackWebUrl: 'https://ovo.id',
      brandColor: Color(0xFF4C2A86),
    ),
    'inst_dana': BankAppInfo(
      institutionId: 'inst_dana',
      displayName: 'DANA',
      shortName: 'DANA',
      androidPackage: 'id.dana',
      iosScheme: 'dana://',
      fallbackWebUrl: 'https://dana.id',
      brandColor: Color(0xFF118EEA),
    ),
    'inst_shopee': BankAppInfo(
      institutionId: 'inst_shopee',
      displayName: 'ShopeePay',
      shortName: 'ShopeePay',
      androidPackage: 'com.shopee.id',
      iosScheme: 'shopeeid://',
      fallbackWebUrl: 'https://shopeepay.co.id',
      brandColor: Color(0xFFEE4D2D),
    ),
    'inst_linkaja': BankAppInfo(
      institutionId: 'inst_linkaja',
      displayName: 'LinkAja',
      shortName: 'LinkAja',
      androidPackage: 'com.telkom.mwallet',
      iosScheme: 'linkaja://',
      fallbackWebUrl: 'https://linkaja.id',
      brandColor: Color(0xFFE2211C),
    ),
  };

  /// Find bank app info by institution ID
  BankAppInfo? getAppForInstitution(String? institutionId) {
    if (institutionId == null) return null;
    final normalized = institutionId.toLowerCase().trim();
    if (registeredApps.containsKey(normalized)) {
      return registeredApps[normalized];
    }
    // Try matching without 'inst_' prefix
    final withPrefix = normalized.startsWith('inst_') ? normalized : 'inst_$normalized';
    if (registeredApps.containsKey(withPrefix)) {
      return registeredApps[withPrefix];
    }
    return findAppByKeyword(normalized);
  }

  /// Fuzzy match bank app info by pocket name, institution name, or keyword
  BankAppInfo? findAppByKeyword(String? query) {
    if (query == null || query.trim().isEmpty) return null;
    final q = query.toLowerCase();

    for (final app in registeredApps.values) {
      if (q.contains(app.shortName.toLowerCase()) ||
          q.contains(app.displayName.toLowerCase()) ||
          app.institutionId.contains(q)) {
        return app;
      }
    }
    return null;
  }

  /// Launch the bank app via URL scheme, package intent, or Play Store fallback
  Future<bool> launchBankApp(
    BankAppInfo info, {
    String? fallbackUrl,
  }) async {
    // 1. Try iOS scheme or custom URI scheme first if available
    if (info.iosScheme != null) {
      final schemeUri = Uri.parse(info.iosScheme!);
      try {
        if (await canLaunchUrl(schemeUri)) {
          return await launchUrl(schemeUri, mode: LaunchMode.externalApplication);
        }
      } catch (_) {
        // Fall through
      }
    }

    // 2. Try Android package intent via market:// or android-app://
    final androidMarketUri = Uri.parse('market://details?id=${info.androidPackage}');
    try {
      if (await canLaunchUrl(androidMarketUri)) {
        return await launchUrl(androidMarketUri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      // Fall through
    }

    // 3. Try Play Store Web / fallback web URL
    final targetUrl = fallbackUrl ?? info.fallbackWebUrl ?? info.playStoreUrl;
    final webUri = Uri.parse(targetUrl);
    try {
      return await launchUrl(webUri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  /// Copy payment amount and details to clipboard so user can paste into m-banking
  Future<void> copyPaymentDetails({
    required double amount,
    String? merchant,
    String? billNumber,
  }) async {
    final amtFormatted = amount.toStringAsFixed(0);
    // Also copy raw amount to clipboard buffer for instant pasting into bank app transfer field
    await Clipboard.setData(ClipboardData(text: amtFormatted));
  }

  /// Guided Payment Handoff bottom sheet / dialog
  Future<void> showPaymentHandoffSheet({
    required BuildContext context,
    required BankAppInfo bankApp,
    required double amount,
    String? merchant,
    String? billNumber,
    bool isQris = false,
  }) async {
    await copyPaymentDetails(amount: amount, merchant: merchant, billNumber: billNumber);

    if (!context.mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: bankApp.brandColor.withValues(alpha: 0.15),
                    child: Icon(
                      isQris ? Icons.qr_code_scanner : Icons.account_balance,
                      color: bankApp.brandColor,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Payment Handoff',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey[600],
                            letterSpacing: 0.5,
                          ),
                        ),
                        Text(
                          'Continue in ${bankApp.displayName}',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: bankApp.brandColor.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: bankApp.brandColor.withValues(alpha: 0.2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (merchant != null && merchant.isNotEmpty) ...[
                      Text(
                        merchant,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                    ],
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Amount to Pay',
                          style: TextStyle(fontSize: 13, color: Colors.grey[700]),
                        ),
                        Row(
                          children: [
                            Text(
                              'Rp ${amount.toStringAsFixed(0)}',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: bankApp.brandColor,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(Icons.check_circle, size: 16, color: Colors.green),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.green.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        '✓ Amount copied to clipboard',
                        style: TextStyle(fontSize: 11, color: Colors.green, fontWeight: FontWeight.w500),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                isQris
                    ? '1. Peggy has logged this transaction.\n2. In ${bankApp.displayName}, tap QRIS Scan to complete payment.\n3. The amount is copied if you need to paste it.'
                    : '1. Peggy has logged this transaction.\n2. Open ${bankApp.displayName} to complete your transfer/payment.\n3. The exact amount is copied to your clipboard.',
                style: TextStyle(fontSize: 13, color: Colors.grey[700], height: 1.4),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: bankApp.brandColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.launch, size: 18),
                  label: Text(
                    'Open ${bankApp.displayName}',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  onPressed: () async {
                    Navigator.pop(ctx);
                    await launchBankApp(bankApp);
                  },
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Done in Peggy (Skip Bank App)'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
