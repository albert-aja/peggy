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

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 4.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            // Home
            _NavItem(
              icon: currentIndex == 0 ? Icons.home_rounded : Icons.home_outlined,
              label: l10n?.homeNav ?? 'Home',
              isActive: currentIndex == 0,
              onTap: () => onTabChanged(0),
            ),
            // Pocket
            _NavItem(
              icon: currentIndex == 1
                  ? Icons.account_balance_wallet_rounded
                  : Icons.account_balance_wallet_outlined,
              label: l10n?.pocketNav ?? 'Pocket',
              isActive: currentIndex == 1,
              onTap: () => onTabChanged(1),
            ),
            const SizedBox(width: 40),
            // Calendar
            _NavItem(
              icon: currentIndex == 2
                  ? Icons.calendar_month_rounded
                  : Icons.calendar_today_outlined,
              label: l10n?.calendarNav ?? 'Calendar',
              isActive: currentIndex == 2,
              onTap: () => onTabChanged(2),
            ),
            // Insights
            _NavItem(
              icon: currentIndex == 3
                  ? Icons.insights_rounded
                  : Icons.bar_chart_rounded,
              label: l10n?.insightsNav ?? 'Insights',
              isActive: currentIndex == 3,
              onTap: () => onTabChanged(3),
            ),
          ],
        ),
      ),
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
    const activeColor = AppColors.primaryNavy;
    const inactiveColor = AppColors.textMuted;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            color: isActive ? activeColor : inactiveColor,
            size: 22,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: isActive ? activeColor : inactiveColor,
              fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
