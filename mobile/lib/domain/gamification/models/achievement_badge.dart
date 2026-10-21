import 'package:flutter/material.dart';

enum AchievementCategory {
  streak,
  milestone,
  savings,
  budget,
  aquascape,
  learning,
}

enum BadgeTier {
  bronze,
  silver,
  gold,
  platinum,
  diamond,
}

class AchievementBadge {
  final String id;
  final String title;
  final String description;
  final AchievementCategory category;
  final BadgeTier tier;
  final IconData icon;
  final int xpReward;
  final double currentProgress;
  final double targetProgress;
  final bool isUnlocked;
  final DateTime? unlockedAt;
  final bool isClaimed;
  final bool isSecret;

  const AchievementBadge({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.tier,
    required this.icon,
    required this.xpReward,
    required this.currentProgress,
    required this.targetProgress,
    this.isUnlocked = false,
    this.unlockedAt,
    this.isClaimed = false,
    this.isSecret = false,
  });

  double get progressRatio {
    if (isUnlocked) return 1.0;
    if (targetProgress <= 0) return 0.0;
    return (currentProgress / targetProgress).clamp(0.0, 1.0);
  }

  int get progressPercent => (progressRatio * 100).round();

  bool get isCompleted => currentProgress >= targetProgress;

  Color get tierColor {
    switch (tier) {
      case BadgeTier.bronze:
        return const Color(0xFFCD7F32); // Warm bronze copper
      case BadgeTier.silver:
        return const Color(0xFF94A3B8); // Metallic silver slate
      case BadgeTier.gold:
        return const Color(0xFFF59E0B); // Radiant golden amber
      case BadgeTier.platinum:
        return const Color(0xFF8B5CF6); // Royal platinum violet
      case BadgeTier.diamond:
        return const Color(0xFF06B6D4); // Crystal diamond cyan
    }
  }

  String get tierName {
    switch (tier) {
      case BadgeTier.bronze:
        return 'Bronze';
      case BadgeTier.silver:
        return 'Silver';
      case BadgeTier.gold:
        return 'Gold';
      case BadgeTier.platinum:
        return 'Platinum';
      case BadgeTier.diamond:
        return 'Diamond';
    }
  }

  String get categoryName {
    switch (category) {
      case AchievementCategory.streak:
        return 'Streaks';
      case AchievementCategory.milestone:
        return 'Milestones';
      case AchievementCategory.savings:
        return 'Savings & Goals';
      case AchievementCategory.budget:
        return 'Discipline';
      case AchievementCategory.aquascape:
        return 'Aquascape';
      case AchievementCategory.learning:
        return 'Education';
    }
  }

  AchievementBadge copyWith({
    String? id,
    String? title,
    String? description,
    AchievementCategory? category,
    BadgeTier? tier,
    IconData? icon,
    int? xpReward,
    double? currentProgress,
    double? targetProgress,
    bool? isUnlocked,
    DateTime? unlockedAt,
    bool? isClaimed,
    bool? isSecret,
  }) {
    return AchievementBadge(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      tier: tier ?? this.tier,
      icon: icon ?? this.icon,
      xpReward: xpReward ?? this.xpReward,
      currentProgress: currentProgress ?? this.currentProgress,
      targetProgress: targetProgress ?? this.targetProgress,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      unlockedAt: unlockedAt ?? this.unlockedAt,
      isClaimed: isClaimed ?? this.isClaimed,
      isSecret: isSecret ?? this.isSecret,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'category': category.name,
      'tier': tier.name,
      'iconCodePoint': icon.codePoint,
      'xpReward': xpReward,
      'currentProgress': currentProgress,
      'targetProgress': targetProgress,
      'isUnlocked': isUnlocked,
      'unlockedAt': unlockedAt?.toIso8601String(),
      'isClaimed': isClaimed,
      'isSecret': isSecret,
    };
  }

  factory AchievementBadge.fromJson(Map<String, dynamic> json, {IconData fallbackIcon = Icons.military_tech_rounded}) {
    AchievementCategory cat = AchievementCategory.milestone;
    for (final c in AchievementCategory.values) {
      if (c.name == json['category']) {
        cat = c;
        break;
      }
    }

    BadgeTier tr = BadgeTier.bronze;
    for (final t in BadgeTier.values) {
      if (t.name == json['tier']) {
        tr = t;
        break;
      }
    }

    final codePoint = json['iconCodePoint'] as int?;
    final icon = codePoint != null ? IconData(codePoint, fontFamily: 'MaterialIcons') : fallbackIcon;

    return AchievementBadge(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      category: cat,
      tier: tr,
      icon: icon,
      xpReward: json['xpReward'] as int? ?? 50,
      currentProgress: (json['currentProgress'] as num?)?.toDouble() ?? 0.0,
      targetProgress: (json['targetProgress'] as num?)?.toDouble() ?? 1.0,
      isUnlocked: json['isUnlocked'] as bool? ?? false,
      unlockedAt: json['unlockedAt'] != null ? DateTime.tryParse(json['unlockedAt'] as String) : null,
      isClaimed: json['isClaimed'] as bool? ?? false,
      isSecret: json['isSecret'] as bool? ?? false,
    );
  }
}
