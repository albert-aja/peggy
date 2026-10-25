import 'package:flutter/material.dart';

/// Tier level milestone progression for referrals.
class ReferralTier {
  final String tierId;
  final String name;
  final int requiredReferrals;
  final int cashBonusIdr;
  final int xpBonus;
  final String perkDescription;
  final String badgeIcon;
  final bool unlocked;
  final bool claimed;
  final DateTime? claimedAt;

  const ReferralTier({
    required this.tierId,
    required this.name,
    required this.requiredReferrals,
    required this.cashBonusIdr,
    required this.xpBonus,
    required this.perkDescription,
    required this.badgeIcon,
    this.unlocked = false,
    this.claimed = false,
    this.claimedAt,
  });

  factory ReferralTier.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(dynamic v) {
      if (v == null) return null;
      if (v is num) return DateTime.fromMillisecondsSinceEpoch(v.toInt());
      return DateTime.tryParse(v.toString());
    }

    return ReferralTier(
      tierId: (json['tierId'] ?? '').toString(),
      name: (json['name'] ?? 'Tier').toString(),
      requiredReferrals: (json['requiredReferrals'] as num?)?.toInt() ?? 1,
      cashBonusIdr: (json['cashBonusIdr'] as num?)?.toInt() ?? 0,
      xpBonus: (json['xpBonus'] as num?)?.toInt() ?? 0,
      perkDescription: (json['perkDescription'] ?? '').toString(),
      badgeIcon: (json['badgeIcon'] ?? 'gift').toString(),
      unlocked: json['unlocked'] == true,
      claimed: json['claimed'] == true,
      claimedAt: parseDate(json['claimedAt']),
    );
  }

  Map<String, dynamic> toJson() => {
        'tierId': tierId,
        'name': name,
        'requiredReferrals': requiredReferrals,
        'cashBonusIdr': cashBonusIdr,
        'xpBonus': xpBonus,
        'perkDescription': perkDescription,
        'badgeIcon': badgeIcon,
        'unlocked': unlocked,
        'claimed': claimed,
        'claimedAt': claimedAt?.millisecondsSinceEpoch,
      };

  IconData get iconData {
    switch (badgeIcon) {
      case 'users':
        return Icons.people_alt_rounded;
      case 'crown':
        return Icons.military_tech_rounded;
      case 'sparkles':
        return Icons.auto_awesome_rounded;
      case 'gift':
      default:
        return Icons.card_giftcard_rounded;
    }
  }

  Color get tierColor {
    switch (name.toLowerCase()) {
      case 'connector':
        return const Color(0xFF3B82F6); // Blue
      case 'ambassador':
        return const Color(0xFF8B5CF6); // Purple
      case 'legend':
        return const Color(0xFFF59E0B); // Amber / Gold
      case 'starter':
      default:
        return const Color(0xFF10B981); // Emerald
    }
  }
}

/// A single referral record tracking an invited friend.
class ReferralRecord {
  final String id;
  final int referrerUserId;
  final int refereeUserId;
  final String refereeName;
  final String maskedContact;
  final String referralCode;
  final String status; // PENDING, ACTIVE, COMPLETED
  final int rewardEarnedIdr;
  final int xpEarned;
  final DateTime joinedAt;
  final DateTime? completedAt;

  const ReferralRecord({
    required this.id,
    required this.referrerUserId,
    required this.refereeUserId,
    required this.refereeName,
    required this.maskedContact,
    required this.referralCode,
    required this.status,
    required this.rewardEarnedIdr,
    required this.xpEarned,
    required this.joinedAt,
    this.completedAt,
  });

