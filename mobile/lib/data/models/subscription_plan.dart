import 'package:flutter/material.dart';

/// Subscription tier levels in Peggy.
enum SubscriptionTier {
  free,
  pro,
  ultimate;

  String get displayName {
    switch (this) {
      case SubscriptionTier.free:
        return 'Peggy Free';
      case SubscriptionTier.pro:
        return 'Peggy Pro';
      case SubscriptionTier.ultimate:
        return 'Peggy Ultimate';
    }
  }

  String get badgeLabel {
    switch (this) {
      case SubscriptionTier.free:
        return 'FREE';
      case SubscriptionTier.pro:
        return 'PRO';
      case SubscriptionTier.ultimate:
        return 'ULTIMATE';
    }
  }

  Color get primaryColor {
    switch (this) {
      case SubscriptionTier.free:
        return const Color(0xFF64748B); // Slate
      case SubscriptionTier.pro:
        return const Color(0xFF10B981); // Emerald
      case SubscriptionTier.ultimate:
        return const Color(0xFF8B5CF6); // Purple/Amethyst
    }
  }

  Color get accentGold {
    switch (this) {
      case SubscriptionTier.free:
        return const Color(0xFF94A3B8);
      case SubscriptionTier.pro:
        return const Color(0xFFF59E0B); // Amber Gold
      case SubscriptionTier.ultimate:
        return const Color(0xFFEC4899); // Pink/Rose Gold
    }
  }

  int get pocketLimit {
    switch (this) {
      case SubscriptionTier.free:
        return 3;
      case SubscriptionTier.pro:
        return 999;
      case SubscriptionTier.ultimate:
        return 999;
    }
  }

  int get monthlyAiCredits {
    switch (this) {
      case SubscriptionTier.free:
        return 10;
      case SubscriptionTier.pro:
        return 500;
      case SubscriptionTier.ultimate:
        return 999999; // Unlimited
    }
  }

  static SubscriptionTier fromString(String? val) {
    if (val == null) return SubscriptionTier.free;
    switch (val.toLowerCase().trim()) {
      case 'pro':
        return SubscriptionTier.pro;
      case 'ultimate':
      case 'family':
      case 'vip':
        return SubscriptionTier.ultimate;
      default:
        return SubscriptionTier.free;
    }
  }
}

/// Billing duration cycle.
enum SubscriptionBillingPeriod {
  monthly,
  yearly,
  lifetime;

  String get displayName {
    switch (this) {
      case SubscriptionBillingPeriod.monthly:
        return 'Monthly';
      case SubscriptionBillingPeriod.yearly:
        return 'Yearly';
      case SubscriptionBillingPeriod.lifetime:
        return 'Lifetime';
    }
  }

  static SubscriptionBillingPeriod fromString(String? val) {
    if (val == null) return SubscriptionBillingPeriod.monthly;
    switch (val.toLowerCase().trim()) {
      case 'yearly':
      case 'annual':
        return SubscriptionBillingPeriod.yearly;
      case 'lifetime':
        return SubscriptionBillingPeriod.lifetime;
      default:
        return SubscriptionBillingPeriod.monthly;
    }
  }
}

/// Subscription active lifecycle state.
enum SubscriptionStatus {
  active,
  trialing,
  gracePeriod,
  expired;

  bool get isValid => this == SubscriptionStatus.active || this == SubscriptionStatus.trialing;

  static SubscriptionStatus fromString(String? val) {
    if (val == null) return SubscriptionStatus.active;
    switch (val.toLowerCase().trim()) {
      case 'trialing':
        return SubscriptionStatus.trialing;
      case 'grace_period':
      case 'graceperiod':
        return SubscriptionStatus.gracePeriod;
      case 'expired':
      case 'cancelled':
        return SubscriptionStatus.expired;
      default:
        return SubscriptionStatus.active;
    }
  }
}

/// Individual feature entitlement descriptor.
class SubscriptionFeatureItem {
  final String featureId;
  final String title;
  final String description;
  final String category;
  final IconData icon;
  final bool isFree;
  final bool isPro;
  final bool isUltimate;
  final String? quotaText;

  const SubscriptionFeatureItem({
    required this.featureId,
    required this.title,
    required this.description,
    required this.category,
    required this.icon,
    this.isFree = false,
    this.isPro = true,
    this.isUltimate = true,
    this.quotaText,
  });

