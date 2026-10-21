import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/data/models/calendar_activity.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/presentation/providers/activity_provider.dart';
import 'package:peggy/presentation/screens/add_transaction_screen.dart';

/// Modal bottom sheet for following up on a past or completed activity.
///
/// Gives the user explicit choices:
///  1. Record an expense (opens transaction flow; does NOT auto-complete the activity)
///  2. No spending (explicit confirmation; no pocket changes)
///  3. Remind me later (postpones follow-up reminder; keeps activity unresolved)
///  4. Complete review (marks as reviewed_recorded once all spending is logged)
class ActivityFollowupSheet extends StatelessWidget {
  final CalendarActivity activity;

  const ActivityFollowupSheet({super.key, required this.activity});

  static Future<void> show(BuildContext context, CalendarActivity activity) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ActivityFollowupSheet(activity: activity),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final provider = context.watch<ActivityProvider>();

    // Refresh activity from provider day list if available
    final current = provider.activitiesForSelectedDay.firstWhere(
      (a) => a.id == activity.id,
      orElse: () => activity,
    );

    final linkedCount = current.linkedTransactionIds.length;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E2A2F) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 28,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFE6A817).withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.receipt_long_outlined,
                  color: Color(0xFFE6A817),
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Activity Follow-up',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      current.title,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: Colors.grey[600],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Informational note
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isDark ? Colors.black26 : const Color(0xFFF8F9FA),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    linkedCount > 0
                        ? '$linkedCount transaction(s) recorded for this activity so far.'
                        : 'Did you spend money on this activity? Log your expenses below.',
                    style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Action 1: Record Transaction
          _ActionTile(
            icon: Icons.add_circle_outline,
            iconColor: const Color(0xFF22C55E),
            title: linkedCount > 0
                ? 'Record another transaction'
                : 'Record transaction',
            subtitle: 'Open expense form prefilled with activity details',
            onTap: () async {
              final result = await Navigator.push<Transaction?>(
                context,
                MaterialPageRoute(
                  builder: (_) => AddTransactionScreen(
                    initialTitle: current.title,
                    initialDate: current.date,
                    initialAmount: current.budget,
                  ),
                ),
              );

              if (result != null && context.mounted) {
                await context
                    .read<ActivityProvider>()
                    .associateTransaction(current.id, result.id);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Transaction linked to activity!'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                }
              }
            },
          ),

          // Action 2: If transactions already recorded, offer to complete review
          if (linkedCount > 0) ...[
            const SizedBox(height: 8),
            _ActionTile(
              icon: Icons.check_circle_outline,
              iconColor: const Color(0xFF22C55E),
              title: 'All spending recorded',
              subtitle: 'Mark follow-up as reviewed and complete',
              onTap: () async {
                await context
                    .read<ActivityProvider>()
                    .markReviewedWithTransaction(current.id);
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Activity marked as reviewed.'),
                    ),
                  );
                }
              },
            ),
          ],

          const SizedBox(height: 8),

          // Action 3: No spending
          _ActionTile(
            icon: Icons.money_off_outlined,
            iconColor: const Color(0xFF6B7280),
            title: 'No spending on this activity',
            subtitle: 'Confirm no money was spent; does not alter pocket balances',
            onTap: () async {
              await context
                  .read<ActivityProvider>()
                  .confirmNoSpending(current.id);
              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Marked as reviewed (no spending).'),
                  ),
                );
              }
            },
          ),

          const SizedBox(height: 8),

          // Action 4: Remind me later
          _ActionTile(
            icon: Icons.snooze_outlined,
            iconColor: AppColors.accent,
            title: 'Remind me later',
            subtitle: 'Postpone follow-up reminder; activity stays unresolved',
            onTap: () async {
              // Snooze follow-up via provider
              await context
                  .read<ActivityProvider>()
                  .snoozeFollowUp(current.id);
              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Reminder postponed.'),
                  ),
                );
              }
            },
          ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ActionTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          border: Border.all(
            color: Colors.grey.withValues(alpha: isDark ? 0.2 : 0.15),
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, size: 20, color: Colors.grey[400]),
          ],
        ),
      ),
    );
  }
}