  factory ReferralRecord.fromJson(Map<String, dynamic> json) {
    DateTime parseDate(dynamic v) {
      if (v == null) return DateTime.now();
      if (v is num) return DateTime.fromMillisecondsSinceEpoch(v.toInt());
      return DateTime.tryParse(v.toString()) ?? DateTime.now();
    }

    return ReferralRecord(
      id: (json['id'] ?? '').toString(),
      referrerUserId: (json['referrerUserId'] as num?)?.toInt() ?? 1,
      refereeUserId: (json['refereeUserId'] as num?)?.toInt() ?? 0,
      refereeName: (json['refereeName'] ?? 'Friend').toString(),
      maskedContact: (json['maskedContact'] ?? '').toString(),
      referralCode: (json['referralCode'] ?? '').toString(),
      status: (json['status'] ?? 'COMPLETED').toString().toUpperCase(),
      rewardEarnedIdr: (json['rewardEarnedIdr'] as num?)?.toInt() ?? 10000,
      xpEarned: (json['xpEarned'] as num?)?.toInt() ?? 500,
      joinedAt: parseDate(json['joinedAt']),
      completedAt: json['completedAt'] != null ? parseDate(json['completedAt']) : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'referrerUserId': referrerUserId,
        'refereeUserId': refereeUserId,
        'refereeName': refereeName,
        'maskedContact': maskedContact,
        'referralCode': referralCode,
        'status': status,
        'rewardEarnedIdr': rewardEarnedIdr,
        'xpEarned': xpEarned,
        'joinedAt': joinedAt.millisecondsSinceEpoch,
        'completedAt': completedAt?.millisecondsSinceEpoch,
      };

  bool get isCompleted => status == 'COMPLETED';
}

/// Comprehensive referral dashboard summary.
class ReferralSummary {
  final int userId;
  final String referralCode;
  final String inviteLink;
  final String shareMessage;
  final int totalReferrals;
  final int activeReferrals;
  final int pendingReferrals;
  final int totalEarnedRewardIdr;
  final int claimableRewardIdr;
  final int totalXpEarned;
  final String currentTierName;
  final String nextTierName;
  final int nextTierTarget;
  final int referralsRemainingForNextTier;
  final double progressPercentage;
  final List<ReferralTier> tiers;
  final List<ReferralRecord> recentReferrals;
  final bool hasRedeemedCode;
  final String? redeemedCode;
  final DateTime? redeemedAt;

  const ReferralSummary({
    required this.userId,
    required this.referralCode,
    required this.inviteLink,
    required this.shareMessage,
    required this.totalReferrals,
    required this.activeReferrals,
    required this.pendingReferrals,
    required this.totalEarnedRewardIdr,
    required this.claimableRewardIdr,
    required this.totalXpEarned,
    required this.currentTierName,
    required this.nextTierName,
    required this.nextTierTarget,
    required this.referralsRemainingForNextTier,
    required this.progressPercentage,
    required this.tiers,
    required this.recentReferrals,
    this.hasRedeemedCode = false,
    this.redeemedCode,
    this.redeemedAt,
  });

  factory ReferralSummary.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(dynamic v) {
      if (v == null) return null;
      if (v is num) return DateTime.fromMillisecondsSinceEpoch(v.toInt());
      return DateTime.tryParse(v.toString());
    }

    final rawTiers = json['tiers'] as List<dynamic>? ?? [];
    final rawReferrals = json['recentReferrals'] as List<dynamic>? ?? [];

