import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peggy/data/models/subscription_plan.dart';

/// Core domain service managing User Subscription, Pro feature gating, and AI token limits.
class SubscriptionService {
  static final SubscriptionService _instance = SubscriptionService._internal();
  factory SubscriptionService() => _instance;

  static const String _prefKeySubscription = 'peggy_user_subscription_v1';

  final ValueNotifier<UserSubscription> subscriptionNotifier =
      ValueNotifier<UserSubscription>(UserSubscription.defaultFree());

  bool _initialized = false;

  SubscriptionService._internal();

  UserSubscription get currentSubscription => subscriptionNotifier.value;
  bool get isPro => currentSubscription.isPro;
  bool get isUltimate => currentSubscription.isUltimate;
  bool get isFree => currentSubscription.isFree;

  /// Initialize service, load persisted state from local storage.
  Future<void> initialize() async {
    if (_initialized) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawJson = prefs.getString(_prefKeySubscription);
      if (rawJson != null && rawJson.isNotEmpty) {
        final Map<String, dynamic> decoded = jsonDecode(rawJson) as Map<String, dynamic>;
        var sub = UserSubscription.fromJson(decoded);
        sub = _checkAndApplyMonthlyReset(sub);
        sub = _checkAndApplyExpiration(sub);
        subscriptionNotifier.value = sub;
      } else {
        subscriptionNotifier.value = UserSubscription.defaultFree();
      }
    } catch (e) {
      debugPrint('SubscriptionService initialization error: $e');
      subscriptionNotifier.value = UserSubscription.defaultFree();
    }
    _initialized = true;
  }

  /// Check if a specific feature key is unlocked for the current tier.
  bool hasFeature(String featureId) {
    if (isUltimate) return true;
    switch (featureId) {
      case 'pockets':
      case 'ai_copilot':
      case 'safe_to_spend':
      case 'bill_splitter':
        return true; // Available on all tiers with differing quotas
      case 'export_formats':
      case 'credit_bureau':
      case 'custom_themes':
      case 'shared_wallets':
      case 'cloud_backup':
        return isPro;
      default:
        return true;
    }
  }

  /// Check if user has available AI token credits.
  bool canUseAiCredit({int count = 1}) {
    if (isUltimate) return true;
    return currentSubscription.remainingAiCredits >= count;
  }

  /// Consume [count] AI token credits. Returns true if granted and consumed.
  Future<bool> consumeAiCredit({int count = 1}) async {
    if (isUltimate) return true; // Unlimited
    if (!canUseAiCredit(count: count)) return false;

    final sub = currentSubscription;
    final updated = sub.copyWith(
      aiCreditsUsed: sub.aiCreditsUsed + count,
    );
    await _saveSubscription(updated);
    return true;
  }

  /// Simulate purchasing / upgrading to a subscription tier.
  Future<UserSubscription> simulateUpgrade({
    required SubscriptionTier tier,
    required SubscriptionBillingPeriod period,
    String platform = 'Google Play',
  }) async {
    final now = DateTime.now();
    DateTime? validUntil;

    if (period == SubscriptionBillingPeriod.monthly) {
      validUntil = now.add(const Duration(days: 30));
    } else if (period == SubscriptionBillingPeriod.yearly) {
      validUntil = now.add(const Duration(days: 365));
    } else {
      validUntil = null; // Lifetime
    }

    final nextMonthFirst = DateTime(now.year, now.month + 1, 1);
    final orderId = 'ORD-${platform.toUpperCase().replaceAll(' ', '')}-${now.millisecondsSinceEpoch}';

    final updated = UserSubscription(
      userId: currentSubscription.userId,
      tier: tier,
      billingPeriod: period,
      status: SubscriptionStatus.active,
      validUntil: validUntil,
      autoRenew: period != SubscriptionBillingPeriod.lifetime,
      originalPurchaseDate: now,
      orderId: orderId,
      platform: platform,
      aiCreditsUsed: 0,
      aiCreditsMonthlyLimit: tier.monthlyAiCredits,
      aiCreditsResetDate: nextMonthFirst,
    );

    await _saveSubscription(updated);
    return updated;
  }

  /// Simulate toggling auto-renew off.
  Future<UserSubscription> simulateCancelAutoRenew() async {
    final sub = currentSubscription.copyWith(autoRenew: false);
    await _saveSubscription(sub);
    return sub;
  }

  /// Simulate restoring previous purchases from app store.
  Future<UserSubscription> simulateRestorePurchases() async {
    // If currently free, simulate finding a valid Google Play subscription receipt
    if (isFree) {
      return simulateUpgrade(
        tier: SubscriptionTier.pro,
        period: SubscriptionBillingPeriod.yearly,
        platform: 'Google Play (Restored)',
      );
    }
    return currentSubscription;
  }

  /// Redeem promotional codes.
  Future<Map<String, dynamic>> redeemPromoCode(String code) async {
    final cleanCode = code.trim().toUpperCase();
    final now = DateTime.now();

    if (cleanCode == 'PEGGYPRO2026') {
      final updated = currentSubscription.copyWith(
        tier: SubscriptionTier.pro,
        billingPeriod: SubscriptionBillingPeriod.monthly,
        status: SubscriptionStatus.active,
        validUntil: now.add(const Duration(days: 30)),
        autoRenew: false,
        platform: 'Promo Code (PEGGYPRO2026)',
        aiCreditsMonthlyLimit: SubscriptionTier.pro.monthlyAiCredits,
      );
      await _saveSubscription(updated);
      return {
        'success': true,
        'message': '1 Month Peggy Pro unlocked successfully!',
        'tier': 'Peggy Pro',
      };
    } else if (cleanCode == 'SUPERPRO') {
      final updated = currentSubscription.copyWith(
        tier: SubscriptionTier.pro,
        billingPeriod: SubscriptionBillingPeriod.yearly,
        status: SubscriptionStatus.active,
        validUntil: now.add(const Duration(days: 365)),
        autoRenew: false,
        platform: 'Promo Code (SUPERPRO)',
        aiCreditsMonthlyLimit: SubscriptionTier.pro.monthlyAiCredits,
      );
      await _saveSubscription(updated);
      return {
        'success': true,
        'message': '1 Year Peggy Pro unlocked successfully!',
        'tier': 'Peggy Pro',
      };
    } else if (cleanCode == 'VIPLIFETIME') {
      final updated = currentSubscription.copyWith(
        tier: SubscriptionTier.ultimate,
        billingPeriod: SubscriptionBillingPeriod.lifetime,
        status: SubscriptionStatus.active,
        validUntil: null,
        autoRenew: false,
        platform: 'Promo Code (VIPLIFETIME)',
        aiCreditsMonthlyLimit: SubscriptionTier.ultimate.monthlyAiCredits,
      );
      await _saveSubscription(updated);
      return {
        'success': true,
        'message': 'VIP Lifetime Access activated with unlimited AI credits!',
        'tier': 'Peggy Ultimate',
      };
    } else if (cleanCode == 'AICREDIT100') {
      final updated = currentSubscription.copyWith(
        aiCreditsMonthlyLimit: currentSubscription.aiCreditsMonthlyLimit + 100,
      );
      await _saveSubscription(updated);
      return {
        'success': true,
        'message': '+100 AI credits added to your current monthly quota!',
        'tier': currentSubscription.tier.displayName,
      };
    } else {
      throw ArgumentError('Invalid promo code. Please check spelling or expiration.');
    }
  }

  /// Instant developer / QA tier switcher.
  Future<void> setTierForDebug(SubscriptionTier tier) async {
    final now = DateTime.now();
    final updated = currentSubscription.copyWith(
      tier: tier,
      status: SubscriptionStatus.active,
      validUntil: tier == SubscriptionTier.free ? null : now.add(const Duration(days: 90)),
      aiCreditsMonthlyLimit: tier.monthlyAiCredits,
      aiCreditsUsed: 0,
      platform: 'Developer Sandbox',
    );
    await _saveSubscription(updated);
  }

  /// Reset service state for isolated unit testing.
  @visibleForTesting
  void resetForTest(UserSubscription? testSub) {
    subscriptionNotifier.value = testSub ?? UserSubscription.defaultFree();
    _initialized = true;
  }

  UserSubscription _checkAndApplyMonthlyReset(UserSubscription sub) {
    final now = DateTime.now();
    if (now.isAfter(sub.aiCreditsResetDate)) {
      final nextMonthFirst = DateTime(now.year, now.month + 1, 1);
      return sub.copyWith(
        aiCreditsUsed: 0,
        aiCreditsResetDate: nextMonthFirst,
      );
    }
    return sub;
  }

  UserSubscription _checkAndApplyExpiration(UserSubscription sub) {
    if (sub.validUntil != null && DateTime.now().isAfter(sub.validUntil!)) {
      // Degrade to free upon expiration
      return sub.copyWith(
        tier: SubscriptionTier.free,
        status: SubscriptionStatus.expired,
        aiCreditsMonthlyLimit: SubscriptionTier.free.monthlyAiCredits,
      );
    }
    return sub;
  }

  Future<void> _saveSubscription(UserSubscription sub) async {
    subscriptionNotifier.value = sub;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefKeySubscription, jsonEncode(sub.toJson()));
    } catch (e) {
      debugPrint('Failed to persist user subscription: $e');
    }
  }
}
