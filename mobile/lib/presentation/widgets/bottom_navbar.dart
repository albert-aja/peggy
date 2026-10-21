import 'package:flutter/material.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/gen_l10n/app_localizations.dart';

class BottomNavbar extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTabChanged;

  const BottomNavbar({
    super.key,
    required this.currentIndex,
    required this.onTabChanged,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.bottomCenter,
      children: [
        // Bottom navigation bar
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                // Home
                _NavItem(
                  icon: Icons.home,
                  label: l10n?.homeNav ?? 'Home',
                  isActive: currentIndex == 0,
                  onTap: () => onTabChanged(0),
                ),
                // Pocket
                _NavItem(
                  icon: Icons.wallet,
                  label: l10n?.pocketNav ?? 'Pocket',
                  isActive: currentIndex == 1,
                  onTap: () => onTabChanged(1),
                ),
                const SizedBox(width: 40),
                // Calendar
                _NavItem(
                  icon: Icons.calendar_today,
                  label: l10n?.calendarNav ?? 'Calendar',
                  isActive: currentIndex == 2,
                  onTap: () => onTabChanged(2),
                ),
                // Insights
                _NavItem(
                  icon: Icons.analytics,
                  label: l10n?.insightsNav ?? 'Insights',
                  isActive: currentIndex == 3,
                  onTap: () => onTabChanged(3),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: isActive ? AppColors.darkBg : Colors.grey[400],
            size: 24,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: isActive ? AppColors.darkBg : Colors.grey[400],
              fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}