  static List<SubscriptionFeatureItem> defaultFeatures() {
    return [
      const SubscriptionFeatureItem(
        featureId: 'pockets',
        title: 'Pockets & Subpockets',
        description: 'Create multi-currency ledger wallets and virtual envelopes',
        category: 'Ledger & Wallets',
        icon: Icons.account_balance_wallet_outlined,
        isFree: true,
        isPro: true,
        isUltimate: true,
        quotaText: 'Free: 3 | Pro: Unlimited',
      ),
      const SubscriptionFeatureItem(
        featureId: 'ai_copilot',
        title: 'Gemini AI Financial Copilot',
        description: 'Natural language chat diagnostics, spending advice, and receipt parsing',
        category: 'AI Intelligence',
        icon: Icons.auto_awesome_outlined,
        isFree: true,
        isPro: true,
        isUltimate: true,
        quotaText: 'Free: 10/mo | Pro: 500/mo | Ult: Unlimited',
      ),
      const SubscriptionFeatureItem(
        featureId: 'export_formats',
        title: 'Bank-Grade Statement Exports',
        description: 'Export official encrypted PDF statements and multi-sheet Excel workbooks',
        category: 'Reporting & Data',
        icon: Icons.picture_as_pdf_outlined,
        isFree: false,
        isPro: true,
        isUltimate: true,
        quotaText: 'Free: CSV only | Pro: PDF + XLSX + CSV',
      ),
      const SubscriptionFeatureItem(
        featureId: 'credit_bureau',
        title: 'Credit Bureau Score (300-850)',
        description: 'Algorithmic credit rating, OJK SLIK equivalent, and What-If simulator',
        category: 'Financial Health',
        icon: Icons.speed_outlined,
        isFree: false,
        isPro: true,
        isUltimate: true,
        quotaText: 'Pro & Ultimate Exclusive',
      ),
      const SubscriptionFeatureItem(
        featureId: 'safe_to_spend',
        title: 'Safe-to-Spend Liquidity Waterfall',
        description: 'Real-time available cash calculation deducting upcoming bills & obligations',
        category: 'Financial Health',
        icon: Icons.shield_outlined,
        isFree: true,
        isPro: true,
        isUltimate: true,
        quotaText: 'All Tiers',
      ),
      const SubscriptionFeatureItem(
        featureId: 'bill_splitter',
        title: 'Multi-Payer Bill Splitter & QRIS 2.0',
        description: 'Greedy debt minimization and ASPI EMVCo dynamic QR code generator',
        category: 'Smart Tools',
        icon: Icons.qr_code_2_outlined,
        isFree: true,
        isPro: true,
        isUltimate: true,
        quotaText: 'All Tiers',
      ),
      const SubscriptionFeatureItem(
        featureId: 'custom_themes',
        title: 'OLED Midnight & Accent Themes',
        description: 'True black battery saving theme and curated Emerald/Amethyst palettes',
        category: 'Customization',
        icon: Icons.palette_outlined,
        isFree: false,
        isPro: true,
        isUltimate: true,
        quotaText: 'Pro & Ultimate Exclusive',
      ),
      const SubscriptionFeatureItem(
        featureId: 'shared_wallets',
        title: 'Collaborative Shared Pockets',
        description: 'Multi-user family wallets with permission roles and comment feeds',
        category: 'Collaboration',
        icon: Icons.group_outlined,
        isFree: false,
        isPro: true,
        isUltimate: true,
        quotaText: 'Pro: 2 groups | Ultimate: Unlimited',
      ),
      const SubscriptionFeatureItem(
        featureId: 'cloud_backup',
        title: 'Encrypted Cloud Backup Vault',
        description: 'Zero-knowledge AES-256 cloud snapshot and 1-tap disaster recovery',
        category: 'Security & Backup',
        icon: Icons.cloud_done_outlined,
        isFree: false,
        isPro: true,
        isUltimate: true,
        quotaText: 'Pro & Ultimate Exclusive',
      ),
    ];
  }
}

/// Active user subscription profile state.
class UserSubscription {
  final int userId;
  final SubscriptionTier tier;
  final SubscriptionBillingPeriod billingPeriod;
  final SubscriptionStatus status;
  final DateTime? validUntil;
  final bool autoRenew;
  final DateTime originalPurchaseDate;
  final String orderId;
  final String platform;
  final int aiCreditsUsed;
  final int aiCreditsMonthlyLimit;
  final DateTime aiCreditsResetDate;

  const UserSubscription({
    required this.userId,
    required this.tier,
    required this.billingPeriod,
    required this.status,
    this.validUntil,
    this.autoRenew = true,
    required this.originalPurchaseDate,
    required this.orderId,
    this.platform = 'Google Play',
    this.aiCreditsUsed = 0,
    required this.aiCreditsMonthlyLimit,
    required this.aiCreditsResetDate,
  });

  bool get isPro => (tier == SubscriptionTier.pro || tier == SubscriptionTier.ultimate) && status.isValid;
  bool get isUltimate => tier == SubscriptionTier.ultimate && status.isValid;
  bool get isFree => tier == SubscriptionTier.free || !status.isValid;

