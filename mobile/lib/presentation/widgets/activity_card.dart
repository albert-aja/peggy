import 'package:flutter/material.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/data/models/calendar_activity.dart';

/// A single-activity card displayed in the day agenda list.
class ActivityCard extends StatelessWidget {
  final CalendarActivity activity;
  final VoidCallback? onTap;
  final VoidCallback? onSkip;

  const ActivityCard({
    super.key,
    required this.activity,
    this.onTap,
    this.onSkip,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final statusColor = _statusColor(activity.status);
    final isCancelledOrSkipped =
        activity.status == ActivityStatus.cancelled ||
        activity.status == ActivityStatus.skipped;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E2A2F) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: statusColor.withValues(alpha: 0.5),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.07),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              // Status dot / icon
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: isDark ? 0.2 : 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _statusIcon(activity.status),
                  size: 18,
                  color: statusColor,
                ),
              ),
              const SizedBox(width: 12),

              // Title + time/budget row
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      activity.title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        decoration: isCancelledOrSkipped
                            ? TextDecoration.lineThrough
                            : null,
                        color: isCancelledOrSkipped
                            ? theme.textTheme.bodySmall?.color
                            : null,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (activity.note?.trim().isNotEmpty == true)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          activity.note!.trim(),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.textTheme.bodySmall?.color?.withValues(
                              alpha: 0.75,
                            ),
                          ),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 8,
                      runSpacing: 2,
                      children: [
                        if (activity.activityTime != null)
                          _Chip(
                            icon: Icons.schedule,
                            label: activity.activityTime!,
                          ),
                        if (activity.budget != null)
                          _Chip(
                            icon: Icons.wallet_outlined,
                            label: 'Budget: Rp ${_fmt(activity.budget!)}',
                          ),
                        if (activity.isRecurring)
                          _Chip(icon: Icons.repeat, label: 'Recurring'),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              // Status badge
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _StatusBadge(status: activity.status),
                  if (activity.status == ActivityStatus.upcoming &&
                      onSkip != null)
                    TextButton(
                      onPressed: onSkip,
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        foregroundColor: Colors.grey[600],
                        textStyle: const TextStyle(
                          fontSize: 12,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                      child: const Text('Skip'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Color _statusColor(ActivityStatus s) {
    switch (s) {
      case ActivityStatus.upcoming:
        return AppColors.darkBg;
      case ActivityStatus.awaitingReview:
        return const Color(0xFFE6A817);
      case ActivityStatus.reviewedRecorded:
        return const Color(0xFF22C55E);
      case ActivityStatus.reviewedNoSpend:
        return const Color(0xFF6B7280);
      case ActivityStatus.skipped:
        return Colors.grey;
      case ActivityStatus.cancelled:
        return Colors.red.shade300;
    }
  }

  static IconData _statusIcon(ActivityStatus s) {
    switch (s) {
      case ActivityStatus.upcoming:
        return Icons.event_outlined;
      case ActivityStatus.awaitingReview:
        return Icons.hourglass_bottom_outlined;
      case ActivityStatus.reviewedRecorded:
        return Icons.check_circle_outline;
      case ActivityStatus.reviewedNoSpend:
        return Icons.money_off_outlined;
      case ActivityStatus.skipped:
        return Icons.skip_next_outlined;
      case ActivityStatus.cancelled:
        return Icons.cancel_outlined;
    }
  }

  String _fmt(double v) {
    if (v >= 1000000) return '${(v / 1000000).toStringAsFixed(1)}M';
    if (v >= 1000) return '${(v / 1000).toStringAsFixed(0)}K';
    return v.toStringAsFixed(0);
  }
}

class _Chip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _Chip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 11, color: Colors.grey[500]),
        const SizedBox(width: 2),
        Flexible(
          child: Text(
            label,
            style: TextStyle(fontSize: 11, color: Colors.grey[500]),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final ActivityStatus status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      ActivityStatus.upcoming => ('Upcoming', AppColors.darkBg),
      ActivityStatus.awaitingReview => (
        'Pending review',
        const Color(0xFFE6A817),
      ),
      ActivityStatus.reviewedRecorded => ('Recorded', const Color(0xFF22C55E)),
      ActivityStatus.reviewedNoSpend => ('No spend', const Color(0xFF6B7280)),
      ActivityStatus.skipped => ('Skipped', Colors.grey),
      ActivityStatus.cancelled => ('Cancelled', Colors.red.shade300),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
