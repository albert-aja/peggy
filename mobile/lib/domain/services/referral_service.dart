import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:peggy/core/network/api_client.dart';
import 'package:peggy/core/security/device_identity.dart';
import 'package:peggy/data/models/referral_model.dart';

/// Service managing referral links, codes, tier progress, and reward claiming.
class ReferralService {
  static final ReferralService _instance = ReferralService._internal();
  factory ReferralService() => _instance;
  ReferralService._internal() : _dio = ApiClient().dio;

  final Dio _dio;

  // Cached in-memory summary for fast UI reactivity & offline fallback
  ReferralSummary? _cachedSummary;
  ReferralSummary? get cachedSummary => _cachedSummary;

  /// Default mock summary used for seamless offline demo and tests
  ReferralSummary _buildDefaultSummary() {
    final now = DateTime.now();
    return ReferralSummary(
      userId: 1,
      referralCode: 'PEGGY-HERO1',
      inviteLink: 'https://peggy.app/join?ref=PEGGY-HERO1',
      shareMessage:
          'Join me on Peggy! Track expenses, grow your aquascape, and get bonus starter cash with my invite code: PEGGY-HERO1 https://peggy.app/join?ref=PEGGY-HERO1',
      totalReferrals: 2,
      activeReferrals: 2,
      pendingReferrals: 0,
      totalEarnedRewardIdr: 10000,
      claimableRewardIdr: 0,
      totalXpEarned: 500,
      currentTierName: 'Starter',
      nextTierName: 'Connector',
      nextTierTarget: 3,
      referralsRemainingForNextTier: 1,
      progressPercentage: 2 / 3,
      hasRedeemedCode: false,
      tiers: [
        ReferralTier(
          tierId: 'TIER_1',
          name: 'Starter',
          requiredReferrals: 1,
          cashBonusIdr: 10000,
          xpBonus: 500,
          perkDescription: '10,000 IDR Cash + 500 XP + First Invite Badge',
          badgeIcon: 'gift',
          unlocked: true,
          claimed: true,
          claimedAt: now.subtract(const Duration(days: 3)),
        ),
        const ReferralTier(
          tierId: 'TIER_2',
          name: 'Connector',
          requiredReferrals: 3,
          cashBonusIdr: 35000,
          xpBonus: 1500,
          perkDescription: '35,000 IDR Cash + 1,500 XP + 7 Days Free Pro',
          badgeIcon: 'users',
          unlocked: false,
          claimed: false,
        ),
        const ReferralTier(
          tierId: 'TIER_3',
          name: 'Ambassador',
          requiredReferrals: 5,
          cashBonusIdr: 75000,
          xpBonus: 3000,
          perkDescription: '75,000 IDR Cash + 3,000 XP + Golden Seahorse Creature',
          badgeIcon: 'crown',
          unlocked: false,
          claimed: false,
        ),
        const ReferralTier(
          tierId: 'TIER_4',
          name: 'Legend',
          requiredReferrals: 10,
          cashBonusIdr: 200000,
          xpBonus: 10000,
          perkDescription: '200,000 IDR Cash + 10,000 XP + Lifetime Pro Badge',
          badgeIcon: 'sparkles',
          unlocked: false,
          claimed: false,
        ),
      ],
      recentReferrals: [
        ReferralRecord(
          id: 'ref-1',
          referrerUserId: 1,
          refereeUserId: 101,
          refereeName: 'Rina Wijaya',
          maskedContact: 'rina***@gmail.com',
          referralCode: 'PEGGY-HERO1',
          status: 'COMPLETED',
          rewardEarnedIdr: 10000,
          xpEarned: 500,
          joinedAt: now.subtract(const Duration(days: 5)),
          completedAt: now.subtract(const Duration(days: 4)),
        ),
        ReferralRecord(
          id: 'ref-2',
          referrerUserId: 1,
          refereeUserId: 102,
          refereeName: 'Budi Pratama',
          maskedContact: '+62 812-****-8821',
          referralCode: 'PEGGY-HERO1',
          status: 'ACTIVE',
          rewardEarnedIdr: 10000,
          xpEarned: 500,
          joinedAt: now.subtract(const Duration(days: 2)),
          completedAt: now.subtract(const Duration(days: 1)),
        ),
      ],
    );
  }

  /// Fetch user referral summary (API call with offline fallback).
  Future<ReferralSummary> getSummary({bool forceRefresh = false}) async {
    if (_cachedSummary != null && !forceRefresh) {
      return _cachedSummary!;
    }

    try {
      final response = await _dio.get('/referrals/summary');
      if (response.statusCode == 200 && response.data != null) {
        final body = response.data;
        final data = body is Map<String, dynamic> && body.containsKey('data')
            ? body['data']
            : body;
        if (data is Map<String, dynamic>) {
          _cachedSummary = ReferralSummary.fromJson(data);
          return _cachedSummary!;
        }
      }
    } catch (e) {
      debugPrint('ReferralService.getSummary remote fetch failed: $e, using local fallback');
    }

    _cachedSummary ??= _buildDefaultSummary();
    return _cachedSummary!;
  }

