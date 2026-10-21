import 'package:flutter/material.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/data/models/holiday_intelligence_models.dart';

/// Card rendering Payday-Holiday alignment diagnostics.
class PaydayAlignmentCard extends StatelessWidget {
  final PaydayHolidayAlignment alignment;
  final VoidCallback? onAction;

  const PaydayAlignmentCard({
    super.key,
    required this.alignment,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    Color badgeColor;
    IconData iconData;

    switch (alignment.type) {
      case PaydayHolidayAlignmentType.goldenWeekend:
        badgeColor = const Color(0xFF0D9488); // Teal
        iconData = Icons.beach_access_rounded;
        break;
      case PaydayHolidayAlignmentType.earlyPaydayExpected:
        badgeColor = const Color(0xFF2563EB); // Royal Blue
        iconData = Icons.alarm_on_rounded;
        break;
      case PaydayHolidayAlignmentType.prePaydayCashCrunch:
        badgeColor = const Color(0xFFDC2626); // Red
        iconData = Icons.warning_amber_rounded;
        break;
      case PaydayHolidayAlignmentType.festivalBonusPlanning:
        badgeColor = const Color(0xFF7C3AED); // Purple
        iconData = Icons.card_giftcard_rounded;
        break;
      default:
        badgeColor = AppColors.darkBg;
        iconData = Icons.event_available_rounded;
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark
            ? badgeColor.withValues(alpha: 0.12)
            : badgeColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: badgeColor.withValues(alpha: 0.35),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(iconData, color: badgeColor, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  alignment.title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : badgeColor,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // Description
          Text(
            alignment.description,
            style: TextStyle(
              fontSize: 12,
              color: isDark ? Colors.grey[300] : Colors.grey[800],
              height: 1.35,
            ),
          ),

          const SizedBox(height: 8),

          // Recommendation Callout
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.black.withValues(alpha: 0.25)
                  : Colors.white.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.05)
                    : Colors.black.withValues(alpha: 0.05),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.lightbulb_outline_rounded,
                  size: 15,
                  color: Color(0xFFD97706),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    alignment.recommendation,
                    style: TextStyle(
                      fontSize: 11,
                      fontStyle: FontStyle.italic,
                      color: isDark ? Colors.grey[300] : Colors.grey[700],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
