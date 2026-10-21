import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peggy/domain/gamification/models/achievement_badge.dart';

class AchievementService extends ChangeNotifier {
  static final AchievementService _instance = AchievementService._internal();
  factory AchievementService() => _instance;
  AchievementService._internal();

  static const String _prefKeyAchievements = 'peggy_achievements_catalog_v1';
  static const String _prefKeyStreak = 'peggy_savings_streak_days_v1';
  static const String _prefKeyLastActive = 'peggy_last_active_date_v1';
  static const String _prefKeyXp = 'peggy_gamification_total_xp_v1';

  final List<AchievementBadge> _badges = [];
  int _totalXp = 425;
  int _streakDays = 5;
  DateTime? _lastActiveDate;
  bool _isInitialized = false;

  AchievementBadge? _lastUnlockedBadge;
  AchievementBadge? get lastUnlockedBadge => _lastUnlockedBadge;

  List<AchievementBadge> get badges => List.unmodifiable(_badges);
  int get totalXp => _totalXp;
  int get streakDays => _streakDays;
  bool get isInitialized => _isInitialized;

  int get unlockedCount => _badges.where((b) => b.isUnlocked).length;
  int get totalCount => _badges.length;
  int get unclaimedCount => _badges.where((b) => b.isUnlocked && !b.isClaimed).length;

  int get userLevel {
    if (_totalXp < 250) return 1;
    if (_totalXp < 500) return 2;
    if (_totalXp < 1000) return 3;
    if (_totalXp < 2000) return 4;
    return 5;
  }

  String get levelTitle {
    switch (userLevel) {
      case 1:
        return 'Apprentice Saver';
      case 2:
        return 'Budget Strategist';
      case 3:
        return 'Prudent Investor';
      case 4:
        return 'Wealth Architect';
      default:
        return 'Diamond Tycoon';
    }
  }

  int get currentLevelBaseXp {
    switch (userLevel) {
      case 1:
        return 0;
      case 2:
        return 250;
      case 3:
        return 500;
      case 4:
        return 1000;
      default:
        return 2000;
    }
  }

  int get nextLevelXp {
    switch (userLevel) {
      case 1:
        return 250;
      case 2:
        return 500;
      case 3:
        return 1000;
      case 4:
        return 2000;
      default:
        return 3500;
    }
  }

  double get levelProgressRatio {
    final next = nextLevelXp;
    final base = currentLevelBaseXp;
    if (next <= base) return 1.0;
    return ((_totalXp - base) / (next - base)).clamp(0.0, 1.0);
  }

  List<AchievementBadge> get recentUnlocked {
    final unlocked = _badges.where((b) => b.isUnlocked).toList();
    unlocked.sort((a, b) {
      final aDate = a.unlockedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bDate = b.unlockedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bDate.compareTo(aDate);
    });
    return unlocked.take(3).toList();
  }