    return ReferralSummary(
      userId: (json['userId'] as num?)?.toInt() ?? 1,
      referralCode: (json['referralCode'] ?? 'PEGGY-HERO1').toString(),
      inviteLink: (json['inviteLink'] ?? 'https://peggy.app/join?ref=PEGGY-HERO1').toString(),
      shareMessage: (json['shareMessage'] ?? '').toString(),
      totalReferrals: (json['totalReferrals'] as num?)?.toInt() ?? 0,
      activeReferrals: (json['activeReferrals'] as num?)?.toInt() ?? 0,
      pendingReferrals: (json['pendingReferrals'] as num?)?.toInt() ?? 0,
      totalEarnedRewardIdr: (json['totalEarnedRewardIdr'] as num?)?.toInt() ?? 0,
      claimableRewardIdr: (json['claimableRewardIdr'] as num?)?.toInt() ?? 0,
      totalXpEarned: (json['totalXpEarned'] as num?)?.toInt() ?? 0,
      currentTierName: (json['currentTierName'] ?? 'Starter').toString(),
      nextTierName: (json['nextTierName'] ?? 'Connector').toString(),
      nextTierTarget: (json['nextTierTarget'] as num?)?.toInt() ?? 3,
      referralsRemainingForNextTier: (json['referralsRemainingForNextTier'] as num?)?.toInt() ?? 1,
      progressPercentage: (json['progressPercentage'] as num?)?.toDouble() ?? 0.0,
      tiers: rawTiers.map((t) => ReferralTier.fromJson(Map<String, dynamic>.from(t))).toList(),
      recentReferrals: rawReferrals.map((r) => ReferralRecord.fromJson(Map<String, dynamic>.from(r))).toList(),
      hasRedeemedCode: json['hasRedeemedCode'] == true,
      redeemedCode: json['redeemedCode'] as String?,
      redeemedAt: parseDate(json['redeemedAt']),
    );
  }

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'referralCode': referralCode,
        'inviteLink': inviteLink,
        'shareMessage': shareMessage,
        'totalReferrals': totalReferrals,
        'activeReferrals': activeReferrals,
        'pendingReferrals': pendingReferrals,
        'totalEarnedRewardIdr': totalEarnedRewardIdr,
        'claimableRewardIdr': claimableRewardIdr,
        'totalXpEarned': totalXpEarned,
        'currentTierName': currentTierName,
        'nextTierName': nextTierName,
        'nextTierTarget': nextTierTarget,
        'referralsRemainingForNextTier': referralsRemainingForNextTier,
        'progressPercentage': progressPercentage,
        'tiers': tiers.map((t) => t.toJson()).toList(),
        'recentReferrals': recentReferrals.map((r) => r.toJson()).toList(),
        'hasRedeemedCode': hasRedeemedCode,
        'redeemedCode': redeemedCode,
        'redeemedAt': redeemedAt?.millisecondsSinceEpoch,
      };

  ReferralSummary copyWith({
    int? userId,
    String? referralCode,
    String? inviteLink,
    String? shareMessage,
    int? totalReferrals,
    int? activeReferrals,
    int? pendingReferrals,
    int? totalEarnedRewardIdr,
    int? claimableRewardIdr,
    int? totalXpEarned,
    String? currentTierName,
    String? nextTierName,
    int? nextTierTarget,
    int? referralsRemainingForNextTier,
    double? progressPercentage,
    List<ReferralTier>? tiers,
    List<ReferralRecord>? recentReferrals,
    bool? hasRedeemedCode,
    String? redeemedCode,
    DateTime? redeemedAt,
  }) {
    return ReferralSummary(
      userId: userId ?? this.userId,
      referralCode: referralCode ?? this.referralCode,
      inviteLink: inviteLink ?? this.inviteLink,
      shareMessage: shareMessage ?? this.shareMessage,
      totalReferrals: totalReferrals ?? this.totalReferrals,
      activeReferrals: activeReferrals ?? this.activeReferrals,
      pendingReferrals: pendingReferrals ?? this.pendingReferrals,
      totalEarnedRewardIdr: totalEarnedRewardIdr ?? this.totalEarnedRewardIdr,
      claimableRewardIdr: claimableRewardIdr ?? this.claimableRewardIdr,
      totalXpEarned: totalXpEarned ?? this.totalXpEarned,
      currentTierName: currentTierName ?? this.currentTierName,
      nextTierName: nextTierName ?? this.nextTierName,
      nextTierTarget: nextTierTarget ?? this.nextTierTarget,
      referralsRemainingForNextTier: referralsRemainingForNextTier ?? this.referralsRemainingForNextTier,
      progressPercentage: progressPercentage ?? this.progressPercentage,
      tiers: tiers ?? this.tiers,
      recentReferrals: recentReferrals ?? this.recentReferrals,
      hasRedeemedCode: hasRedeemedCode ?? this.hasRedeemedCode,
      redeemedCode: redeemedCode ?? this.redeemedCode,
      redeemedAt: redeemedAt ?? this.redeemedAt,
    );
  }
}
