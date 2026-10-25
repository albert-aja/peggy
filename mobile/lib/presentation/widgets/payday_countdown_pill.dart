import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:peggy/domain/services/payday_proximity_service.dart';
import 'package:peggy/presentation/widgets/payday_budgeting_sheet.dart';

/// Interactive Payday Proximity Countdown Pill for the Calendar Scrubber Header.
///
/// Features:
/// 1. Dynamic countdown badge highlighting days remaining until anticipated salary inflow.
/// 2. Color-coded urgency styling:
///    - Celebration Emerald on payday today (0 days)
///    - Warm Amber glow on pre-payday cash crunch window (1 - 3 days)
///    - Sleek subtle theme accent during normal cycle (> 3 days)
/// 3. 1-Tap interaction:
///    - Haptic feedback
///    - Launches Pre-Payday Cash Budgeting sheet with safe daily spend run rate
///    - Triggers direct calendar jump to the payday date
class PaydayCountdownPill extends StatefulWidget {
  final PaydayProximityInfo proximity;
  final ValueChanged<DateTime>? onDateJump;
  final VoidCallback? onTap;
  final bool isCompact;
  final bool enablePulseAnimation;

  const PaydayCountdownPill({
    super.key,
    required this.proximity,
    this.onDateJump,
    this.onTap,
    this.isCompact = false,
    this.enablePulseAnimation = true,
  });

  @override
  State<PaydayCountdownPill> createState() => _PaydayCountdownPillState();
}

class _PaydayCountdownPillState extends State<PaydayCountdownPill>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    if (widget.enablePulseAnimation &&
        (widget.proximity.isCashCrunchWindow || widget.proximity.isToday)) {
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant PaydayCountdownPill oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.enablePulseAnimation &&
        (widget.proximity.isCashCrunchWindow || widget.proximity.isToday)) {
      if (!_pulseController.isAnimating) {
        _pulseController.repeat(reverse: true);
      }
    } else {
      _pulseController.stop();
      _pulseController.value = 1.0;
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  void _handleTap(BuildContext context) {
    HapticFeedback.lightImpact();
    if (widget.onTap != null) {
      widget.onTap!.call();
    } else {
      PaydayBudgetingSheet.show(
        context,
        proximity: widget.proximity,
        onJumpToPayday: widget.onDateJump,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final info = widget.proximity;
    final accentColor = info.getUrgencyColor(isDark);

    final pillBg = isDark
        ? (info.isCashCrunchWindow
            ? const Color(0xFF2A2012)
            : info.isToday
                ? const Color(0xFF10281E)
                : const Color(0xFF1B282E))
        : (info.isCashCrunchWindow
            ? const Color(0xFFFEF3C7)
            : info.isToday
                ? const Color(0xFFD1FAE5)
                : Colors.white);

    final pillBorder = accentColor.withValues(
      alpha: isDark ? (info.isCashCrunchWindow ? 0.6 : 0.35) : 0.45,
    );

    IconData pillIcon;
    if (info.isToday) {
      pillIcon = Icons.celebration_rounded;
    } else if (info.isEarlyPayday) {
      pillIcon = Icons.bolt_rounded;
    } else if (info.isCashCrunchWindow) {
      pillIcon = Icons.hourglass_top_rounded;
    } else {
      pillIcon = Icons.payments_outlined;
    }

    final displayText =
        widget.isCompact ? info.shortPillLabel : info.pillLabel;

    Widget pillContent = InkWell(
      key: const ValueKey('payday_countdown_pill'),
      onTap: () => _handleTap(context),
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
        decoration: BoxDecoration(
          color: pillBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: pillBorder, width: 1.1),
          boxShadow: [
            BoxShadow(
              color: accentColor.withValues(
                alpha: isDark ? (info.isCashCrunchWindow ? 0.35 : 0.15) : 0.12,
              ),
              blurRadius: info.isCashCrunchWindow || info.isToday ? 6 : 3,
              offset: const Offset(0, 1.5),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              pillIcon,
              size: 13,
              color: accentColor,
            ),
            const SizedBox(width: 5),
            Text(
              displayText,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: accentColor,
                letterSpacing: 0.1,
              ),
            ),
            if (info.isCashCrunchWindow) ...[
              const SizedBox(width: 4),
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: accentColor,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ],
        ),
      ),
    );

    if (info.isCashCrunchWindow || info.isToday) {
      return ScaleTransition(
        scale: _pulseAnimation,
        child: pillContent,
      );
    }

    return pillContent;
  }
}