  static List<AchievementBadge> _buildDefaultBadges() {
    return [
      // 1. Savings Streaks
      const AchievementBadge(
        id: 'savings_streak_3',
        title: '3-Day Savings Spark',
        description: 'Log transactions or engage in budgeting for 3 consecutive days.',
        category: AchievementCategory.streak,
        tier: BadgeTier.bronze,
        icon: Icons.local_fire_department_rounded,
        xpReward: 50,
        currentProgress: 3,
        targetProgress: 3,
        isUnlocked: true,
        isClaimed: true,
      ),
      const AchievementBadge(
        id: 'savings_streak_7',
        title: '7-Day Habit Builder',
        description: 'Maintain an unbroken 7-day financial tracking streak.',
        category: AchievementCategory.streak,
        tier: BadgeTier.silver,
        icon: Icons.whatshot_rounded,
        xpReward: 150,
        currentProgress: 5,
        targetProgress: 7,
      ),
      const AchievementBadge(
        id: 'savings_streak_30',
        title: '30-Day Disciplinarian',
        description: 'Forge an iron habit with 30 consecutive days in the ledger.',
        category: AchievementCategory.streak,
        tier: BadgeTier.gold,
        icon: Icons.military_tech_rounded,
        xpReward: 500,
        currentProgress: 5,
        targetProgress: 30,
      ),
      const AchievementBadge(
        id: 'savings_streak_100',
        title: 'Centurion of Consistency',
        description: 'Legendary milestone: 100 days of financial mindfulness.',
        category: AchievementCategory.streak,
        tier: BadgeTier.diamond,
        icon: Icons.diamond_rounded,
        xpReward: 1500,
        currentProgress: 5,
        targetProgress: 100,
      ),

      // 2. Transaction Milestones
      const AchievementBadge(
        id: 'first_transaction',
        title: 'First Step in the Ledger',
        description: 'Log your very first income, expense, or pocket transfer.',
        category: AchievementCategory.milestone,
        tier: BadgeTier.bronze,
        icon: Icons.receipt_long_rounded,
        xpReward: 50,
        currentProgress: 1,
        targetProgress: 1,
        isUnlocked: true,
        isClaimed: true,
      ),
      const AchievementBadge(
        id: 'century_club_100tx',
        title: 'Century Ledger',
        description: 'Record 100 verified transactions across your accounts.',
        category: AchievementCategory.milestone,
        tier: BadgeTier.gold,
        icon: Icons.account_balance_wallet_rounded,
        xpReward: 300,
        currentProgress: 42,
        targetProgress: 100,
      ),
      const AchievementBadge(
        id: 'pocket_architect',
        title: 'Master of Accounts',
        description: 'Organize your capital across Cash, Bank, and E-Wallet pockets.',
        category: AchievementCategory.milestone,
        tier: BadgeTier.silver,
        icon: Icons.wallet_rounded,
        xpReward: 100,
        currentProgress: 3,
        targetProgress: 3,
        isUnlocked: true,
        isClaimed: true,
      ),
      const AchievementBadge(
        id: 'transfer_master',
        title: 'Fluid Liquidity',
        description: 'Execute your first inter-pocket balance rebalancing transfer.',
        category: AchievementCategory.milestone,
        tier: BadgeTier.bronze,
        icon: Icons.swap_horiz_rounded,
        xpReward: 50,
        currentProgress: 1,
        targetProgress: 1,
        isUnlocked: true,
        isClaimed: true,
      ),

      // 3. Savings & Goals
      const AchievementBadge(
        id: 'goal_starter_bronze',
        title: 'Goal Setter',
        description: 'Define your first savings goal with milestone gauges.',
        category: AchievementCategory.savings,
        tier: BadgeTier.bronze,
        icon: Icons.flag_rounded,
        xpReward: 75,
        currentProgress: 1,
        targetProgress: 1,
        isUnlocked: true,
        isClaimed: true,
      ),
      const AchievementBadge(
        id: 'goal_halfway_silver',
        title: 'Halfway Horizon',
        description: 'Reach 50% milestone funding on an active savings goal.',
        category: AchievementCategory.savings,
        tier: BadgeTier.silver,
        icon: Icons.trending_up_rounded,
        xpReward: 200,
        currentProgress: 50,
        targetProgress: 50,
        isUnlocked: true,
        isClaimed: true,
      ),
      const AchievementBadge(
        id: 'goal_diamond_master',
        title: 'Diamond Goal Finisher',
        description: 'Attain 100% full funding on any goal milestone checkpoint.',
        category: AchievementCategory.savings,
        tier: BadgeTier.diamond,
        icon: Icons.workspace_premium_rounded,
        xpReward: 1000,
        currentProgress: 65,
        targetProgress: 100,
      ),
      const AchievementBadge(
        id: 'safe_to_spend_guardian',
        title: 'Safe Harbor Guardian',
        description: 'Safeguard an uninterrupted positive Safe-to-Spend cash cushion.',
        category: AchievementCategory.savings,
        tier: BadgeTier.gold,
        icon: Icons.shield_rounded,
        xpReward: 250,
        currentProgress: 10,
        targetProgress: 14,
      ),

      // 4. Budget Discipline
      const AchievementBadge(
        id: 'budget_vanguard',
        title: 'Budget Vanguard',
        description: 'Stay strictly within your monthly category spending caps.',
        category: AchievementCategory.budget,
        tier: BadgeTier.silver,
        icon: Icons.savings_rounded,
        xpReward: 200,
        currentProgress: 1,
        targetProgress: 1,
        isUnlocked: true,
        isClaimed: true,
      ),
      const AchievementBadge(
        id: 'zero_overspend_month',
        title: 'Iron Will',
        description: 'Complete 30 days without exceeding any category budget limit.',
        category: AchievementCategory.budget,
        tier: BadgeTier.platinum,
        icon: Icons.verified_user_rounded,
        xpReward: 600,
        currentProgress: 21,
        targetProgress: 30,
      ),
      const AchievementBadge(
        id: 'frugal_master',
        title: 'Conscious Spender',
        description: 'Maintain lower monthly expenses than total income for 2 consecutive cycles.',
        category: AchievementCategory.budget,
        tier: BadgeTier.gold,
        icon: Icons.pie_chart_rounded,
        xpReward: 350,
        currentProgress: 1,
        targetProgress: 2,
      ),

      // 5. Aquascape
      const AchievementBadge(
        id: 'aquascape_first_creature',
        title: 'First Reef Inhabitant',
        description: 'Introduce and feed your first aquatic creature in Aquascape.',
        category: AchievementCategory.aquascape,
        tier: BadgeTier.bronze,
        icon: Icons.water_drop_rounded,
        xpReward: 50,
        currentProgress: 1,
        targetProgress: 1,
        isUnlocked: true,
        isClaimed: true,
      ),
      const AchievementBadge(
        id: 'aquascape_feeder',
        title: 'Dedicated Caretaker',
        description: 'Feed reef companions with nutrients 10 times.',
        category: AchievementCategory.aquascape,
        tier: BadgeTier.silver,
        icon: Icons.spa_rounded,
        xpReward: 150,
        currentProgress: 6,
        targetProgress: 10,
      ),
      const AchievementBadge(
        id: 'aquascape_ocean_master',
        title: 'Ocean Master',
        description: 'Catalogue and nourish 10 diverse marine species in the deep ocean.',
        category: AchievementCategory.aquascape,
        tier: BadgeTier.platinum,
        icon: Icons.pets_rounded,
        xpReward: 750,
        currentProgress: 4,
        targetProgress: 10,
      ),

      // 6. Education
      const AchievementBadge(
        id: 'education_first_step',
        title: 'Curious Mind',
        description: 'Complete your first Duolingo-style economy lesson and quiz.',
        category: AchievementCategory.learning,
        tier: BadgeTier.bronze,
        icon: Icons.school_rounded,
        xpReward: 50,
        currentProgress: 1,
        targetProgress: 1,
        isUnlocked: true,
        isClaimed: true,
      ),
      const AchievementBadge(
        id: 'education_scholar',
        title: 'Financial Scholar',
        description: 'Accumulate 500 XP through financial literacy quizzes and concepts.',
        category: AchievementCategory.learning,
        tier: BadgeTier.gold,
        icon: Icons.auto_stories_rounded,
        xpReward: 500,
        currentProgress: 375,
        targetProgress: 500,
      ),
      const AchievementBadge(
        id: 'education_mastery',
        title: 'Economic Grandmaster',
        description: 'Complete all fundamental macroeconomics units with full stars.',
        category: AchievementCategory.learning,
        tier: BadgeTier.diamond,
        icon: Icons.psychology_rounded,
        xpReward: 1200,
        currentProgress: 2,
        targetProgress: 5,
      ),
    ];
  }

