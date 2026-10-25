import 'package:flutter/material.dart';
import 'package:peggy/data/models/subscription_plan.dart';

/// Reusable badge displaying User Subscription tier with glowing gradients.
class ProBadge extends StatelessWidget {
  final SubscriptionTier tier;
  final bool isSmall;
  final VoidCallback? onTap;

  const ProBadge({
    super.key,
    required this.tier,
    this.isSmall = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (tier == SubscriptionTier.free) {
      return Container(
        padding: EdgeInsets.symmetric(
          horizontal: isSmall ? 6 : 8,
          vertical: isSmall ? 2 : 3,
        ),
        decoration: BoxDecoration(
          color: Colors.grey.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.grey.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        child: Text(
          'FREE',
          style: TextStyle(
            fontSize: isSmall ? 9 : 11,
            fontWeight: FontWeight.w700,
            color: Colors.grey[400],
            letterSpacing: 0.8,
          ),
        ),
      );
    }

    final isUltimate = tier == SubscriptionTier.ultimate;
    final gradientColors = isUltimate
        ? const [Color(0xFF8B5CF6), Color(0xFFEC4899)]
        : const [Color(0xFF10B981), Color(0xFFF59E0B)];

    final badgeContent = Container(
      padding: EdgeInsets.symmetric(
        horizontal: isSmall ? 7 : 10,
        vertical: isSmall ? 2.5 : 4,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: gradientColors.first.withValues(alpha: 0.35),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isUltimate ? Icons.diamond_rounded : Icons.star_rounded,
            size: isSmall ? 10 : 13,
            color: Colors.white,
          ),
          const SizedBox(width: 3),
          Text(
            isUltimate ? 'ULTIMATE' : 'PRO',
            style: TextStyle(
              fontSize: isSmall ? 9 : 11,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );

    if (onTap != null) {
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: badgeContent,
      );
    }

    return badgeContent;
  }
}
