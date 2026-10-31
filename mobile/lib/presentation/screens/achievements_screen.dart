import 'package:flutter/material.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/domain/gamification/models/achievement_badge.dart';
import 'package:peggy/domain/gamification/services/achievement_service.dart';
import 'package:peggy/presentation/widgets/achievement_badge_card.dart';
import 'package:peggy/presentation/widgets/achievement_detail_sheet.dart';

class AchievementsScreen extends StatefulWidget {
  const AchievementsScreen({super.key});

  @override
  State<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends State<AchievementsScreen> {
  final AchievementService _service = AchievementService();
  String _selectedStatus = 'all';
  AchievementCategory? _selectedCategory;

  @override
  void initState() {
    super.initState();
    _service.initialize();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : AppColors.surfaceSoft,
      appBar: AppBar(
        title: const Text(
          'Achievements & Badges',
          style: TextStyle(fontWeight: FontWeight.w700, color: Colors.white),
        ),
        elevation: 0,
        backgroundColor: AppColors.primaryNavy,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline_rounded, color: Colors.white),
            tooltip: 'About Achievements',
            onPressed: () => _showInfoDialog(context),
          ),
        ],
      ),
      body: AnimatedBuilder(
        animation: _service,
        builder: (context, _) {
          final filteredBadges = _getFilteredBadges();

          return CustomScrollView(
            slivers: [
              // Hero Gamification Profile Header
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: _buildHeroProfileCard(isDark),
                ),
              ),

              // Filter Controls (Status & Categories)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildStatusFilterRow(isDark),
                      const SizedBox(height: 10),
                      _buildCategoryChipsRow(isDark),
                    ],
                  ),
                ),
              ),

              // Badges Grid / List
              if (filteredBadges.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.military_tech_outlined,
                          size: 56,
                          color: isDark ? Colors.white24 : Colors.grey.shade400,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No badges match this filter',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.white60 : Colors.grey.shade600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _selectedStatus = 'all';
                              _selectedCategory = null;
                            });
                          },
                          child: const Text('Reset Filters'),
                        ),
                      ],
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final badge = filteredBadges[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: AchievementBadgeCard(
                            badge: badge,
                            onTap: () => AchievementDetailSheet.show(context, badge),
                            onClaim: badge.isUnlocked && !badge.isClaimed
                                ? () {
                                    _service.claimReward(badge.id);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        backgroundColor: const Color(0xFF10B981),
                                        content: Text('🎉 Claimed +${badge.xpReward} XP for "${badge.title}"!'),
                                      ),
                                    );
                                  }
                                : null,
                          ),
                        );
                      },
                      childCount: filteredBadges.length,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeroProfileCard(bool isDark) {
    final level = _service.userLevel;
    final title = _service.levelTitle;
    final totalXp = _service.totalXp;
    final ratio = _service.levelProgressRatio;
    final base = _service.currentLevelBaseXp;
    final next = _service.nextLevelXp;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: isDark
              ? [AppColors.primaryNavy, const Color(0xFF0F172A)]
              : [AppColors.primaryNavy, AppColors.primaryBlue],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryNavy.withValues(alpha: isDark ? 0.35 : 0.25),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Circular Shield Level Badge
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFF59E0B),
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFF59E0B).withValues(alpha: 0.5),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'LVL',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          height: 1.0,
                        ),
                      ),
                      Text(
                        '$level',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          height: 1.1,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 14),
              // Level Name & Current XP
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$totalXp Total Experience Points',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: Colors.white.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Level Progress Bar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Progress to Level ${level + 1}',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.75),
                ),
              ),
              Text(
                '$totalXp / $next XP (${(ratio * 100).toInt()}%)',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFFFDE047),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 8,
              backgroundColor: Colors.white.withValues(alpha: 0.2),
              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFF59E0B)),
            ),
          ),
          const SizedBox(height: 16),

          // 3-Stat Counter Pill Grid
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatColumn(
                  icon: Icons.local_fire_department_rounded,
                  iconColor: const Color(0xFFEF4444),
                  value: '${_service.streakDays} Days',
                  label: 'Savings Streak',
                ),
                Container(width: 1, height: 26, color: Colors.white24),
                _buildStatColumn(
                  icon: Icons.emoji_events_rounded,
                  iconColor: const Color(0xFFF59E0B),
                  value: '${_service.unlockedCount} of ${_service.totalCount}',
                  label: 'Badges Unlocked',
                ),
                Container(width: 1, height: 26, color: Colors.white24),
                _buildStatColumn(
                  icon: Icons.bolt_rounded,
                  iconColor: const Color(0xFF38BDF8),
                  value: '${_service.totalXp} XP',
                  label: 'Gamification XP',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatColumn({
    required IconData icon,
    required Color iconColor,
    required String value,
    required String label,
  }) {
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: iconColor),
            const SizedBox(width: 4),
            Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w500,
            color: Colors.white.withValues(alpha: 0.7),
          ),
        ),
      ],
    );
  }

  Widget _buildStatusFilterRow(bool isDark) {
    final tabs = [
      {'id': 'all', 'label': 'All (${_service.totalCount})'},
      {'id': 'unlocked', 'label': 'Unlocked (${_service.unlockedCount})'},
      {'id': 'in_progress', 'label': 'In Progress'},
      {'id': 'locked', 'label': 'Locked'},
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: tabs.map((t) {
          final isSelected = _selectedStatus == t['id'];
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(t['label']!),
              selected: isSelected,
              onSelected: (selected) {
                if (selected) {
                  setState(() => _selectedStatus = t['id']!);
                }
              },
              selectedColor: AppColors.primaryNavy,
              labelStyle: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected
                    ? Colors.white
                    : (isDark ? Colors.white70 : const Color(0xFF475569)),
              ),
              backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
              side: BorderSide(
                color: isSelected
                    ? AppColors.primaryNavy
                    : (isDark ? Colors.white10 : AppColors.cardBorder),
              ),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildCategoryChipsRow(bool isDark) {
    final categories = [
      {'category': null, 'label': 'All Domains'},
      {'category': AchievementCategory.streak, 'label': '🔥 Streaks'},
      {'category': AchievementCategory.milestone, 'label': '🎯 Milestones'},
      {'category': AchievementCategory.savings, 'label': '💰 Goals'},
      {'category': AchievementCategory.budget, 'label': '🛡️ Discipline'},
      {'category': AchievementCategory.aquascape, 'label': '🌊 Aquascape'},
      {'category': AchievementCategory.learning, 'label': '📚 Education'},
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: categories.map((c) {
          final cat = c['category'] as AchievementCategory?;
          final isSelected = _selectedCategory == cat;
          return Padding(
            padding: const EdgeInsets.only(right: 6),
            child: FilterChip(
              label: Text(c['label'] as String),
              selected: isSelected,
              onSelected: (val) {
                setState(() => _selectedCategory = isSelected ? null : cat);
              },
              selectedColor: const Color(0xFFF59E0B).withValues(alpha: 0.2),
              checkmarkColor: const Color(0xFFD97706),
              labelStyle: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected
                    ? const Color(0xFFD97706)
                    : (isDark ? Colors.white60 : const Color(0xFF64748B)),
              ),
              backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
              side: BorderSide(
                color: isSelected
                    ? const Color(0xFFF59E0B)
                    : (isDark ? Colors.white10 : Colors.grey.shade200),
              ),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
          );
        }).toList(),
      ),
    );
  }

  List<AchievementBadge> _getFilteredBadges() {
    List<AchievementBadge> list = _service.getBadgesByStatus(_selectedStatus);
    if (_selectedCategory != null) {
      list = list.where((b) => b.category == _selectedCategory).toList();
    }
    return list;
  }

  void _showInfoDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.emoji_events_rounded, color: Color(0xFFF59E0B)),
            SizedBox(width: 8),
            Text('Gamification System', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Peggy Gamification rewards your financial consistency, budgeting discipline, and economic learning with unlockable badges and XP.',
              style: TextStyle(fontSize: 13, height: 1.4),
            ),
            SizedBox(height: 12),
            Text(
              '• 🔥 Streaks: Log daily activity to build habit streaks.\n'
              '• 🎯 Milestones: Expand your accounts and transactions.\n'
              '• 🌊 Aquascape: Feed aquatic creatures with earned rewards.\n'
              '• 📚 Education: Complete lessons and quizzes to level up.',
              style: TextStyle(fontSize: 12, height: 1.5, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Got it!'),
          ),
        ],
      ),
    );
  }
}