  Future<void> initialize() async {
    if (_isInitialized) return;

    final defaults = _buildDefaultBadges();
    _badges.clear();
    _badges.addAll(defaults);

    try {
      final prefs = await SharedPreferences.getInstance();
      _totalXp = prefs.getInt(_prefKeyXp) ?? 425;
      _streakDays = prefs.getInt(_prefKeyStreak) ?? 5;

      final lastActiveStr = prefs.getString(_prefKeyLastActive);
      if (lastActiveStr != null) {
        _lastActiveDate = DateTime.tryParse(lastActiveStr);
      }

      final jsonStr = prefs.getString(_prefKeyAchievements);
      if (jsonStr != null) {
        final List<dynamic> decoded = jsonDecode(jsonStr);
        final Map<String, Map<String, dynamic>> savedMap = {};
        for (final item in decoded) {
          if (item is Map<String, dynamic> && item['id'] != null) {
            savedMap[item['id'] as String] = item;
          }
        }

        for (int i = 0; i < _badges.length; i++) {
          final id = _badges[i].id;
          if (savedMap.containsKey(id)) {
            final data = savedMap[id]!;
            _badges[i] = _badges[i].copyWith(
              currentProgress: (data['currentProgress'] as num?)?.toDouble() ?? _badges[i].currentProgress,
              isUnlocked: data['isUnlocked'] as bool? ?? _badges[i].isUnlocked,
              isClaimed: data['isClaimed'] as bool? ?? _badges[i].isClaimed,
              unlockedAt: data['unlockedAt'] != null ? DateTime.tryParse(data['unlockedAt'] as String) : _badges[i].unlockedAt,
            );
          }
        }
      }
    } catch (_) {
      // Graceful fallback to default mock badges
    }

    _isInitialized = true;
    notifyListeners();
  }