  /// Redeem an invite referral code.
  Future<Map<String, dynamic>> redeemCode(String code) async {
    final cleanCode = code.trim().toUpperCase();
    if (cleanCode.isEmpty) {
      throw ArgumentError('Referral code cannot be blank');
    }

    final identity = DeviceIdentity();
    final deviceId = await identity.load();

    try {
      final response = await _dio.post('/referrals/redeem', data: {
        'referralCode': cleanCode,
        'deviceId': deviceId,
      });

      if (response.statusCode == 200 && response.data != null) {
        final body = response.data;
        if (body is Map<String, dynamic> && body['success'] == true) {
          final data = body['data'] is Map<String, dynamic> ? body['data'] : body;
          _cachedSummary = _cachedSummary?.copyWith(
            hasRedeemedCode: true,
            redeemedCode: cleanCode,
            redeemedAt: DateTime.now(),
          );
          return Map<String, dynamic>.from(data);
        } else if (body is Map<String, dynamic> && body['message'] != null) {
          throw Exception(body['message']);
        }
      }
    } catch (e) {
      if (e is DioException) {
        final resData = e.response?.data;
        if (resData is Map && resData['message'] != null) {
          throw Exception(resData['message'].toString());
        }
      }

      // If offline, simulate successful test redemption if not own code
      if (_cachedSummary != null && cleanCode == _cachedSummary!.referralCode) {
        throw Exception('You cannot redeem your own referral code');
      }
      if (_cachedSummary?.hasRedeemedCode == true) {
        throw Exception('You have already redeemed a referral code');
      }

      _cachedSummary = _cachedSummary?.copyWith(
        hasRedeemedCode: true,
        redeemedCode: cleanCode,
        redeemedAt: DateTime.now(),
      );

      return {
        'success': true,
        'bonusRewardIdr': 10000,
        'bonusXp': 500,
        'message': 'Referral code applied! You received a 10,000 IDR starter bonus and 500 XP.',
      };
    }

    throw Exception('Failed to apply referral code');
  }

  /// Claim unlocked tier bonus reward.
  Future<Map<String, dynamic>> claimTierReward(String tierId) async {
    try {
      final response = await _dio.post('/referrals/claim/$tierId');
      if (response.statusCode == 200 && response.data != null) {
        final body = response.data;
        if (body is Map<String, dynamic> && body['success'] == true) {
          final data = body['data'] is Map<String, dynamic> ? body['data'] : body;
          _markTierClaimedLocally(tierId);
          return Map<String, dynamic>.from(data);
        } else if (body is Map<String, dynamic> && body['message'] != null) {
          throw Exception(body['message']);
        }
      }
    } catch (e) {
      if (e is DioException) {
        final resData = e.response?.data;
        if (resData is Map && resData['message'] != null) {
          throw Exception(resData['message'].toString());
        }
      }

      // Offline fallback: claim locally if tier is unlocked
      final current = _cachedSummary ?? _buildDefaultSummary();
      final tier = current.tiers.firstWhere(
        (t) => t.tierId == tierId,
        orElse: () => throw Exception('Unknown tier ID: $tierId'),
      );

      if (!tier.unlocked) {
        throw Exception('Tier ${tier.name} is not unlocked yet');
      }
      if (tier.claimed) {
        throw Exception('Tier ${tier.name} reward already claimed');
      }

      _markTierClaimedLocally(tierId);
      return {
        'success': true,
        'tierId': tier.tierId,
        'tierName': tier.name,
        'cashBonusIdr': tier.cashBonusIdr,
        'xpBonus': tier.xpBonus,
        'message': 'Successfully claimed ${tier.name} reward: ${tier.cashBonusIdr} IDR & ${tier.xpBonus} XP!',
      };
    }

    throw Exception('Failed to claim reward');
  }

  void _markTierClaimedLocally(String tierId) {
    if (_cachedSummary == null) return;
    final updatedTiers = _cachedSummary!.tiers.map((t) {
      if (t.tierId == tierId) {
        return ReferralTier(
          tierId: t.tierId,
          name: t.name,
          requiredReferrals: t.requiredReferrals,
          cashBonusIdr: t.cashBonusIdr,
          xpBonus: t.xpBonus,
          perkDescription: t.perkDescription,
          badgeIcon: t.badgeIcon,
          unlocked: true,
          claimed: true,
          claimedAt: DateTime.now(),
        );
      }
      return t;
    }).toList();

    final newTotalEarned = updatedTiers
        .where((t) => t.claimed)
        .fold<int>(0, (sum, t) => sum + t.cashBonusIdr);

    final newClaimable = updatedTiers
        .where((t) => t.unlocked && !t.claimed)
        .fold<int>(0, (sum, t) => sum + t.cashBonusIdr);

    final newXp = updatedTiers
        .where((t) => t.claimed)
        .fold<int>(0, (sum, t) => sum + t.xpBonus);

    _cachedSummary = _cachedSummary!.copyWith(
      tiers: updatedTiers,
      totalEarnedRewardIdr: newTotalEarned,
      claimableRewardIdr: newClaimable,
      totalXpEarned: newXp,
    );
  }

  /// Reset internal cache (useful in tests)
  @visibleForTesting
  void resetForTest([ReferralSummary? customSummary]) {
    _cachedSummary = customSummary;
  }
}