  int get remainingAiCredits {
    if (tier == SubscriptionTier.ultimate) return 999999;
    final remaining = aiCreditsMonthlyLimit - aiCreditsUsed;
    return remaining < 0 ? 0 : remaining;
  }

  double get aiCreditsUsageRatio {
    if (aiCreditsMonthlyLimit <= 0) return 1.0;
    if (tier == SubscriptionTier.ultimate) return 0.05;
    final ratio = aiCreditsUsed / aiCreditsMonthlyLimit;
    return ratio > 1.0 ? 1.0 : ratio;
  }

  /// Create default Free tier for standard users.
  factory UserSubscription.defaultFree({int userId = 1}) {
    final now = DateTime.now();
    final nextMonthFirst = DateTime(now.year, now.month + 1, 1);
    return UserSubscription(
      userId: userId,
      tier: SubscriptionTier.free,
      billingPeriod: SubscriptionBillingPeriod.monthly,
      status: SubscriptionStatus.active,
      validUntil: null,
      autoRenew: false,
      originalPurchaseDate: now,
      orderId: 'FREE-${now.millisecondsSinceEpoch}',
      platform: 'Internal',
      aiCreditsUsed: 0,
      aiCreditsMonthlyLimit: SubscriptionTier.free.monthlyAiCredits,
      aiCreditsResetDate: nextMonthFirst,
    );
  }

  UserSubscription copyWith({
    int? userId,
    SubscriptionTier? tier,
    SubscriptionBillingPeriod? billingPeriod,
    SubscriptionStatus? status,
    DateTime? validUntil,
    bool? autoRenew,
    DateTime? originalPurchaseDate,
    String? orderId,
    String? platform,
    int? aiCreditsUsed,
    int? aiCreditsMonthlyLimit,
    DateTime? aiCreditsResetDate,
  }) {
    return UserSubscription(
      userId: userId ?? this.userId,
      tier: tier ?? this.tier,
      billingPeriod: billingPeriod ?? this.billingPeriod,
      status: status ?? this.status,
      validUntil: validUntil ?? this.validUntil,
      autoRenew: autoRenew ?? this.autoRenew,
      originalPurchaseDate: originalPurchaseDate ?? this.originalPurchaseDate,
      orderId: orderId ?? this.orderId,
      platform: platform ?? this.platform,
      aiCreditsUsed: aiCreditsUsed ?? this.aiCreditsUsed,
      aiCreditsMonthlyLimit: aiCreditsMonthlyLimit ?? this.aiCreditsMonthlyLimit,
      aiCreditsResetDate: aiCreditsResetDate ?? this.aiCreditsResetDate,
    );
  }

  factory UserSubscription.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(dynamic v) {
      if (v == null) return null;
      if (v is num) return DateTime.fromMillisecondsSinceEpoch(v.toInt());
      return DateTime.tryParse(v.toString());
    }

    final now = DateTime.now();
    return UserSubscription(
      userId: (json['userId'] as num?)?.toInt() ?? 1,
      tier: SubscriptionTier.fromString(json['tier']?.toString()),
      billingPeriod: SubscriptionBillingPeriod.fromString(json['billingPeriod']?.toString()),
      status: SubscriptionStatus.fromString(json['status']?.toString()),
      validUntil: parseDate(json['validUntil']),
      autoRenew: json['autoRenew'] != false,
      originalPurchaseDate: parseDate(json['originalPurchaseDate']) ?? now,
      orderId: (json['orderId'] ?? 'SUB-${now.millisecondsSinceEpoch}').toString(),
      platform: (json['platform'] ?? 'Google Play').toString(),
      aiCreditsUsed: (json['aiCreditsUsed'] as num?)?.toInt() ?? 0,
      aiCreditsMonthlyLimit: (json['aiCreditsMonthlyLimit'] as num?)?.toInt() ?? 10,
      aiCreditsResetDate: parseDate(json['aiCreditsResetDate']) ?? DateTime(now.year, now.month + 1, 1),
    );
  }

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'tier': tier.name,
        'billingPeriod': billingPeriod.name,
        'status': status.name,
        'validUntil': validUntil?.toIso8601String(),
        'autoRenew': autoRenew,
        'originalPurchaseDate': originalPurchaseDate.toIso8601String(),
        'orderId': orderId,
        'platform': platform,
        'aiCreditsUsed': aiCreditsUsed,
        'aiCreditsMonthlyLimit': aiCreditsMonthlyLimit,
        'aiCreditsResetDate': aiCreditsResetDate.toIso8601String(),
      };
}