  /// Evaluates progress for an achievement by ID. Automatically unlocks if threshold reached.
  bool updateProgress(String badgeId, double progress) {
    final idx = _badges.indexWhere((b) => b.id == badgeId);
    if (idx == -1) return false;

    final badge = _badges[idx];
    final newProgress = progress.clamp(0.0, badge.targetProgress);
    final shouldUnlock = newProgress >= badge.targetProgress;

    if (!badge.isUnlocked && shouldUnlock) {
      _badges[idx] = badge.copyWith(
        currentProgress: newProgress,
        isUnlocked: true,
        unlockedAt: DateTime.now(),
      );
      _lastUnlockedBadge = _badges[idx];
      _save();
      notifyListeners();
      return true;
    } else if (newProgress != badge.currentProgress) {
      _badges[idx] = badge.copyWith(currentProgress: newProgress);
      _save();
      notifyListeners();
    }
    return false;
  }

  /// Claims XP reward for an unlocked badge idempotently.
  bool claimReward(String badgeId) {
    final idx = _badges.indexWhere((b) => b.id == badgeId);
    if (idx == -1) return false;

    final badge = _badges[idx];
    if (badge.isUnlocked && !badge.isClaimed) {
      _badges[idx] = badge.copyWith(isClaimed: true);
      _totalXp += badge.xpReward;
      _save();
      notifyListeners();
      return true;
    }
    return false;
  }

  /// Records daily user activity, advancing the streak if consecutive day.
  void recordDailyActivity() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    if (_lastActiveDate == null) {
      _lastActiveDate = today;
      if (_streakDays <= 0) {
        _streakDays = 1;
      }
    } else {
      final lastDate = DateTime(_lastActiveDate!.year, _lastActiveDate!.month, _lastActiveDate!.day);
      final difference = today.difference(lastDate).inDays;

      if (difference == 1) {
        // Consecutive day
        _streakDays += 1;
        _lastActiveDate = today;
      } else if (difference > 1) {
        // Broken streak, restart
        _streakDays = 1;
        _lastActiveDate = today;
      }
      // If difference == 0, already recorded today
    }

    // Evaluate streak badges
    updateProgress('savings_streak_3', _streakDays.toDouble());
    updateProgress('savings_streak_7', _streakDays.toDouble());
    updateProgress('savings_streak_30', _streakDays.toDouble());
    updateProgress('savings_streak_100', _streakDays.toDouble());

    _save();
    notifyListeners();
  }

  /// Evaluate transaction milestones
  void evaluateTransactions(int totalTxCount) {
    if (totalTxCount >= 1) {
      updateProgress('first_transaction', 1.0);
    }
    updateProgress('century_club_100tx', totalTxCount.toDouble());
  }

  /// Evaluate savings & goal milestones
  void evaluateGoals({required int totalGoals, required int reachedGoals}) {
    if (totalGoals >= 1) {
      updateProgress('goal_starter_bronze', 1.0);
    }
    if (reachedGoals >= 1) {
      updateProgress('goal_diamond_master', 100.0);
    }
  }

  /// Evaluate Aquascape milestones
  void evaluateAquascape({required int creaturesCount, required int feedCount}) {
    if (creaturesCount >= 1) {
      updateProgress('aquascape_first_creature', 1.0);
    }
    updateProgress('aquascape_feeder', feedCount.toDouble());
    updateProgress('aquascape_ocean_master', creaturesCount.toDouble());
  }

  /// Evaluate Education milestones
  void evaluateEducation({required int completedLessons, required int currentXp}) {
    if (completedLessons >= 1) {
      updateProgress('education_first_step', 1.0);
    }
    updateProgress('education_scholar', currentXp.toDouble());
  }

  /// Evaluate Budget milestones
  void evaluateBudget({required bool isUnderBudget}) {
    if (isUnderBudget) {
      updateProgress('budget_vanguard', 1.0);
    }
  }

  List<AchievementBadge> getBadgesByCategory(AchievementCategory? category) {
    if (category == null) return _badges;
    return _badges.where((b) => b.category == category).toList();
  }

  List<AchievementBadge> getBadgesByStatus(String status) {
    switch (status.toLowerCase()) {
      case 'unlocked':
        return _badges.where((b) => b.isUnlocked).toList();
      case 'in_progress':
        return _badges.where((b) => !b.isUnlocked && b.currentProgress > 0).toList();
      case 'locked':
        return _badges.where((b) => !b.isUnlocked && b.currentProgress == 0).toList();
      default:
        return _badges;
    }
  }

  void clearLastUnlockedBadge() {
    _lastUnlockedBadge = null;
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_prefKeyXp, _totalXp);
      await prefs.setInt(_prefKeyStreak, _streakDays);
      if (_lastActiveDate != null) {
        await prefs.setString(_prefKeyLastActive, _lastActiveDate!.toIso8601String());
      }
      final encoded = jsonEncode(_badges.map((b) => b.toJson()).toList());
      await prefs.setString(_prefKeyAchievements, encoded);
    } catch (_) {
      // Ignore save errors
    }
  }
}
